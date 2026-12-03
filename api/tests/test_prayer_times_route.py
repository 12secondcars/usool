"""GET /prayer-times against a respx upstream: API-1, API-2, API-3 and the route side of API-4."""

import datetime as dt
from typing import Any

import httpx
import pytest
import respx
from fastapi.testclient import TestClient

from app.db.memory import MemoryStore
from app.db.store import StoreUnavailableError
from app.schemas.prayer_times import PrayerTimesResponse
from mock_upstream import synthetic
from tests.conftest import NOW, TEST_KEY
from tests.helpers import PRAYER_PATH, serve_prayer_times

PARAMS = {"lat": "43.65", "lon": "-79.38", "from": "2026-11-29", "days": "3", "method": "2", "school": "1"}


def test_api_1_valid_request_matches_the_response_model_and_calls_upstream_once_per_date(
    api: TestClient, upstream: respx.MockRouter
) -> None:
    """API-1"""
    route = serve_prayer_times(upstream)

    response = api.get("/prayer-times", params=PARAMS)

    assert response.status_code == 200
    body = PrayerTimesResponse.model_validate(response.json())
    assert [str(d.date) for d in body.days] == ["2026-11-29", "2026-11-30", "2026-12-01"]
    assert route.call_count == 3
    sent = [dict(call.request.url.params) for call in route.calls]
    assert sorted(s["date"] for s in sent) == ["2026-11-29", "2026-11-30", "2026-12-01"]
    for params in sent:
        assert (params["lat"], params["lon"], params["method"], params["school"]) == ("43.65", "-79.38", "2", "1")
        assert params["api_key"] == TEST_KEY


def test_the_response_is_the_documented_normalised_shape(api: TestClient, upstream: respx.MockRouter) -> None:
    serve_prayer_times(upstream)

    day = api.get("/prayer-times", params={**PARAMS, "days": "1"}).json()["days"][0]

    assert day == {
        "date": "2026-11-29",
        "fajr": "05:00",
        "sunrise": "06:30",
        "zuhr": "12:00",
        "asr": "15:30",
        "maghrib": "17:30",
        "isha": "19:00",
        "hijri": {"day": 1, "month": 1, "monthName": "TEST-MONTH-1", "year": 1448},
        "avoid": {
            "sunrise": {"start": "06:30", "end": "06:45"},
            "beforeNoon": {"start": "11:50", "end": "12:00"},
            "sunset": {"start": "17:15", "end": "17:30"},
        },
    }


def test_hanafi_asr_comes_from_school_two(api: TestClient, upstream: respx.MockRouter) -> None:
    serve_prayer_times(upstream)

    standard = api.get("/prayer-times", params={**PARAMS, "days": "1"}).json()["days"][0]["asr"]
    hanafi = api.get("/prayer-times", params={**PARAMS, "days": "1", "school": "2"}).json()["days"][0]["asr"]

    assert (standard, hanafi) == ("15:30", "16:10")


def test_from_defaults_to_today(api: TestClient, upstream: respx.MockRouter) -> None:
    route = serve_prayer_times(upstream)

    params = {k: v for k, v in PARAMS.items() if k not in {"from", "days"}}
    response = api.get("/prayer-times", params=params)

    assert response.status_code == 200
    assert route.calls.last.request.url.params["date"] == NOW.date().isoformat()


def test_api_2_second_identical_request_is_served_from_the_cache(
    api: TestClient, upstream: respx.MockRouter, store: MemoryStore
) -> None:
    """API-2"""
    route = serve_prayer_times(upstream)
    first = api.get("/prayer-times", params=PARAMS)
    assert route.call_count == 3

    second = api.get("/prayer-times", params=PARAMS)

    assert route.call_count == 3, "zero upstream calls the second time"
    assert second.json() == first.json()
    assert {key[0] for key in store.prayer} == {"43.65,-79.38"}, "cache key holds the 2 dp area and nothing finer"


