"""A cache that can fail without failing the request: a read error is a miss, a write error is ignored."""

import datetime as dt
import hashlib
import logging
from collections.abc import Mapping, Sequence
from typing import Any

from app.db.store import JsonObject, Store, StoreUnavailableError

log = logging.getLogger("usool.cache")


def params_hash(params: Mapping[str, Any]) -> str:
    """Stable hash of already-rounded parameters. Stored as the cache key, so it is never reversible to a person."""
    canonical = "&".join(f"{k}={params[k]}" for k in sorted(params))
    return hashlib.sha256(canonical.encode()).hexdigest()


async def read_prayer_days(
    store: Store, area_key: str, dates: Sequence[dt.date], method: int, school: int, *, fresh_after: dt.datetime
) -> dict[dt.date, JsonObject]:
    try:
        return await store.get_prayer_days(area_key, dates, method, school, fresh_after=fresh_after)
    except StoreUnavailableError:
        log.warning("prayer cache read failed; treating as a miss")
    return {}


async def write_prayer_days(
    store: Store, area_key: str, method: int, school: int, days: Mapping[dt.date, JsonObject], *, now: dt.datetime
) -> None:
    try:
        await store.put_prayer_days(area_key, method, school, days, now=now)
    except StoreUnavailableError:
        log.warning("prayer cache write failed; answer still returned")


async def read_api(store: Store, endpoint: str, key: str, *, now: dt.datetime) -> JsonObject | None:
    try:
        return await store.get_api_cache(endpoint, key, now=now)
    except StoreUnavailableError:
        log.warning("api cache read failed; treating as a miss")
    return None


async def write_api(
    store: Store, endpoint: str, key: str, payload: JsonObject, *, ttl_s: int, now: dt.datetime
) -> None:
    try:
        await store.put_api_cache(endpoint, key, payload, ttl_s=ttl_s, now=now)
    except StoreUnavailableError:
        log.warning("api cache write failed; answer still returned")
