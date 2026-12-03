"""API-5 (rate limits) and API-6 (logs hold no query string, coordinates, IP or key)."""

import logging

import httpx
import pytest
import respx
from fastapi.testclient import TestClient
from limits.storage import MemoryStorage

from app.db.memory import MemoryStore
from app.main import create_app
from mock_upstream import synthetic
from tests.conftest import NOW, TEST_KEY, live_settings, mock_settings
from tests.helpers import FASTING_PATH, NISAB_PATH, serve_prayer_times

CLIENT_IP = "203.0.113.9"
FREE_TEXT = "TEST-FREE-TEXT-from-a-person"


def test_api_5_the_sixty_first_request_in_a_minute_from_one_address_is_429() -> None:
    """API-5"""
    with TestClient(create_app(mock_settings(), store=MemoryStore()), client=(CLIENT_IP, 5000)) as one:
        statuses = [one.get("/health").status_code for _ in range(61)]
        retry = one.get("/health")

    assert statuses[:60] == [200] * 60
    assert statuses[60] == 429
    assert retry.json() == {"detail": "Too many requests."}
    assert retry.headers["Retry-After"] == "60"


def test_api_5_the_limit_is_per_address() -> None:
    """API-5"""
    app = create_app(mock_settings(), store=MemoryStore())
    with TestClient(app, client=("198.51.100.1", 1)) as noisy, TestClient(app, client=("198.51.100.2", 1)) as quiet:
        for _ in range(61):
            noisy.get("/health")
        assert noisy.get("/health").status_code == 429
        assert quiet.get("/health").status_code == 200


def test_the_limiter_holds_addresses_in_memory_only() -> None:
    app = create_app(mock_settings(), store=MemoryStore())
    assert isinstance(app.state.limiter.limiter.storage, MemoryStorage)


def test_api_6_logs_contain_no_query_coordinates_ip_key_or_free_text(
    caplog: pytest.LogCaptureFixture, upstream: respx.MockRouter
) -> None:
    """API-6: every route, success and failure paths, with everything logged at DEBUG."""
    serve_prayer_times(upstream)
    upstream.get(FASTING_PATH).mock(return_value=httpx.Response(500, text="boom"))
    upstream.get(NISAB_PATH).mock(return_value=httpx.Response(200, json=synthetic.nisab("cad")))
    store = MemoryStore()
    report = {
        "lessonId": "1.3",
        "blockId": "b7",
        "contentVersion": "1",
        "message": FREE_TEXT,
        "appVersion": "1.0.0",
    }
    headers = {"X-Forwarded-For": CLIENT_IP}
    params = {"lat": "43.65", "lon": "-79.38", "from": "2026-11-29", "days": "2"}

    app = create_app(live_settings(), store=store, clock=lambda: NOW)
    with caplog.at_level(logging.DEBUG), TestClient(app, client=(CLIENT_IP, 4242)) as api:
        api.get("/prayer-times", params=params, headers=headers)
        api.get("/prayer-times", params={**params, "lat": "43.651"}, headers=headers)  # 422
        api.get("/fasting", params={"lat": "43.65", "lon": "-79.38"}, headers=headers)  # 502
        api.get("/nisab", params={"currency": "CAD"}, headers=headers)
        api.get("/nisab", params={"currency": "ZZZ"}, headers=headers)  # 422
        api.get("/directory", headers=headers)
        api.get("/config", headers=headers)
        api.post("/report-content", json=report, headers=headers)
        api.post("/report-content", content=b"x" * 9000, headers=headers)  # 413

    logged = "\n".join(f"{r.name} {r.getMessage()} {r.exc_text or ''} {r.stack_info or ''}" for r in caplog.records)
    assert "/prayer-times" in logged, "the server did log; the test is not vacuous"
    for forbidden in (
        "43.65",
        "-79.38",
        "43.651",
        "lat=",
        "lon=",
        "?",
        CLIENT_IP,
        "testclient",
        TEST_KEY,
        "api_key",
        FREE_TEXT,
        "from=",
    ):
        assert forbidden not in logged, forbidden


def test_httpx_and_driver_loggers_cannot_emit_request_urls() -> None:
    """httpx logs full URLs (key included) at INFO by default. The app silences it below WARNING."""
    create_app()
    for name in ("httpx", "httpcore", "sqlalchemy.engine"):
        assert logging.getLogger(name).getEffectiveLevel() >= logging.WARNING, name


def test_the_default_settings_object_hides_every_secret() -> None:
    settings = live_settings()
    assert TEST_KEY not in repr(settings)
    assert TEST_KEY not in str(settings)