def test_only_the_uncached_dates_are_fetched(api: TestClient, upstream: respx.MockRouter) -> None:
    route = serve_prayer_times(upstream)
    api.get("/prayer-times", params={**PARAMS, "days": "3"})

    response = api.get("/prayer-times", params={**PARAMS, "days": "5"})

    assert route.call_count == 5
    assert len(response.json()["days"]) == 5


def test_the_cache_is_per_method_and_school(api: TestClient, upstream: respx.MockRouter) -> None:
    route = serve_prayer_times(upstream)
    api.get("/prayer-times", params={**PARAMS, "days": "1"})
    api.get("/prayer-times", params={**PARAMS, "days": "1", "school": "2"})
    api.get("/prayer-times", params={**PARAMS, "days": "1", "method": "3"})

    assert route.call_count == 3


def test_a_corrupt_cache_row_is_refetched_not_served(
    api: TestClient, upstream: respx.MockRouter, store: MemoryStore
) -> None:
    route = serve_prayer_times(upstream)
    api.get("/prayer-times", params={**PARAMS, "days": "1"})
    (key,) = store.prayer
    store.prayer[key] = ({"fajr": "not a time"}, NOW)

    response = api.get("/prayer-times", params={**PARAMS, "days": "1"})

    assert response.status_code == 200
    assert response.json()["days"][0]["fajr"] == "05:00"
    assert route.call_count == 2


@pytest.mark.parametrize(
    "mutation",
    [
        {"lat": "43.651"},
        {"lon": "-79.383"},
        {"lat": "91"},
        {"lon": "181"},
        {"days": "0"},
        {"days": "31"},
        {"method": "99"},
        {"school": "3"},
        {"from": "tomorrow"},
        {"unknown": "1"},
    ],
)
def test_api_3_invalid_input_is_422_with_no_upstream_call(
    api: TestClient, upstream: respx.MockRouter, mutation: dict[str, str]
) -> None:
    """API-3"""
    route = serve_prayer_times(upstream)

    response = api.get("/prayer-times", params={**PARAMS, **mutation})

    assert response.status_code == 422
    assert route.call_count == 0


@pytest.mark.parametrize(
    "failure",
    [
        {"status_code": 500, "text": "boom"},
        {"status_code": 200, "text": "<html>maintenance</html>"},
        {"status_code": 200, "json": {"code": 200, "status": "success", "data": {}}},
    ],
)
def test_api_4_upstream_failure_is_502_with_retry_after_and_writes_no_cache(
    api: TestClient, upstream: respx.MockRouter, store: MemoryStore, failure: dict[str, Any]
) -> None:
    """API-4"""
    first_day_ok = [
        httpx.Response(200, json=synthetic.prayer_time(dt.date(2026, 11, 29))),
        httpx.Response(**failure),
        httpx.Response(**failure),
    ]
    upstream.get(PRAYER_PATH).mock(side_effect=first_day_ok)

    response = api.get("/prayer-times", params=PARAMS)

    assert response.status_code == 502
    assert response.headers["Retry-After"] == "60"
    assert store.prayer_writes == 0, "one good date must not be cached when the request as a whole failed"
    assert TEST_KEY not in response.text
    assert "43.65" not in response.text


def test_api_4_timeout_is_502(api: TestClient, upstream: respx.MockRouter, store: MemoryStore) -> None:
    """API-4"""
    upstream.get(PRAYER_PATH).mock(side_effect=httpx.ReadTimeout("slow"))

    response = api.get("/prayer-times", params=PARAMS)

    assert response.status_code == 502
    assert response.headers["Retry-After"] == "60"
    assert store.prayer_writes == 0


def test_a_cache_that_cannot_be_read_or_written_does_not_stop_a_good_answer(
    api: TestClient, upstream: respx.MockRouter, store: MemoryStore, monkeypatch: pytest.MonkeyPatch
) -> None:
    serve_prayer_times(upstream)

    async def broken(*_args: object, **_kwargs: object) -> None:
        raise StoreUnavailableError

    monkeypatch.setattr(store, "get_prayer_days", broken)
    monkeypatch.setattr(store, "put_prayer_days", broken)

    assert api.get("/prayer-times", params=PARAMS).status_code == 200
