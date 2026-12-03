"""Fixes for the G1 privacy gate findings (2 Dec 2026): date window, coordinate rounding, log hygiene, process-wide
upstream cap, coarse timestamps, report id patterns and the Retry-After header in the contract."""

import asyncio
import datetime as dt
import json
import logging
from pathlib import Path
from typing import Any

import httpx
import pytest
import respx
from fastapi.testclient import TestClient
from pydantic import SecretStr

from app.db.memory import MemoryStore
from app.db.store import PRAYER_TTL
from app.export_openapi import render_openapi
from app.main import create_app
from app.schemas.common import DATE_WINDOW_FUTURE_DAYS, DATE_WINDOW_PAST_DAYS
from app.schemas.fasting import FastingQuery
from app.schemas.prayer_times import PrayerTimesQuery, School
from app.services import cache, fasting_nisab
from app.services import prayer_times as prayer_service
from app.upstream.client import MAX_CONCURRENT_UPSTREAM_CALLS, IslamicApiClient, coordinate
from mock_upstream import synthetic
from tests.conftest import NOW, TEST_KEY, UPSTREAM_BASE, FakeClock, live_settings
from tests.fixtures import record
from tests.helpers import serve_fasting, serve_nisab, serve_prayer_times

TODAY = NOW.date()
GOOD_REPORT = {
    "lessonId": "1.3",
    "blockId": "b7",
    "contentVersion": "2026.12.1",
    "message": "Typo in the second paragraph.",
    "appVersion": "1.0.0",
}
LONG_LAT, LONG_LON = 43.65129, -79.38491
RECORDER_KEY = "RECORDER-TEST-KEY-0123456789abcdef"
HOST = "https://islamicapi.com"
PRAYER_PARAMS = {"lat": "43.65", "lon": "-79.38", "date": "2026-11-29", "method": "2", "school": "1"}


# --- items 1 and 4: the date window ---------------------------------------------------------------------------


def test_the_window_is_two_days_back_and_sixty_ahead() -> None:
    """Back for a device west of UTC, ahead for the 12 day notification plan plus a month view; far inside 400 days."""
    assert (DATE_WINDOW_PAST_DAYS, DATE_WINDOW_FUTURE_DAYS) == (2, 60)


@pytest.mark.parametrize(
    "start",
    [
        TODAY - dt.timedelta(days=3),
        TODAY + dt.timedelta(days=61),
        dt.date(1, 1, 1),
        dt.date(9999, 12, 31),
    ],
)
def test_api_3_prayer_times_from_outside_the_window_is_422_with_no_upstream_call(
    api: TestClient, upstream: respx.MockRouter, store: MemoryStore, start: dt.date
) -> None:
    """API-3"""
    route = serve_prayer_times(upstream)

    response = api.get(
        "/prayer-times", params={"lat": "43.65", "lon": "-79.38", "from": start.isoformat(), "days": "30"}
    )

    assert response.status_code == 422
    assert route.call_count == 0
    assert store.prayer_writes == 0


@pytest.mark.parametrize("offset", [-DATE_WINDOW_PAST_DAYS, DATE_WINDOW_FUTURE_DAYS])
def test_prayer_times_from_the_edge_of_the_window_is_served(
    api: TestClient, upstream: respx.MockRouter, offset: int
) -> None:
    serve_prayer_times(upstream)
    start = TODAY + dt.timedelta(days=offset)

    response = api.get("/prayer-times", params={"lat": "43.65", "lon": "-79.38", "from": start.isoformat()})

    assert response.status_code == 200
    assert response.json()["days"][0]["date"] == start.isoformat()


@pytest.mark.parametrize(
    "start", [TODAY - dt.timedelta(days=3), TODAY + dt.timedelta(days=61), dt.date(1, 1, 1), dt.date(9999, 12, 31)]
)
def test_api_3_fasting_date_outside_the_window_is_422_with_no_upstream_call(
    api: TestClient, upstream: respx.MockRouter, start: dt.date
) -> None:
    """API-3"""
    route = serve_fasting(upstream)

    response = api.get("/fasting", params={"lat": "43.65", "lon": "-79.38", "date": start.isoformat()})

    assert response.status_code == 422
    assert route.call_count == 0


