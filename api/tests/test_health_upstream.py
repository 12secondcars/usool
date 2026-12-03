"""GET /health/upstream: a cached synthetic check of islamicapi.com (Toronto, today). Never leaks the key or payload."""

import httpx
import respx
from fastapi.testclient import TestClient

from mock_upstream import synthetic
from tests.conftest import TEST_KEY, FakeClock
from tests.helpers import PRAYER_PATH, serve_prayer_times


def test_a_healthy_upstream_is_ok_and_the_probe_asks_for_toronto_today(
    api: TestClient, upstream: respx.MockRouter
) -> None:
    route = serve_prayer_times(upstream)

    response = api.get("/health/upstream")

    assert response.status_code == 200
    body = response.json()
    assert body["status"] == "ok"
    assert body["reason"] is None
    assert body["checkedAt"].startswith("2026-11-29T12:00:00")
    sent = dict(route.calls.last.request.url.params)
    assert (sent["lat"], sent["lon"], sent["date"]) == ("43.65", "-79.38", "2026-11-29")


def test_the_probe_is_cached_for_fifteen_minutes_so_it_never_fans_out(
    api: TestClient, upstream: respx.MockRouter, clock: FakeClock
) -> None:
    route = serve_prayer_times(upstream)
    for _ in range(5):
        assert api.get("/health/upstream").status_code == 200
    assert route.call_count == 1

    clock.advance(minutes=14, seconds=59)
    api.get("/health/upstream")
    assert route.call_count == 1

    clock.advance(seconds=2)
    api.get("/health/upstream")
    assert route.call_count == 2


def test_a_failing_upstream_is_503_with_a_reason_and_nothing_else(api: TestClient, upstream: respx.MockRouter) -> None:
    upstream.get(PRAYER_PATH).mock(return_value=httpx.Response(500, text=f"secret payload {TEST_KEY}"))

    response = api.get("/health/upstream")

    assert response.status_code == 503
    assert response.json()["status"] == "down"
    assert response.json()["reason"] == "bad_status"
    assert TEST_KEY not in response.text
    assert "secret payload" not in response.text


def test_each_failure_kind_is_named(api: TestClient, upstream: respx.MockRouter, clock: FakeClock) -> None:
    cases: list[tuple[httpx.Response | Exception, str]] = [
        (httpx.ReadTimeout("slow"), "timeout"),
        (httpx.ConnectError("down"), "unreachable"),
        (httpx.Response(200, text="not json"), "bad_shape"),
        (httpx.Response(200, json=synthetic.error(200, "x")), "bad_shape"),
    ]
    for failure, reason in cases:
        upstream.get(PRAYER_PATH).mock(side_effect=[failure])
        assert api.get("/health/upstream").json()["reason"] == reason
        clock.advance(minutes=2)  # past the short failure cache


def test_a_failure_is_remembered_for_one_minute_and_recovery_is_seen_quickly(
    api: TestClient, upstream: respx.MockRouter, clock: FakeClock
) -> None:
    route = upstream.get(PRAYER_PATH).mock(return_value=httpx.Response(500))
    api.get("/health/upstream")
    api.get("/health/upstream")
    assert route.call_count == 1

    serve_prayer_times(upstream)
    clock.advance(seconds=61)
    assert api.get("/health/upstream").status_code == 200


def test_health_upstream_takes_no_parameters(api: TestClient) -> None:
    assert api.get("/health/upstream", params={"lat": "43.65"}).status_code == 422
