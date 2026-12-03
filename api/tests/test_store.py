"""The cache, directory, config and report storage, against memory and the real local Postgres (`supabase start`).

The Postgres runs use the `usool_api` role itself (set on every connection), so a query the role is not allowed to
run fails here the same way it would in production. With the stack down these tests FAIL; there is no skip.
"""

import datetime as dt
import uuid
from collections.abc import AsyncIterator, Iterator
from typing import Any

import psycopg
import pytest

from app.db.memory import MemoryStore
from app.db.postgres import PostgresStore, normalise_url
from app.db.store import StoreUnavailableError
from tests.conftest import local_db_url

pytestmark = pytest.mark.anyio

NOW = dt.datetime(2026, 11, 29, 12, 0, tzinfo=dt.UTC)
DAY = dt.date(2026, 11, 29)


@pytest.fixture(scope="module")
def db_url() -> str:
    return local_db_url()


@pytest.fixture
def admin(db_url: str) -> Iterator[psycopg.Connection[Any]]:
    with psycopg.connect(db_url, autocommit=True) as conn:
        yield conn


@pytest.fixture(params=["memory", "postgres"])
async def store(request: pytest.FixtureRequest, db_url: str) -> AsyncIterator[Any]:
    if request.param == "memory":
        yield MemoryStore()
        return
    postgres = PostgresStore(normalise_url(db_url), role="usool_api")
    yield postgres
    await postgres.aclose()


@pytest.fixture
def area() -> str:
    """Unique per test so parallel runs and leftovers never collide (and never touch real-looking areas)."""
    return f"test-{uuid.uuid4().hex[:12]}"


def day_payload(date: dt.date, marker: str = "a") -> dict[str, Any]:
    return {"date": date.isoformat(), "marker": marker}


async def test_prayer_cache_round_trip(store: Any, area: str) -> None:
    await store.put_prayer_days(area, 2, 1, {DAY: day_payload(DAY)}, now=NOW)

    found = await store.get_prayer_days(
        area, [DAY, DAY + dt.timedelta(days=1)], 2, 1, fresh_after=NOW - dt.timedelta(1)
    )

    assert found == {DAY: day_payload(DAY)}


async def test_prayer_cache_is_keyed_by_method_and_school(store: Any, area: str) -> None:
    await store.put_prayer_days(area, 2, 1, {DAY: day_payload(DAY)}, now=NOW)

    other_method = await store.get_prayer_days(area, [DAY], 3, 1, fresh_after=NOW - dt.timedelta(1))
    other_school = await store.get_prayer_days(area, [DAY], 2, 2, fresh_after=NOW - dt.timedelta(1))

    assert other_method == {}
    assert other_school == {}


async def test_prayer_cache_ignores_rows_fetched_before_the_cutoff(store: Any, area: str) -> None:
    await store.put_prayer_days(area, 2, 1, {DAY: day_payload(DAY)}, now=NOW - dt.timedelta(days=401))

    assert await store.get_prayer_days(area, [DAY], 2, 1, fresh_after=NOW - dt.timedelta(days=400)) == {}


async def test_prayer_cache_refreshes_an_existing_row(store: Any, area: str) -> None:
    await store.put_prayer_days(area, 2, 1, {DAY: day_payload(DAY, "old")}, now=NOW - dt.timedelta(days=401))
    await store.put_prayer_days(area, 2, 1, {DAY: day_payload(DAY, "new")}, now=NOW)

    found = await store.get_prayer_days(area, [DAY], 2, 1, fresh_after=NOW - dt.timedelta(days=400))

    assert found == {DAY: day_payload(DAY, "new")}


async def test_prayer_cache_with_no_dates_is_empty(store: Any, area: str) -> None:
    assert await store.get_prayer_days(area, [], 2, 1, fresh_after=NOW) == {}
    await store.put_prayer_days(area, 2, 1, {}, now=NOW)