def test_fasting_uses_the_devices_date_and_echoes_it(api: TestClient, upstream: respx.MockRouter) -> None:
    route = serve_fasting(upstream)
    tomorrow = TODAY + dt.timedelta(days=1)

    response = api.get("/fasting", params={"lat": "43.65", "lon": "-79.38", "date": tomorrow.isoformat()})

    assert response.status_code == 200
    assert response.json()["date"] == tomorrow.isoformat()
    assert dict(route.calls.last.request.url.params)["date"] == tomorrow.isoformat()


def test_fasting_without_a_date_still_means_today_and_says_so(api: TestClient, upstream: respx.MockRouter) -> None:
    serve_fasting(upstream)

    response = api.get("/fasting", params={"lat": "43.65", "lon": "-79.38"})

    assert response.json()["date"] == TODAY.isoformat()


def test_fasting_cache_is_per_requested_date(api: TestClient, upstream: respx.MockRouter) -> None:
    route = serve_fasting(upstream)
    base = {"lat": "43.65", "lon": "-79.38"}

    api.get("/fasting", params=base)
    api.get("/fasting", params={**base, "date": TODAY.isoformat()})  # same day: a hit
    api.get("/fasting", params={**base, "date": (TODAY + dt.timedelta(days=1)).isoformat()})

    assert route.call_count == 2


# --- item 2a: rounding is enforced at the last step before every sink -----------------------------------------


def test_coordinate_rounds_and_never_prints_negative_zero() -> None:
    assert coordinate(LONG_LAT) == "43.65"
    assert coordinate(LONG_LON) == "-79.38"
    assert coordinate(-0.001) == "0.00"
    assert coordinate(43.656) == "43.66"
    assert coordinate(1 / 3) == "0.33"


@pytest.mark.anyio
async def test_unrounded_coordinates_reach_neither_the_upstream_nor_a_cache_key_nor_a_log(
    upstream: respx.MockRouter, caplog: pytest.LogCaptureFixture
) -> None:
    """The request model rejects more than 2 dp, so build the queries unchecked to prove the service layer rounds."""
    prayer_route = serve_prayer_times(upstream)
    fasting_route = serve_fasting(upstream)
    store = MemoryStore()
    prayer_query = PrayerTimesQuery.model_construct(
        lat=LONG_LAT, lon=LONG_LON, from_=TODAY, days=1, method=2, school=School.STANDARD
    )
    fasting_query = FastingQuery.model_construct(lat=LONG_LAT, lon=LONG_LON, method=2, date=TODAY)
    async with httpx.AsyncClient(base_url=UPSTREAM_BASE) as http:
        client = IslamicApiClient(http, SecretStr(TEST_KEY))
        with caplog.at_level(logging.DEBUG):
            await prayer_service.prayer_times(prayer_query, store=store, upstream=client, now=NOW)
            await fasting_nisab.fasting(fasting_query, store=store, upstream=client, now=NOW)

    for route in (prayer_route, fasting_route):
        sent = dict(route.calls.last.request.url.params)
        assert (sent["lat"], sent["lon"]) == ("43.65", "-79.38")
    assert [key[0] for key in store.prayer] == ["43.65,-79.38"]
    assert prayer_service.area_key(LONG_LAT, LONG_LON) == "43.65,-79.38"
    expected = cache.params_hash({"area": "43.65,-79.38", "method": 2, "date": TODAY.isoformat()})
    assert [key[1] for key in store.api] == [expected]
    everything = json.dumps([str(k) for k in store.prayer] + [str(k) for k in store.api]) + caplog.text
    for raw in ("43.6512", "79.3849", "43.651", "79.384"):
        assert raw not in everything


# --- item 2b: the recorder never prints exception text --------------------------------------------------------


