import datetime as dt
import json
import shutil
import subprocess
from collections.abc import Iterator

import pytest
import respx
from fastapi.testclient import TestClient
from pydantic import SecretStr

from app.db.memory import MemoryStore
from app.main import create_app
from app.settings import Settings

TEST_KEY = "TEST-KEY-do-not-leak-0123456789"
UPSTREAM_BASE = "https://islamicapi.com"
NOW = dt.datetime(2026, 11, 29, 12, 0, tzinfo=dt.UTC)


@pytest.fixture
def anyio_backend() -> str:
    """Async tests run on asyncio only (anyio's own pytest plugin, no extra dependency)."""
    return "asyncio"


def local_db_url() -> str:
    """The local Supabase Postgres from `supabase status`. Fails, never skips, when the stack is down."""
    cli = shutil.which("supabase")
    if cli is None:
        pytest.fail("supabase CLI not found. Install it (brew bundle) and run `supabase start`.")
    result = subprocess.run([cli, "status", "-o", "json"], capture_output=True, text=True, check=False)
    try:
        status = json.loads(result.stdout)
    except json.JSONDecodeError:
        pytest.fail("The local Supabase stack is not running. Run `supabase start` from the repo root.")
    if result.returncode != 0 or "DB_URL" not in status:
        pytest.fail("The local Supabase stack is not running. Run `supabase start` from the repo root.")
    return str(status["DB_URL"])


def mock_settings() -> Settings:
    """What `make api` uses: the in-process fake upstream and an in-memory store."""
    return Settings(mock_upstream=True, islamicapi_key=SecretStr("MOCK-KEY-NOT-A-SECRET"))


def live_settings() -> Settings:
    """Live-mode settings pointing at the real host, with a fake key. Tests intercept it with respx."""
    return Settings(islamicapi_key=SecretStr(TEST_KEY), upstream_base_url=UPSTREAM_BASE, timeout_s=2.0)


class FakeClock:
    """A settable UTC clock for tests of caching and expiry."""

    def __init__(self, now: dt.datetime = NOW) -> None:
        self.now = now

    def __call__(self) -> dt.datetime:
        return self.now

    def advance(self, **delta: float) -> None:
        self.now += dt.timedelta(**delta)


@pytest.fixture
def clock() -> FakeClock:
    return FakeClock()


@pytest.fixture
def client() -> Iterator[TestClient]:
    """The whole app against the in-process mock upstream and a memory store."""
    with TestClient(create_app(mock_settings(), store=MemoryStore(), clock=lambda: NOW)) as test_client:
        yield test_client


@pytest.fixture
def store() -> MemoryStore:
    return MemoryStore()


@pytest.fixture
def upstream() -> Iterator[respx.MockRouter]:
    """Intercepts every call to islamicapi.com. Tests register routes with synthetic payloads."""
    with respx.mock(base_url=UPSTREAM_BASE, assert_all_called=False) as router:
        yield router


@pytest.fixture
def api(store: MemoryStore, upstream: respx.MockRouter, clock: FakeClock) -> Iterator[TestClient]:
    """The whole app in live mode, its upstream intercepted by respx, a memory store and a fixed clock."""
    with TestClient(create_app(live_settings(), store=store, clock=clock)) as test_client:
        yield test_client
