"""API-4 at the client: every upstream failure becomes an UpstreamError that holds no URL, query or key."""

import datetime as dt
import traceback
from collections.abc import AsyncIterator
from typing import Any

import httpx
import pytest
import respx
from pydantic import SecretStr

from app.upstream.client import IslamicApiClient
from app.upstream.errors import UpstreamError, UpstreamFailure
from app.upstream.models import to_clock, to_minutes
from mock_upstream import synthetic
from mock_upstream.fixtures import DEFAULT_FIXTURE_DIR, load_recorded

pytestmark = pytest.mark.anyio

KEY = "TEST-KEY-do-not-leak-0123456789"
BASE = "https://islamicapi.com"
DAY = dt.date(2026, 11, 29)


@pytest.fixture
async def client() -> AsyncIterator[IslamicApiClient]:
    async with httpx.AsyncClient(base_url=BASE, timeout=2.0) as http:
        yield IslamicApiClient(http, SecretStr(KEY))


async def prayer(client: IslamicApiClient, date: dt.date = DAY) -> Any:
    return await client.prayer_time(lat=43.65, lon=-79.38, date=date, method=2, school=1)


async def test_prayer_time_parses_and_sends_rounded_parameters(client: IslamicApiClient) -> None:
    with respx.mock(base_url=BASE) as mock:
        route = mock.get("/api/v1/prayer-time/").respond(json=synthetic.prayer_time(DAY))

        result = await prayer(client)

    assert result.data.times.fajr == "05:00"
    assert result.data.date.gregorian.date == DAY
    sent = dict(route.calls.last.request.url.params)
    assert sent == {
        "lat": "43.65",
        "lon": "-79.38",
        "date": "2026-11-29",
        "method": "2",
        "school": "1",
        "api_key": KEY,
    }


async def test_fasting_converts_clock_and_duration(client: IslamicApiClient) -> None:
    with respx.mock(base_url=BASE) as mock:
        mock.get("/api/v1/fasting/").respond(json=synthetic.fasting(DAY))

        result = await client.fasting(lat=43.65, lon=-79.38, method=2, date=DAY)

    day = result.data.fasting[0]
    assert (day.time.sahur, day.time.iftar, day.time.duration) == ("04:50", "17:30", 760)


async def test_nisab_asks_for_common_standard_in_grams(client: IslamicApiClient) -> None:
    with respx.mock(base_url=BASE) as mock:
        route = mock.get("/api/v1/zakat-nisab/").respond(json=synthetic.nisab("cad"))

        result = await client.nisab(currency="CAD")

    sent = route.calls.last.request.url.params
    assert (sent["standard"], sent["currency"], sent["unit"]) == ("common", "cad", "g")
    assert result.data.nisab_thresholds.gold.nisab_amount == 8542.5


@pytest.mark.parametrize("currency", ["cad", "usd", "gbp", "eur"])
async def test_the_recorded_nisab_answers_are_accepted(client: IslamicApiClient, currency: str) -> None:
    """Asked for `unit=g`, the real service names the unit "gram". The recordings are the truth (H-08)."""
    params = {"standard": "common", "currency": currency, "unit": "g"}
    recorded = load_recorded(DEFAULT_FIXTURE_DIR, "/api/v1/zakat-nisab/", params)
    assert recorded is not None, "the nisab recordings are committed"
    with respx.mock(base_url=BASE) as mock:
        mock.get("/api/v1/zakat-nisab/").respond(json=recorded)

        result = await client.nisab(currency=currency.upper())

    assert (result.data.nisab_thresholds.gold.weight, result.data.nisab_thresholds.silver.weight) == (85, 595)


@pytest.mark.parametrize(
    ("setup", "kind"),
    [
        (lambda m: m.get("/api/v1/prayer-time/").respond(status_code=500, text="boom"), UpstreamFailure.BAD_STATUS),
        (
            lambda m: m.get("/api/v1/prayer-time/").respond(status_code=502, json=synthetic.error(502, "x")),
            UpstreamFailure.BAD_STATUS,
        ),
        (lambda m: m.get("/api/v1/prayer-time/").mock(side_effect=httpx.ReadTimeout("slow")), UpstreamFailure.TIMEOUT),
        (
            lambda m: m.get("/api/v1/prayer-time/").mock(side_effect=httpx.ConnectError("down")),
            UpstreamFailure.UNREACHABLE,
        ),
        (lambda m: m.get("/api/v1/prayer-time/").respond(text="<html>not json</html>"), UpstreamFailure.BAD_SHAPE),
        (lambda m: m.get("/api/v1/prayer-time/").respond(json=["a", "list"]), UpstreamFailure.BAD_SHAPE),
        (
            lambda m: m.get("/api/v1/prayer-time/").respond(json={"code": 200, "status": "success", "data": {}}),
            UpstreamFailure.BAD_SHAPE,
        ),
        (lambda m: m.get("/api/v1/prayer-time/").respond(json=synthetic.error(200, "x")), UpstreamFailure.BAD_SHAPE),
    ],
)
async def test_api_4_every_failure_is_an_upstream_error_that_holds_no_secret(
    client: IslamicApiClient, setup: Any, kind: UpstreamFailure
) -> None:
    """API-4 at the client: 5xx, timeout, unreachable or a bad shape; nothing secret is in the error."""
    with respx.mock(base_url=BASE) as mock:
        setup(mock)
        with pytest.raises(UpstreamError) as caught:
            await prayer(client)

    assert caught.value.kind is kind
    everything = "".join(traceback.format_exception_only(caught.value)) + repr(caught.value) + str(caught.value)
    assert KEY not in everything
    assert "43.65" not in everything
    assert "api_key" not in everything
    assert caught.value.__cause__ is None
    assert caught.value.__context__ is None  # nothing chained: no httpx error, no URL


