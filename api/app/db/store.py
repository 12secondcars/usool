"""What the routes need from storage. Two implementations: Postgres (production) and memory (mock mode, tests)."""

import datetime as dt
from collections.abc import Mapping, Sequence
from typing import Any, Protocol

JsonObject = dict[str, Any]

PRAYER_TTL = dt.timedelta(days=400)  # times for a date never change (PRD 7.1)
FASTING_TTL_S = 400 * 24 * 3600
NISAB_TTL_S = 12 * 3600


class StoreUnavailableError(Exception):
    """The database could not answer. The message is fixed: driver errors carry SQL parameters (coordinates)."""

    def __init__(self) -> None:
        super().__init__("storage unavailable")


class Store(Protocol):
    async def get_prayer_days(
        self, area_key: str, dates: Sequence[dt.date], method: int, school: int, *, fresh_after: dt.datetime
    ) -> dict[dt.date, JsonObject]: ...

    async def put_prayer_days(
        self, area_key: str, method: int, school: int, days: Mapping[dt.date, JsonObject], *, now: dt.datetime
    ) -> None: ...

    async def get_api_cache(self, endpoint: str, params_hash: str, *, now: dt.datetime) -> JsonObject | None: ...

    async def put_api_cache(
        self, endpoint: str, params_hash: str, payload: JsonObject, *, ttl_s: int, now: dt.datetime
    ) -> None: ...

    async def list_active_partners(self) -> list[JsonObject]: ...

    async def get_config(self) -> dict[str, Any]: ...

    async def add_report(self, report: Mapping[str, str], *, created_at: dt.datetime) -> None: ...

    async def aclose(self) -> None: ...
