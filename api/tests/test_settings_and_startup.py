"""Configuration comes from the environment only, refuses unsafe setups, and never shows a secret."""

import datetime as dt
import uuid
from collections.abc import Iterator
from typing import Any

import psycopg
import pytest
import respx
from fastapi.testclient import TestClient

from app.db.postgres import PostgresStore, normalise_url
from app.deps import utc_now
from app.main import create_app
from app.settings import ConfigError, Settings
from tests.conftest import NOW, live_settings, local_db_url
from tests.helpers import serve_prayer_times

LIVE_ENV = {"ISLAMICAPI_KEY": "TEST-KEY-abc", "DATABASE_URL": "postgresql://u:p@h/d"}


def test_live_settings_need_a_key_a_database_and_https() -> None:
    settings = Settings.from_env(LIVE_ENV)

    assert settings.mock_upstream is False
    assert settings.upstream_base_url == "https://islamicapi.com"
    assert settings.islamicapi_key is not None
    assert settings.islamicapi_key.get_secret_value() == "TEST-KEY-abc"

    for env, message in (
        ({"DATABASE_URL": "x"}, "ISLAMICAPI_KEY"),
        ({"ISLAMICAPI_KEY": "k"}, "DATABASE_URL"),
        ({**LIVE_ENV, "ISLAMICAPI_BASE_URL": "http://islamicapi.com"}, "https"),
    ):
        with pytest.raises(ConfigError, match=message):
            Settings.from_env(env)


def test_mock_mode_needs_nothing_and_never_uses_the_network() -> None:
    settings = Settings.from_env({"USOOL_UPSTREAM": "mock"})

    assert settings.mock_upstream is True
    assert settings.database_url is None
    assert settings.upstream_base_url.endswith(".invalid")


def test_settings_never_print_a_secret() -> None:
    settings = Settings.from_env({**LIVE_ENV, "SENTRY_DSN": "https://pub@o0.ingest.invalid/1"})
    shown = repr(settings) + str(settings)

    for secret in ("TEST-KEY-abc", "u:p@h", "pub@o0"):
        assert secret not in shown


def test_config_errors_never_include_environment_values() -> None:
    with pytest.raises(ConfigError) as caught:
        Settings.from_env({"ISLAMICAPI_KEY": "TEST-KEY-abc", "DATABASE_URL": "x", "ISLAMICAPI_BASE_URL": "http://leak"})
    assert "TEST-KEY-abc" not in str(caught.value)
    assert "leak" not in str(caught.value)


def test_the_app_refuses_to_start_live_without_a_key(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.delenv("ISLAMICAPI_KEY", raising=False)
    monkeypatch.delenv("USOOL_UPSTREAM", raising=False)

    with pytest.raises(ConfigError), TestClient(create_app()):
        pass


def test_the_app_refuses_hand_built_live_settings_without_a_key() -> None:
    with pytest.raises(ConfigError, match="ISLAMICAPI_KEY"), TestClient(create_app(Settings())):
        pass


def test_make_api_mode_serves_every_route_from_the_in_process_mock(monkeypatch: pytest.MonkeyPatch) -> None:
    """`USOOL_UPSTREAM=mock` and nothing else, exactly as `make api` runs it."""
    monkeypatch.setenv("USOOL_UPSTREAM", "mock")
    monkeypatch.delenv("DATABASE_URL", raising=False)
    monkeypatch.delenv("SENTRY_DSN", raising=False)

    with TestClient(create_app()) as client:
        statuses = {
            "prayer": client.get("/prayer-times", params={"lat": "43.65", "lon": "-79.38"}).status_code,
            "fasting": client.get("/fasting", params={"lat": "43.65", "lon": "-79.38"}).status_code,
            "nisab": client.get("/nisab", params={"currency": "CAD"}).status_code,
            "directory": client.get("/directory").status_code,
            "config": client.get("/config").status_code,
            "report": client.post(
                "/report-content",
                json={"lessonId": "1.1", "blockId": "b1", "contentVersion": "1", "message": "x", "appVersion": "1"},
            ).status_code,
            "health": client.get("/health").status_code,
            "upstream": client.get("/health/upstream").status_code,
        }

    assert set(statuses.values()) == {200, 202}, statuses


@pytest.fixture
def admin() -> Iterator[psycopg.Connection[Any]]:
    with psycopg.connect(local_db_url(), autocommit=True) as conn:
        yield conn


def test_prayer_times_cache_in_real_postgres_as_the_server_role(
    upstream: respx.MockRouter, admin: psycopg.Connection[Any]
) -> None:
    """API-2 against Postgres: the second identical request makes zero upstream calls."""
    marker = f"{uuid.uuid4().int % 90 + 1}.01"  # a mid-ocean area nobody asks for; removed afterwards
    area = f"{marker},0.01"
    route = serve_prayer_times(upstream)
    store = PostgresStore(normalise_url(local_db_url()), role="usool_api")
    params = {"lat": marker, "lon": "0.01", "from": "2026-11-29", "days": "2", "method": "2", "school": "1"}
    try:
        with TestClient(create_app(live_settings(), store=store, clock=lambda: NOW)) as client:
            first = client.get("/prayer-times", params=params)
            calls_after_first = route.call_count
            second = client.get("/prayer-times", params=params)
    finally:
        admin.execute("delete from public.cache_prayer_times where area_key = %s", (area,))

    assert first.status_code == second.status_code == 200
    assert calls_after_first == 2
    assert route.call_count == 2
    assert second.json() == first.json()


def test_the_clock_default_is_utc_now() -> None:
    assert utc_now().tzinfo is dt.UTC
