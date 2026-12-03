"""Defects found by the G1 privacy gate (code-reviewer, 2 Dec 2026). Each test stays red until its owner fixes it."""

import respx
from fastapi.testclient import TestClient

from app.db.memory import MemoryStore
from app.main import create_app
from tests.conftest import FakeClock, live_settings
from tests.helpers import serve_prayer_times


def test_api_3_a_from_date_at_the_end_of_the_calendar_is_422_not_500(
    upstream: respx.MockRouter, clock: FakeClock
) -> None:
    """API-3: `from=9999-12-31&days=2` passes the request model, then overflows while the date list is built.

    Bad input must be a 422 with no upstream call and no cache write, never an unhandled 500.
    """
    route = serve_prayer_times(upstream)
    store = MemoryStore()
    params = {"lat": "43.65", "lon": "-79.38", "from": "9999-12-31", "days": "2"}

    with TestClient(create_app(live_settings(), store=store, clock=clock), raise_server_exceptions=False) as api:
        response = api.get("/prayer-times", params=params)

    assert response.status_code == 422
    assert route.call_count == 0
    assert store.prayer_writes == 0
