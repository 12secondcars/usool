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


def day_floor(moment: dt.datetime) -> dt.datetime:
    """UTC midnight of the day. Rows keyed by an area, and reports, are stamped with the day only, so host request
    logs cannot be matched to a row by the second."""
    return moment.astimezone(dt.UTC).replace(hour=0, minute=0, second=0, microsecond=0)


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
        await store.put_prayer_days(area_key, method, school, days, now=day_floor(now))
    except StoreUnavailableError:
        log.warning("prayer cache write failed; answer still returned")


async def read_api(store: Store, endpoint: str, key: str, *, now: dt.datetime) -> JsonObject | None:
    try:
        return await store.get_api_cache(endpoint, key, now=now)
    except StoreUnavailableError:
        log.warning("api cache read failed; treating as a miss")
    return None


async def write_api(
    store: Store, endpoint: str, key: str, payload: JsonObject, *, ttl_s: int, now: dt.datetime, coarse: bool = False
) -> None:
    """`coarse` stamps the row with the day only. Use it for rows keyed by an area; the nisab row (a currency) needs
    its exact time for the 12 hour expiry."""
    try:
        await store.put_api_cache(endpoint, key, payload, ttl_s=ttl_s, now=day_floor(now) if coarse else now)
    except StoreUnavailableError:
        log.warning("api cache write failed; answer still returned")
