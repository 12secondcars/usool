"""In-memory store. Used by `USOOL_UPSTREAM=mock` without a DATABASE_URL (local `make api`) and by tests.

Its defaults are obviously development values. Nothing here is persisted.
"""

import datetime as dt
from collections.abc import Mapping, Sequence
from typing import Any

from app.db.store import JsonObject

DEV_CONFIG: dict[str, Any] = {
    "min_supported_version": "0.0.0",
    "content_version": "dev-mock",
    "kill_switches": {},
}


class MemoryStore:
    def __init__(self, *, config: Mapping[str, Any] | None = None, partners: Sequence[JsonObject] = ()) -> None:
        self.prayer: dict[tuple[str, dt.date, int, int], tuple[JsonObject, dt.datetime]] = {}
        self.api: dict[tuple[str, str], tuple[JsonObject, dt.datetime, int]] = {}
        self.partners: list[JsonObject] = list(partners)
        self.config: dict[str, Any] = dict(DEV_CONFIG if config is None else config)
        self.reports: list[dict[str, str]] = []
        self.report_times: list[dt.datetime] = []
        self.prayer_writes = 0
        self.api_writes = 0

    async def get_prayer_days(
        self, area_key: str, dates: Sequence[dt.date], method: int, school: int, *, fresh_after: dt.datetime
    ) -> dict[dt.date, JsonObject]:
        found: dict[dt.date, JsonObject] = {}
        for date in dates:
            row = self.prayer.get((area_key, date, method, school))
            if row is not None and row[1] > fresh_after:
                found[date] = row[0]
        return found

    async def put_prayer_days(
        self, area_key: str, method: int, school: int, days: Mapping[dt.date, JsonObject], *, now: dt.datetime
    ) -> None:
        for date, payload in days.items():
            self.prayer[(area_key, date, method, school)] = (payload, now)
            self.prayer_writes += 1

    async def get_api_cache(self, endpoint: str, params_hash: str, *, now: dt.datetime) -> JsonObject | None:
        row = self.api.get((endpoint, params_hash))
        if row is None or row[1] + dt.timedelta(seconds=row[2]) <= now:
            return None
        return row[0]

    async def put_api_cache(
        self, endpoint: str, params_hash: str, payload: JsonObject, *, ttl_s: int, now: dt.datetime
    ) -> None:
        self.api[(endpoint, params_hash)] = (payload, now, ttl_s)
        self.api_writes += 1

    async def list_active_partners(self) -> list[JsonObject]:
        return [p for p in self.partners if p.get("active", True)]

    async def get_config(self) -> dict[str, Any]:
        return dict(self.config)

    async def add_report(self, report: Mapping[str, str], *, created_at: dt.datetime) -> None:
        self.reports.append(dict(report))
        self.report_times.append(created_at)

    async def aclose(self) -> None:
        return None
