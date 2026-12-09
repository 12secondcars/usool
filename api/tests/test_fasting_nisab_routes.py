"""GET /fasting and GET /nisab, mirroring API-1 to API-4: contract shape, cache hit, 422 without upstream, 502."""

import httpx
import pytest
import respx
from fastapi.testclient import TestClient

from app.db.memory import MemoryStore
from app.schemas.fasting import FastingResponse
from app.schemas.nisab import NisabResponse
from mock_upstream import synthetic
from tests.conftest import TEST_KEY, FakeClock
from tests.helpers import FASTING_PATH, NISAB_PATH, serve_fasting, serve_nisab

FASTING = {"lat": "43.65", "lon": "-79.38", "method": "2"}


def test_api_1_fasting_matches_the_response_model(api: TestClient, upstream: respx.MockRouter) -> None:
    """API-1 for /fasting"""
    route = serve_fasting(upstream)

    response = api.get("/fasting", params=FASTING)

    assert response.status_code == 200
    body = FastingResponse.model_validate(response.json())
    assert (body.suhur_ends, body.iftar, body.length_minutes) == ("04:50", "17:30", 760)
    assert response.json() == {"date": "2026-11-29", "suhurEnds": "04:50", "iftar": "17:30", "lengthMinutes": 760}
    sent = dict(route.calls.last.request.url.params)
    assert (sent["lat"], sent["lon"], sent["method"], sent["date"]) == ("43.65", "-79.38", "2", "2026-11-29")
    assert sent["api_key"] == TEST_KEY


def test_api_2_fasting_second_request_is_a_cache_hit(api: TestClient, upstream: respx.MockRouter) -> None:
    """API-2 for /fasting"""
    route = serve_fasting(upstream)
    first = api.get("/fasting", params=FASTING)

    second = api.get("/fasting", params=FASTING)

    assert route.call_count == 1
    assert second.json() == first.json()


def test_fasting_cache_is_per_location_method_and_day(
    api: TestClient, upstream: respx.MockRouter, clock: FakeClock
) -> None:
    route = serve_fasting(upstream)
    api.get("/fasting", params=FASTING)
    api.get("/fasting", params={**FASTING, "method": "3"})
    api.get("/fasting", params={**FASTING, "lat": "45.50"})
    clock.advance(days=1)
    api.get("/fasting", params=FASTING)

    assert route.call_count == 4


def test_api_3_fasting_invalid_input_is_422_without_an_upstream_call(
    api: TestClient, upstream: respx.MockRouter
) -> None:
    """API-3 for /fasting"""
    route = serve_fasting(upstream)

    for params in ({**FASTING, "lat": "43.651"}, {**FASTING, "method": "99"}, {**FASTING, "x": "1"}, {"lat": "1"}):
        assert api.get("/fasting", params=params).status_code == 422

    assert route.call_count == 0


@pytest.mark.parametrize(
    "failure",
    [httpx.Response(500), httpx.Response(200, text="not json"), httpx.ReadTimeout("slow")],
)
def test_api_4_fasting_upstream_failure_is_502_without_a_cache_write(
    api: TestClient, upstream: respx.MockRouter, store: MemoryStore, failure: httpx.Response | Exception
) -> None:
    """API-4 for /fasting"""
    upstream.get(FASTING_PATH).mock(side_effect=[failure])

    response = api.get("/fasting", params=FASTING)

    assert response.status_code == 502
    assert response.headers["Retry-After"] == "60"
    assert store.api_writes == 0


def test_api_1_nisab_matches_the_response_model(api: TestClient, upstream: respx.MockRouter) -> None:
    """API-1 for /nisab"""
    route = serve_nisab(upstream)

    response = api.get("/nisab", params={"currency": "CAD"})

    assert response.status_code == 200
    body = NisabResponse.model_validate(response.json())
    assert body.currency == "CAD"
    assert (body.gold.total, body.gold.per_gram) == (8542.5, 100.5)
    assert (body.silver.total, body.silver.per_gram) == (743.75, 1.25)
    assert body.updated_at.isoformat() == synthetic.SYNTHETIC_UPDATED_AT
    sent = dict(route.calls.last.request.url.params)
    assert (sent["standard"], sent["currency"], sent["unit"]) == ("common", "cad", "g")


def test_api_2_nisab_is_cached_for_twelve_hours(api: TestClient, upstream: respx.MockRouter, clock: FakeClock) -> None:
    """API-2 for /nisab"""
    route = serve_nisab(upstream)
    api.get("/nisab", params={"currency": "CAD"})

    clock.advance(hours=11, minutes=59)
    api.get("/nisab", params={"currency": "CAD"})
    assert route.call_count == 1

    clock.advance(minutes=2)
    api.get("/nisab", params={"currency": "CAD"})
    assert route.call_count == 2

    api.get("/nisab", params={"currency": "USD"})
    assert route.call_count == 3


def test_api_3_nisab_invalid_input_is_422_without_an_upstream_call(api: TestClient, upstream: respx.MockRouter) -> None:
    """API-3 for /nisab"""
    route = serve_nisab(upstream)

    for params in ({"currency": "cad"}, {"currency": "CA"}, {"currency": "CADD"}, {}, {"currency": "CAD", "x": "1"}):
        assert api.get("/nisab", params=params).status_code == 422

    assert route.call_count == 0


def test_a_currency_the_upstream_does_not_know_is_422_and_not_cached(
    api: TestClient, upstream: respx.MockRouter, store: MemoryStore
) -> None:
    serve_nisab(upstream)

    response = api.get("/nisab", params={"currency": "ZZZ"})

    assert response.status_code == 422
    assert response.json() == {"detail": "That currency is not supported."}
    assert store.api_writes == 0


@pytest.mark.parametrize("failure", [httpx.Response(503), httpx.Response(200, json={"status": "success"})])
def test_api_4_nisab_upstream_failure_is_502_without_a_cache_write(
    api: TestClient, upstream: respx.MockRouter, store: MemoryStore, failure: httpx.Response
) -> None:
    """API-4 for /nisab"""
    upstream.get(NISAB_PATH).mock(side_effect=[failure])

    response = api.get("/nisab", params={"currency": "CAD"})

    assert response.status_code == 502
    assert response.headers["Retry-After"] == "60"
    assert store.api_writes == 0
    assert TEST_KEY not in response.text


def test_a_nisab_in_the_wrong_unit_is_never_passed_on(api: TestClient, upstream: respx.MockRouter) -> None:
    upstream.get(NISAB_PATH).respond(json={**synthetic.nisab("cad"), "weight_unit": "oz"})

    assert api.get("/nisab", params={"currency": "CAD"}).status_code == 502
