"""API-8: row level security and grants, proven against the real local Supabase stack.

Needs `supabase start` (from the repo root). There is no skip: with the stack down these tests FAIL.
Keys and connection strings are read from `supabase status` at run time and are never printed.
"""

import json
import shutil
import subprocess
from collections.abc import Iterator
from dataclasses import dataclass
from typing import Any, LiteralString

import httpx
import psycopg
import pytest
from psycopg import errors as pg_errors
from psycopg import sql

TABLES = ["cache_prayer_times", "cache_api", "partner_orgs", "content_reports", "app_config"]

# One valid row per table, so a rejected insert is rejected by RLS or privileges, not by a constraint.
VALID_ROWS: dict[str, dict[str, Any]] = {
    "cache_prayer_times": {"area_key": "43.65,-79.38", "date": "2026-11-29", "method": 2, "school": 1, "payload": {}},
    "cache_api": {"endpoint": "nisab", "params_hash": "abc123", "payload": {}, "ttl_s": 3600},
    "partner_orgs": {
        "slug": "rls-test-anon-insert",
        "name": "x",
        "type": "masjid",
        "city": "Toronto",
        "lat": 43.65,
        "lon": -79.38,
        "verified_at": "2026-11-29",
    },
    "content_reports": {
        "lesson_id": "1.1",
        "block_id": "b1",
        "content_version": "1",
        "message": "rls anon insert",
        "app_version": "1.0.0",
    },
    "app_config": {"key": "rls-test-anon-insert", "value": {}},
}

SEED_SQL: list[LiteralString] = [
    "insert into public.cache_prayer_times values ('seed,seed', '2026-01-01', 2, 1, '{}', now())",
    "insert into public.cache_api values ('seed', 'seed', '{}', now(), 60)",
    "insert into public.partner_orgs (slug, name, type, city, lat, lon, verified_at)"
    " values ('rls-seed', 'seed', 'masjid', 'Toronto', 43.65, -79.38, '2026-01-01')",
    "insert into public.content_reports (lesson_id, block_id, content_version, message, app_version)"
    " values ('1.1', 'b1', '1', 'seed', '1.0.0')",
    "insert into public.app_config values ('rls-seed', '{}')",
]


@dataclass(frozen=True)
class Stack:
    db_url: str
    rest_url: str
    anon_key: str = ""

    def __repr__(self) -> str:  # never leak the key through a failure report
        return "Stack(...)"


@pytest.fixture(scope="module")
def stack() -> Stack:
    cli = shutil.which("supabase")
    if cli is None:
        pytest.fail("supabase CLI not found. Install it (brew bundle) and run `supabase start`.")
    result = subprocess.run([cli, "status", "-o", "json"], capture_output=True, text=True, check=False)
    not_running = "The local Supabase stack is not running. Run `supabase start` from the repo root."
    try:
        status = json.loads(result.stdout)
    except json.JSONDecodeError:
        pytest.fail(not_running)
    if result.returncode != 0 or "DB_URL" not in status:
        pytest.fail(not_running)
    return Stack(db_url=status["DB_URL"], rest_url=status["REST_URL"], anon_key=status["ANON_KEY"])


@pytest.fixture(scope="module")
def admin(stack: Stack) -> Iterator[psycopg.Connection[Any]]:
    """Superuser connection with one seeded row in every table."""
    with psycopg.connect(stack.db_url, autocommit=True) as conn:
        for table in TABLES:
            conn.execute(truncate(table))
        for statement in SEED_SQL:
            conn.execute(statement)
        yield conn
        for table in TABLES:
            conn.execute(truncate(table))


def truncate(table: str) -> sql.Composed:
    return sql.SQL("truncate {}").format(sql.Identifier("public", table))


def anon_headers(stack: Stack) -> dict[str, str]:
    return {"apikey": stack.anon_key, "Authorization": f"Bearer {stack.anon_key}"}


def count(conn: psycopg.Connection[Any], table: str) -> int:
    row = conn.execute(sql.SQL("select count(*) from {}").format(sql.Identifier("public", table))).fetchone()
    assert row is not None
    return int(row[0])


@pytest.mark.parametrize("table", TABLES)
def test_anon_select_returns_nothing(stack: Stack, admin: psycopg.Connection[Any], table: str) -> None:
    assert count(admin, table) == 1, "the seed row must exist, or 'zero rows' proves nothing"

    response = httpx.get(f"{stack.rest_url}/{table}", headers=anon_headers(stack), params={"select": "*"})

    assert response.status_code in {200, 401, 403}, response.status_code
    if response.status_code == 200:
        assert response.json() == []


