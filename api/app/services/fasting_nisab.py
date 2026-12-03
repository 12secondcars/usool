"""Fasting times and the zakah nisab: cache-first, normalised from the validated upstream models."""

import datetime as dt

from pydantic import BaseModel, ValidationError

from app.db.store import FASTING_TTL_S, NISAB_TTL_S, Store
from app.schemas.fasting import FastingQuery, FastingResponse
from app.schemas.nisab import MetalNisab, NisabQuery, NisabResponse
from app.services import cache
from app.services.prayer_times import area_key
from app.upstream.client import IslamicApiClient
from app.upstream.errors import UpstreamError, UpstreamFailure

UNSUPPORTED_CURRENCY = "That currency is not supported."


class CurrencyNotSupportedError(Exception):
    """The upstream refused the currency. The route turns this into a 422."""


async def _cached[M: BaseModel](store: Store, endpoint: str, key: str, model: type[M], *, now: dt.datetime) -> M | None:
    payload = await cache.read_api(store, endpoint, key, now=now)
    if payload is None:
        return None
    try:
        return model.model_validate(payload)
    except ValidationError:
        return None  # a row we cannot read is a miss, never a guess


async def fasting(
    query: FastingQuery, *, store: Store, upstream: IslamicApiClient, now: dt.datetime
) -> FastingResponse:
    """Suhur and iftar for the device's date, or the server's UTC date when the app sent none."""
    date = query.date or now.date()
    key = cache.params_hash({"area": area_key(query.lat, query.lon), "method": query.method, "date": date.isoformat()})
    if (hit := await _cached(store, "fasting", key, FastingResponse, now=now)) is not None:
        return hit
    received = await upstream.fasting(lat=query.lat, lon=query.lon, method=query.method, date=date)
    day = next(d for d in received.data.fasting if d.date == date)  # the client guarantees it is there
    result = FastingResponse(
        date=date, suhur_ends=day.time.sahur, iftar=day.time.iftar, length_minutes=day.time.duration
    )
    await cache.write_api(
        store, "fasting", key, result.model_dump(mode="json", by_alias=True), ttl_s=FASTING_TTL_S, now=now, coarse=True
    )
    return result


async def nisab(query: NisabQuery, *, store: Store, upstream: IslamicApiClient, now: dt.datetime) -> NisabResponse:
    key = cache.params_hash({"currency": query.currency})
    if (hit := await _cached(store, "nisab", key, NisabResponse, now=now)) is not None:
        return hit
    try:
        received = await upstream.nisab(currency=query.currency)
    except UpstreamError as error:
        if error.kind is UpstreamFailure.REJECTED:
            raise CurrencyNotSupportedError from None
        raise
    thresholds = received.data.nisab_thresholds
    result = NisabResponse(
        currency=query.currency,
        gold=MetalNisab(total=thresholds.gold.nisab_amount, per_gram=thresholds.gold.unit_price),
        silver=MetalNisab(total=thresholds.silver.nisab_amount, per_gram=thresholds.silver.unit_price),
        updated_at=received.updated_at,
    )
    await cache.write_api(
        store, "nisab", key, result.model_dump(mode="json", by_alias=True), ttl_s=NISAB_TTL_S, now=now
    )
    return result
