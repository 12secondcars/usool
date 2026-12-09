"""Sentry: off without a DSN; every event scrubbed; the 502 path sends an event without the query (API-4)."""

import json
from collections.abc import Iterator
from typing import Any

import httpx
import pytest
import respx
import sentry_sdk
from fastapi.testclient import TestClient
from pydantic import SecretStr
from sentry_sdk.envelope import Envelope
from sentry_sdk.transport import Transport

from app.db.memory import MemoryStore
from app.main import create_app
from app.observability.sentry import init_sentry, scrub_event, sentry_options
from app.settings import Settings
from tests.conftest import TEST_KEY, FakeClock, live_settings
from tests.helpers import PRAYER_PATH

DSN = "https://publickey@o0.ingest.invalid/1"


class Capture(Transport):
    """Collects what would have been sent to Sentry."""

    def __init__(self, options: dict[str, Any] | None = None) -> None:
        super().__init__(options)
        self.events: list[dict[str, Any]] = []

    def capture_envelope(self, envelope: Envelope) -> None:
        event = envelope.get_event()
        if event is not None:
            self.events.append(dict(event))


@pytest.fixture
def sentry() -> Iterator[Capture]:
    capture = Capture()
    options = sentry_options(Settings(sentry_dsn=SecretStr(DSN), islamicapi_key=SecretStr(TEST_KEY)))
    sentry_sdk.init(**{**options, "transport": capture})
    yield capture
    sentry_sdk.get_client().close()
    sentry_sdk.init()  # back to a disabled client for the next test


def test_sentry_stays_off_without_a_dsn() -> None:
    assert init_sentry(Settings(islamicapi_key=SecretStr(TEST_KEY))) is False
    assert sentry_sdk.is_initialized() is False


def test_sentry_options_collect_no_user_data() -> None:
    options = sentry_options(Settings(sentry_dsn=SecretStr(DSN), islamicapi_key=SecretStr(TEST_KEY)))

    collection = options["data_collection"]
    assert collection["user_info"] is False
    assert collection["http_bodies"] == []
    assert collection["url_query_params"] == {"mode": "off"}
    assert collection["cookies"] == {"mode": "off"}
    assert collection["http_headers"] == {"request": {"mode": "off"}}
    assert collection["stack_frame_variables"] is False
    assert collection["frame_context_lines"] == 0
    redacted = options["before_send"]({"message": f"oops {TEST_KEY}"}, {})
    assert TEST_KEY not in json.dumps(redacted)
    assert options["traces_sample_rate"] is None
    assert options["max_breadcrumbs"] == 0


def test_scrub_event_removes_query_ip_headers_body_user_and_breadcrumbs() -> None:
    event: dict[str, Any] = {
        "request": {
            "url": "https://api.invalid/prayer-times?lat=43.65&lon=-79.38",
            "query_string": "lat=43.65&lon=-79.38",
            "headers": {"X-Forwarded-For": "203.0.113.9", "Authorization": "x"},
            "cookies": {"a": "b"},
            "data": {"message": "free text"},
            "env": {"REMOTE_ADDR": "203.0.113.9"},
            "method": "GET",
        },
        "user": {"ip_address": "203.0.113.9"},
        "server_name": "host-1",
        "breadcrumbs": {"values": [{"message": "GET /x?lat=43.65"}]},
        "exception": {"values": [{"type": "E", "value": f"failed api_key={TEST_KEY} at lat=43.65&lon=-79.38"}]},
        "message": f"key {TEST_KEY}",
        "extra": {"url": "https://x.invalid/?lat=1.00&api_key=abc"},
    }

    scrubbed = scrub_event(event, {}, secrets=[TEST_KEY])
    assert scrubbed is not None
    text = json.dumps(scrubbed)

    for forbidden in ("43.65", "-79.38", "203.0.113.9", TEST_KEY, "free text", "api_key", "lat=", "host-1", "cookies"):
        assert forbidden not in text, forbidden
    assert scrubbed["request"]["url"] == "https://api.invalid/prayer-times"
    assert scrubbed["request"]["method"] == "GET"
    assert "user" not in scrubbed
    assert "breadcrumbs" not in scrubbed


def test_api_4_a_502_sends_one_sentry_event_without_the_query(
    sentry: Capture, upstream: respx.MockRouter, clock: FakeClock
) -> None:
    """API-4: Sentry event without the query."""
    upstream.get(PRAYER_PATH).mock(return_value=httpx.Response(500, text="boom"))
    with TestClient(create_app(live_settings(), store=MemoryStore(), clock=clock)) as api:
        response = api.get(
            "/prayer-times",
            params={"lat": "43.65", "lon": "-79.38", "from": "2026-11-29"},
            headers={"X-Forwarded-For": "203.0.113.9"},
        )
    sentry_sdk.flush()

    assert response.status_code == 502
    assert len(sentry.events) == 1
    event = sentry.events[0]
    text = json.dumps(event, default=str)
    for forbidden in ("43.65", "-79.38", "203.0.113.9", TEST_KEY, "api_key", "lat=", "lon="):
        assert forbidden not in text, forbidden
    assert event["tags"]["upstream.kind"] == "bad_status"
    assert event["tags"]["upstream.endpoint"] == PRAYER_PATH
    assert "/prayer-times" in text