@pytest.mark.parametrize("table", TABLES)
def test_anon_insert_is_rejected(stack: Stack, admin: psycopg.Connection[Any], table: str) -> None:
    before = count(admin, table)

    response = httpx.post(
        f"{stack.rest_url}/{table}",
        headers={**anon_headers(stack), "Prefer": "return=minimal"},
        json=VALID_ROWS[table],
    )

    assert response.status_code in {401, 403}, response.status_code
    assert count(admin, table) == before


@pytest.mark.parametrize("table", TABLES)
def test_anon_cannot_update_or_delete(stack: Stack, admin: psycopg.Connection[Any], table: str) -> None:
    column = next(iter(VALID_ROWS[table]))
    match_every_row = {column: "not.is.null"}  # PostgREST refuses unfiltered writes, so match all rows

    patch = httpx.patch(
        f"{stack.rest_url}/{table}", headers=anon_headers(stack), params=match_every_row, json={column: None}
    )
    delete = httpx.delete(f"{stack.rest_url}/{table}", headers=anon_headers(stack), params=match_every_row)

    assert patch.status_code in {401, 403}, patch.status_code
    assert delete.status_code in {401, 403}, delete.status_code
    assert count(admin, table) == 1


def test_rls_is_enabled_on_every_public_table(admin: psycopg.Connection[Any]) -> None:
    rows = admin.execute(
        "select c.relname, c.relrowsecurity from pg_class c join pg_namespace n on n.oid = c.relnamespace"
        " where n.nspname = 'public' and c.relkind in ('r', 'p') order by c.relname"
    ).fetchall()

    assert {name for name, _ in rows} == set(TABLES)
    assert [name for name, enabled in rows if not enabled] == []


def test_no_policy_applies_to_anon_authenticated_or_public(admin: psycopg.Connection[Any]) -> None:
    rows = admin.execute("select tablename, policyname, roles from pg_policies where schemaname = 'public'").fetchall()

    assert rows, "the server role's policies should exist"
    for _table, _policy, roles in rows:
        assert set(roles) == {"usool_api"}


@pytest.mark.parametrize("role", ["anon", "authenticated"])
@pytest.mark.parametrize("table", TABLES)
def test_data_api_roles_hold_no_table_privileges(admin: psycopg.Connection[Any], role: str, table: str) -> None:
    row = admin.execute(
        "select has_table_privilege(%s, %s, 'select, insert, update, delete, truncate, references, trigger')",
        (role, f"public.{table}"),
    ).fetchone()
    assert row == (False,)


def test_content_reports_stores_no_identity(admin: psycopg.Connection[Any]) -> None:
    columns = {
        name
        for (name,) in admin.execute(
            "select column_name from information_schema.columns"
            " where table_schema = 'public' and table_name = 'content_reports'"
        ).fetchall()
    }

    assert columns == {"id", "lesson_id", "block_id", "content_version", "message", "app_version", "created_at"}


def test_content_reports_message_is_capped_at_1000(admin: psycopg.Connection[Any]) -> None:
    insert = (
        "insert into public.content_reports (lesson_id, block_id, content_version, message, app_version)"
        " values ('1.1', 'b1', '1', %s, '1.0.0')"
    )
    admin.execute(insert, ("x" * 1000,))
    with pytest.raises(pg_errors.CheckViolation):
        admin.execute(insert, ("x" * 1001,))
    with pytest.raises(pg_errors.CheckViolation):
        admin.execute(insert, ("",))
    admin.execute("delete from public.content_reports where message = %s", ("x" * 1000,))


def test_server_role_can_do_what_the_routes_need(admin: psycopg.Connection[Any]) -> None:
    with admin.transaction(force_rollback=True):
        admin.execute("set local role usool_api")
        # /prayer-times and /nisab, /fasting: read, fill and refresh the caches
        assert count(admin, "cache_prayer_times") == 1
        admin.execute("insert into public.cache_prayer_times values ('a,b', '2026-01-02', 2, 2, '{}', now())")
        admin.execute("update public.cache_prayer_times set payload = '{\"v\": 2}' where area_key = 'a,b'")
        assert count(admin, "cache_api") == 1
        admin.execute("insert into public.cache_api values ('fasting', 'h', '{}', now(), 60)")
        admin.execute("update public.cache_api set ttl_s = 120 where endpoint = 'fasting'")
        # /directory and /config: read
        assert count(admin, "partner_orgs") == 1
        assert count(admin, "app_config") == 1
        # /report-content: insert
        admin.execute(
            "insert into public.content_reports (lesson_id, block_id, content_version, message, app_version)"
            " values ('1.1', 'b1', '1', 'hello', '1.0.0')"
        )