async def test_api_cache_honours_its_ttl(store: Any, area: str) -> None:
    await store.put_api_cache("nisab", area, {"v": 1}, ttl_s=3600, now=NOW)

    assert await store.get_api_cache("nisab", area, now=NOW + dt.timedelta(seconds=3599)) == {"v": 1}
    assert await store.get_api_cache("nisab", area, now=NOW + dt.timedelta(seconds=3601)) is None
    assert await store.get_api_cache("nisab", area + "x", now=NOW) is None


async def test_api_cache_refreshes_an_expired_row(store: Any, area: str) -> None:
    await store.put_api_cache("nisab", area, {"v": 1}, ttl_s=60, now=NOW)
    await store.put_api_cache("nisab", area, {"v": 2}, ttl_s=60, now=NOW + dt.timedelta(hours=1))

    assert await store.get_api_cache("nisab", area, now=NOW + dt.timedelta(hours=1)) == {"v": 2}


async def test_postgres_directory_config_and_report(db_url: str, admin: psycopg.Connection[Any]) -> None:
    slug = f"test-{uuid.uuid4().hex[:10]}"
    config_key = f"test-{uuid.uuid4().hex[:10]}"
    admin.execute(
        "insert into public.partner_orgs (slug, name, type, city, lat, lon, verified_at, active, schools)"
        " values (%s, 'TEST-ORG', 'masjid', 'Toronto', 43.65, -79.38, '2026-11-01', true, array['hanafi'])",
        (slug,),
    )
    admin.execute(
        "insert into public.partner_orgs (slug, name, type, city, lat, lon, verified_at, active)"
        " values (%s, 'TEST-INACTIVE', 'masjid', 'Toronto', 43.65, -79.38, '2026-11-01', false)",
        (slug + "-off",),
    )
    admin.execute("insert into public.app_config values (%s, '{\"v\": 1}')", (config_key,))
    store = PostgresStore(normalise_url(db_url), role="usool_api")
    try:
        partners = {row["slug"]: row for row in await store.list_active_partners()}
        config = await store.get_config()
        report = {"lesson_id": "TEST-1", "block_id": "TEST-b", "content_version": "TEST-v", "message": "TEST-MESSAGE",
                  "app_version": "TEST-app"}  # fmt: skip
        await store.add_report(report, created_at=dt.datetime(2026, 11, 29, tzinfo=dt.UTC))
    finally:
        await store.aclose()
        admin.execute("delete from public.partner_orgs where slug in (%s, %s)", (slug, slug + "-off"))
        admin.execute("delete from public.app_config where key = %s", (config_key,))

    assert partners[slug]["name"] == "TEST-ORG"
    assert partners[slug]["schools"] == ["hanafi"]
    assert partners[slug]["verified_at"] == dt.date(2026, 11, 1)
    assert slug + "-off" not in partners
    assert config[config_key] == {"v": 1}
    stored = admin.execute(
        "select lesson_id, message, app_version from public.content_reports where message = 'TEST-MESSAGE'"
    ).fetchall()
    admin.execute("delete from public.content_reports where message = 'TEST-MESSAGE'")
    assert stored == [("TEST-1", "TEST-MESSAGE", "TEST-app")]
    columns = {r[0] for r in admin.execute(
        "select column_name from information_schema.columns where table_name = 'content_reports'"
    ).fetchall()}  # fmt: skip
    assert not columns & {"ip", "ip_address", "user_id", "device_id"}


async def test_a_database_that_cannot_be_reached_is_store_unavailable() -> None:
    store = PostgresStore(normalise_url("postgresql://nobody:nothing@127.0.0.1:1/none"), role=None)
    try:
        with pytest.raises(StoreUnavailableError) as caught:
            await store.get_config()
    finally:
        await store.aclose()
    assert "nothing" not in str(caught.value)
    assert "nobody" not in str(caught.value)
    assert caught.value.__context__ is None


async def test_normalise_url_picks_the_psycopg_async_driver() -> None:
    assert normalise_url("postgresql://u:p@h:5432/d") == "postgresql+psycopg://u:p@h:5432/d"
    assert normalise_url("postgres://u:p@h/d") == "postgresql+psycopg://u:p@h/d"
    assert normalise_url("postgresql+psycopg://u:p@h/d") == "postgresql+psycopg://u:p@h/d"