def test_the_recorder_prints_nothing_from_an_error_that_contains_the_url_and_key(
    tmp_path: Path, capsys: pytest.CaptureFixture[str]
) -> None:
    leaky = f"cannot reach {HOST}/api/v1/prayer-time/?lat=43.65&lon=-79.38&api_key={RECORDER_KEY}"
    plan = [record.Request("/api/v1/prayer-time/", PRAYER_PARAMS, "prayer Toronto")]
    with respx.mock(base_url=HOST) as mock:
        mock.get("/api/v1/prayer-time/").mock(side_effect=httpx.ConnectError(leaky))
        with httpx.Client(base_url=HOST) as http:
            summary = record.record(http, RECORDER_KEY, plan, tmp_path, throttle_s=0)

    out = capsys.readouterr()
    shown = out.out + out.err + "".join(summary.problems)
    assert RECORDER_KEY not in shown
    assert "api_key" not in shown
    assert "43.65" not in shown
    assert "islamicapi.com" not in shown
    assert "prayer Toronto" in shown, "the label is still printed, so the test is not vacuous"


def test_the_recorder_prints_nothing_from_a_body_that_is_not_json(
    tmp_path: Path, capsys: pytest.CaptureFixture[str]
) -> None:
    plan = [record.Request("/api/v1/prayer-time/", PRAYER_PARAMS, "prayer Toronto")]
    with respx.mock(base_url=HOST) as mock:
        mock.get("/api/v1/prayer-time/").respond(text=f"<html>api_key={RECORDER_KEY}</html>")
        with httpx.Client(base_url=HOST) as http:
            summary = record.record(http, RECORDER_KEY, plan, tmp_path, throttle_s=0)

    out = capsys.readouterr()
    assert RECORDER_KEY not in out.out + out.err + "".join(summary.problems)
    assert "prayer Toronto" in out.out


# --- item 8: instructions only ---------------------------------------------------------------------------------


def test_the_recorder_instructions_never_put_the_key_on_the_command_line() -> None:
    readme = (Path(record.__file__).parent / "islamicapi" / "README.md").read_text()
    for text in (readme, record.__doc__ or ""):
        assert "read -rs ISLAMICAPI_KEY" in text
        assert "ISLAMICAPI_KEY=<" not in text
        assert "ISLAMICAPI_KEY=..." not in text


# --- item 5: a process-wide cap on concurrent upstream calls --------------------------------------------------


@pytest.mark.anyio
async def test_upstream_calls_are_capped_across_requests() -> None:
    in_flight = 0
    peak = 0

    async def slow(request: httpx.Request) -> httpx.Response:
        nonlocal in_flight, peak
        in_flight += 1
        peak = max(peak, in_flight)
        await asyncio.sleep(0.01)
        in_flight -= 1
        return httpx.Response(200, json=synthetic.prayer_time(dt.date.fromisoformat(request.url.params["date"]), 1))

    with respx.mock(base_url=UPSTREAM_BASE) as mock:
        mock.get("/api/v1/prayer-time/").mock(side_effect=slow)
        async with httpx.AsyncClient(base_url=UPSTREAM_BASE) as http:
            client = IslamicApiClient(http, SecretStr(TEST_KEY), max_concurrent=3)
            days = [TODAY + dt.timedelta(days=i) for i in range(12)]
            await asyncio.gather(*(client.prayer_time(lat=43.65, lon=-79.38, date=d, method=2, school=1) for d in days))

    assert peak == 3


def test_the_default_process_wide_cap_is_eight() -> None:
    assert MAX_CONCURRENT_UPSTREAM_CALLS == 8


# --- item 6: coarse timestamps ---------------------------------------------------------------------------------


def midnight(now: dt.datetime) -> dt.datetime:
    return now.replace(hour=0, minute=0, second=0, microsecond=0)


def test_area_keyed_rows_and_reports_are_stamped_with_the_day_only(
    upstream: respx.MockRouter, clock: FakeClock
) -> None:
    clock.now = dt.datetime(2026, 11, 29, 13, 47, 12, 123456, tzinfo=dt.UTC)
    serve_prayer_times(upstream)
    serve_fasting(upstream)
    store = MemoryStore()
    with TestClient(create_app(live_settings(), store=store, clock=clock)) as api:
        api.get("/prayer-times", params={"lat": "43.65", "lon": "-79.38"})
        api.get("/fasting", params={"lat": "43.65", "lon": "-79.38"})
        api.post("/report-content", json=GOOD_REPORT)

    assert {row[1] for row in store.prayer.values()} == {midnight(clock.now)}
    assert {row[1] for row in store.api.values()} == {midnight(clock.now)}
    assert store.report_times == [midnight(clock.now)]