@pytest.mark.parametrize(
    "statement",
    [
        "select * from public.content_reports",
        "delete from public.cache_prayer_times",
        "delete from public.cache_api",
        "insert into public.partner_orgs (slug, name, type, city, lat, lon, verified_at)"
        " values ('x', 'x', 'masjid', 'x', 0, 0, '2026-01-01')",
        "update public.app_config set value = '{}'",
        "insert into public.app_config values ('k', '{}')",
        "update public.content_reports set message = 'edited'",
        "delete from public.content_reports",
    ],
)
def test_server_role_has_no_more_than_the_routes_need(admin: psycopg.Connection[Any], statement: LiteralString) -> None:
    with admin.transaction(force_rollback=True):
        admin.execute("set local role usool_api")
        with pytest.raises(pg_errors.InsufficientPrivilege):
            admin.execute(statement)


@pytest.mark.parametrize("role", ["anon", "authenticated"])
@pytest.mark.parametrize("table", TABLES)
def test_data_api_roles_hold_no_column_privileges(admin: psycopg.Connection[Any], role: str, table: str) -> None:
    row = admin.execute(
        "select has_any_column_privilege(%s, %s, 'select, insert, update, references')",
        (role, f"public.{table}"),
    ).fetchone()
    assert row == (False,)


def test_server_role_grants_are_exactly_what_the_routes_need(admin: psycopg.Connection[Any]) -> None:
    rows = admin.execute(
        "select table_name, privilege_type from information_schema.role_table_grants"
        " where grantee = 'usool_api' and table_schema = 'public'"
    ).fetchall()
    expected = {
        ("cache_prayer_times", "SELECT"), ("cache_prayer_times", "INSERT"), ("cache_prayer_times", "UPDATE"),
        ("cache_api", "SELECT"), ("cache_api", "INSERT"), ("cache_api", "UPDATE"),
        ("partner_orgs", "SELECT"), ("app_config", "SELECT"), ("content_reports", "INSERT"),
    }  # fmt: skip
    assert set(rows) == expected
    columns = admin.execute(
        "select count(*) from information_schema.column_privileges"
        " where grantee in ('usool_api', 'anon', 'authenticated') and table_schema = 'public'"
        " and (grantee <> 'usool_api' or (table_name, privilege_type) not in"
        " (select table_name, privilege_type from information_schema.role_table_grants where grantee = 'usool_api'))"
    ).fetchone()
    assert columns == (0,)


def test_public_schema_has_no_views_or_anon_callable_functions(admin: psycopg.Connection[Any]) -> None:
    views = admin.execute(
        "select c.relname from pg_class c join pg_namespace n on n.oid = c.relnamespace"
        " where n.nspname = 'public' and c.relkind in ('v', 'm')"
    ).fetchall()
    assert views == []
    callable_by_anon = admin.execute(
        "select p.proname from pg_proc p join pg_namespace n on n.oid = p.pronamespace"
        " where n.nspname = 'public' and (has_function_privilege('anon', p.oid, 'execute')"
        " or has_function_privilege('authenticated', p.oid, 'execute'))"
    ).fetchall()
    assert callable_by_anon == []


def test_functions_created_later_are_not_executable_by_the_data_api_roles(admin: psycopg.Connection[Any]) -> None:
    with admin.transaction(force_rollback=True):
        admin.execute("create function public.probe_later() returns int language sql as 'select 1'")
        row = admin.execute(
            "select has_function_privilege('anon', 'public.probe_later()', 'execute'),"
            " has_function_privilege('authenticated', 'public.probe_later()', 'execute')"
        ).fetchone()
    assert row == (False, False)


def test_authenticator_cannot_become_the_server_role(admin: psycopg.Connection[Any]) -> None:
    row = admin.execute("select pg_has_role('authenticator', 'usool_api', 'member')").fetchone()
    assert row == (False,)
