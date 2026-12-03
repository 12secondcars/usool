"""Postgres store (SQLAlchemy 2 async, psycopg 3). Connects as `usool_api`, which holds only the grants the routes need.

A driver error message can contain the failing statement and its parameters (an area key is a coordinate), so no
driver error is ever logged, chained or returned: every failure becomes `StoreUnavailableError`, raised outside the
`except` block.
"""

import datetime as dt
import logging
import re
from collections.abc import Mapping, Sequence
from typing import Any

from sqlalchemy import select
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.ext.asyncio import AsyncEngine, create_async_engine

from app.db import tables
from app.db.store import JsonObject, StoreUnavailableError

log = logging.getLogger("usool.store")
_ROLE = re.compile(r"^[a-z_][a-z0-9_]*$")


def normalise_url(url: str) -> str:
    """Hosts hand out `postgres://` or `postgresql://`; SQLAlchemy needs the async psycopg driver named."""
    for prefix in ("postgresql+psycopg://", "postgresql://", "postgres://"):
        if url.startswith(prefix):
            return "postgresql+psycopg://" + url[len(prefix) :]
    msg = "DATABASE_URL must be a postgres URL."
    raise ValueError(msg)


class PostgresStore:
    def __init__(self, url: str, *, role: str | None = None) -> None:
        connect_args: dict[str, Any] = {}
        if role is not None:
            if not _ROLE.match(role):
                msg = "invalid role name"
                raise ValueError(msg)
            connect_args["options"] = f"-c role={role}"  # tests: prove the grants by running as the server role
        self._engine: AsyncEngine = create_async_engine(
            url, pool_pre_ping=True, pool_size=5, max_overflow=5, connect_args=connect_args
        )

    async def aclose(self) -> None:
        await self._engine.dispose()

    async def get_prayer_days(
        self, area_key: str, dates: Sequence[dt.date], method: int, school: int, *, fresh_after: dt.datetime
    ) -> dict[dt.date, JsonObject]:
        if not dates:
            return {}
        t = tables.cache_prayer_times
        query = select(t.c.date, t.c.payload).where(
            t.c.area_key == area_key,
            t.c.method == method,
            t.c.school == school,
            t.c.date.in_(list(dates)),
            t.c.fetched_at > fresh_after,
        )
        rows = await self._run(query)
        return {row.date: row.payload for row in rows}

    async def put_prayer_days(
        self, area_key: str, method: int, school: int, days: Mapping[dt.date, JsonObject], *, now: dt.datetime
    ) -> None:
        if not days:
            return
        t = tables.cache_prayer_times
        values = [
            {"area_key": area_key, "date": d, "method": method, "school": school, "payload": p, "fetched_at": now}
            for d, p in days.items()
        ]
        statement = insert(t).values(values)
        statement = statement.on_conflict_do_update(
            index_elements=[t.c.area_key, t.c.date, t.c.method, t.c.school],
            set_={"payload": statement.excluded.payload, "fetched_at": statement.excluded.fetched_at},
        )
        await self._run(statement)

    async def get_api_cache(self, endpoint: str, params_hash: str, *, now: dt.datetime) -> JsonObject | None:
        t = tables.cache_api
        rows = await self._run(
            select(t.c.payload, t.c.fetched_at, t.c.ttl_s).where(
                t.c.endpoint == endpoint, t.c.params_hash == params_hash
            )
        )
        for row in rows:
            if row.fetched_at + dt.timedelta(seconds=row.ttl_s) > now:
                payload: JsonObject = row.payload
                return payload
        return None

    async def put_api_cache(
        self, endpoint: str, params_hash: str, payload: JsonObject, *, ttl_s: int, now: dt.datetime
    ) -> None:
        t = tables.cache_api
        statement = insert(t).values(
            endpoint=endpoint, params_hash=params_hash, payload=payload, fetched_at=now, ttl_s=ttl_s
        )
        statement = statement.on_conflict_do_update(
            index_elements=[t.c.endpoint, t.c.params_hash],
            set_={
                "payload": statement.excluded.payload,
                "fetched_at": statement.excluded.fetched_at,
                "ttl_s": statement.excluded.ttl_s,
            },
        )
        await self._run(statement)

    async def list_active_partners(self) -> list[JsonObject]:
        t = tables.partner_orgs
        rows = await self._run(select(t).where(t.c.active.is_(True)).order_by(t.c.name))
        return [dict(row._mapping) for row in rows]

    async def get_config(self) -> dict[str, Any]:
        t = tables.app_config
        rows = await self._run(select(t.c.key, t.c.value))
        return {row.key: row.value for row in rows}

    async def add_report(self, report: Mapping[str, str], *, created_at: dt.datetime) -> None:
        await self._run(insert(tables.content_reports).values(**report, created_at=created_at))

    async def _run(self, statement: Any) -> list[Any]:
        failed = False
        rows: list[Any] = []
        try:
            async with self._engine.begin() as conn:
                result = await conn.execute(statement)
                rows = list(result.all()) if result.returns_rows else []
        except (SQLAlchemyError, OSError):
            failed = True
        if failed:
            log.warning("storage error")  # deliberately no detail: driver messages carry parameters
            raise StoreUnavailableError
        return rows