def test_the_nisab_cache_keeps_its_exact_time_for_the_twelve_hour_expiry(
    upstream: respx.MockRouter, clock: FakeClock
) -> None:
    clock.now = dt.datetime(2026, 11, 29, 13, 47, 12, 123456, tzinfo=dt.UTC)
    route = serve_nisab(upstream)
    store = MemoryStore()
    with TestClient(create_app(live_settings(), store=store, clock=clock)) as api:
        api.get("/nisab", params={"currency": "CAD"})
        assert [row[1] for row in store.api.values()] == [clock.now]
        clock.advance(hours=11, minutes=59)
        api.get("/nisab", params={"currency": "CAD"})
        assert route.call_count == 1
        clock.advance(minutes=2)
        api.get("/nisab", params={"currency": "CAD"})
        assert route.call_count == 2


@pytest.mark.anyio
async def test_the_400_day_expiry_is_still_correct_with_day_stamps() -> None:
    wrote = dt.datetime(2026, 11, 29, 23, 59, 59, tzinfo=dt.UTC)
    store = MemoryStore()
    await cache.write_prayer_days(store, "43.65,-79.38", 2, 1, {TODAY: {"x": 1}}, now=wrote)

    async def fresh(now: dt.datetime) -> dict[dt.date, dict[str, Any]]:
        return await store.get_prayer_days("43.65,-79.38", [TODAY], 2, 1, fresh_after=now - PRAYER_TTL)

    assert len(await fresh(wrote + dt.timedelta(days=399))) == 1
    assert await fresh(wrote + dt.timedelta(days=401)) == {}


# --- item 7: report id patterns --------------------------------------------------------------------------------


@pytest.mark.parametrize(
    ("field", "value"),
    [
        ("lessonId", "1.1"),
        ("lessonId", "7.8"),
        ("lessonId", "3.12"),
        ("blockId", "b1"),
        ("blockId", "b123"),
        ("contentVersion", "0.1.0"),
        ("contentVersion", "2026.12.1"),
        ("appVersion", "1.0.0"),
        ("appVersion", "1"),
        ("appVersion", "1.2.3-beta.1"),
    ],
)
def test_report_ids_in_the_shapes_the_content_pack_uses_are_accepted(
    client: TestClient, field: str, value: str
) -> None:
    assert client.post("/report-content", json={**GOOD_REPORT, field: value}).status_code == 202


@pytest.mark.parametrize(
    ("field", "value"),
    [
        ("lessonId", "three.four"),
        ("lessonId", "3"),
        ("lessonId", "3.4.5"),
        ("lessonId", "3.4 "),
        ("lessonId", "../../etc"),
        ("lessonId", "3.4\n"),
        ("lessonId", "<b>3.4</b>"),
        ("lessonId", "٣.٤"),
        ("blockId", "7"),
        ("blockId", "b"),
        ("blockId", "B7"),
        ("blockId", "b7; drop table"),
        ("blockId", "b7\n"),
        ("contentVersion", "latest"),
        ("contentVersion", "1.0.0 hello"),
        ("appVersion", "my phone"),
        ("appVersion", "1.0.0\n"),
    ],
)
def test_report_ids_in_any_other_shape_are_422(client: TestClient, field: str, value: str) -> None:
    assert client.post("/report-content", json={**GOOD_REPORT, field: value}).status_code == 422


# --- item 4: the contract ---------------------------------------------------------------------------------------


def test_retry_after_is_declared_on_429_502_and_503() -> None:
    spec = json.loads(render_openapi())
    declared: list[tuple[str, str]] = []
    for path, methods in spec["paths"].items():
        for operation in methods.values():
            for status, response in operation["responses"].items():
                if status in {"429", "502", "503"} and (path, status) != ("/health/upstream", "503"):
                    assert "Retry-After" in response.get("headers", {}), f"{path} {status}"
                    declared.append((path, status))
    assert ("/prayer-times", "502") in declared
    assert ("/report-content", "503") in declared


def test_the_fasting_contract_has_an_optional_date_and_a_required_echo() -> None:
    spec = json.loads(render_openapi())
    parameters = {p["name"]: p for p in spec["paths"]["/fasting"]["get"]["parameters"]}
    assert parameters["date"]["required"] is False
    assert "date" in spec["components"]["schemas"]["FastingResponse"]["required"]