async def test_a_clock_we_cannot_parse_is_a_bad_shape(client: IslamicApiClient) -> None:
    payload = synthetic.prayer_time(DAY)
    payload["data"]["times"]["Fajr"] = "dawn"
    with respx.mock(base_url=BASE) as mock:
        mock.get("/api/v1/prayer-time/").respond(json=payload)
        with pytest.raises(UpstreamError) as caught:
            await prayer(client)
    assert caught.value.kind is UpstreamFailure.BAD_SHAPE


async def test_a_different_date_from_the_one_we_asked_for_is_a_bad_shape(client: IslamicApiClient) -> None:
    with respx.mock(base_url=BASE) as mock:
        mock.get("/api/v1/prayer-time/").respond(json=synthetic.prayer_time(DAY + dt.timedelta(days=1)))
        with pytest.raises(UpstreamError) as caught:
            await prayer(client)
    assert caught.value.kind is UpstreamFailure.BAD_SHAPE


async def test_fasting_without_the_requested_day_is_a_bad_shape(client: IslamicApiClient) -> None:
    with respx.mock(base_url=BASE) as mock:
        mock.get("/api/v1/fasting/").respond(json=synthetic.fasting(DAY + dt.timedelta(days=1)))
        with pytest.raises(UpstreamError) as caught:
            await client.fasting(lat=43.65, lon=-79.38, method=2, date=DAY)
    assert caught.value.kind is UpstreamFailure.BAD_SHAPE


async def test_nisab_in_another_currency_or_unit_is_a_bad_shape(client: IslamicApiClient) -> None:
    for tweak in ({"currency": "usd"}, {"weight_unit": "oz"}):
        with respx.mock(base_url=BASE) as mock:
            mock.get("/api/v1/zakat-nisab/").respond(json={**synthetic.nisab("cad"), **tweak})
            with pytest.raises(UpstreamError) as caught:
                await client.nisab(currency="CAD")
        assert caught.value.kind is UpstreamFailure.BAD_SHAPE


async def test_upstream_400_on_nisab_means_our_request_was_rejected(client: IslamicApiClient) -> None:
    with respx.mock(base_url=BASE) as mock:
        mock.get("/api/v1/zakat-nisab/").respond(status_code=400, json=synthetic.error(400, "bad currency"))
        with pytest.raises(UpstreamError) as caught:
            await client.nisab(currency="ZZZ")
    assert caught.value.kind is UpstreamFailure.REJECTED


@pytest.mark.parametrize(
    ("raw", "expected"),
    [("03:48", "03:48"), ("3:48", "03:48"), ("4:04 AM", "04:04"), ("12:05 AM", "00:05"), ("12:30 PM", "12:30"),
     ("6:53 pm", "18:53"), ("23:59", "23:59")],
)  # fmt: skip
def test_clock_parser_accepts_exactly_the_two_documented_forms(raw: str, expected: str) -> None:
    assert to_clock(raw) == expected


@pytest.mark.parametrize("raw", ["", "dawn", "24:00", "12:60", "0:30 AM", "13:00 PM", "6:53:10", "6.53"])
def test_clock_parser_rejects_everything_else(raw: str) -> None:
    with pytest.raises(ValueError, match="clock|range"):
        to_clock(raw)


@pytest.mark.parametrize(("raw", "expected"), [("14 hours 49 minutes", 889), ("1 hour", 60), ("45 minutes", 45)])
def test_duration_parser(raw: str, expected: int) -> None:
    assert to_minutes(raw) == expected


@pytest.mark.parametrize("raw", ["", "soon", "hours"])
def test_duration_parser_rejects_everything_else(raw: str) -> None:
    with pytest.raises(ValueError, match="duration"):
        to_minutes(raw)
