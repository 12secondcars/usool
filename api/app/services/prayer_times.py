"""Cache-first, per-date fan-out to islamicapi.com, normalised to our contract. Nothing is cached unless every
missing date arrived intact, so a half-failed request never leaves a partial answer behind."""

import asyncio
import datetime as dt

from pydantic import ValidationError

from app.db.store import PRAYER_TTL, JsonObject, Store
from app.schemas.prayer_times import (
    AvoidTimes,
    HijriDate,
    PrayerDay,
    PrayerTimesQuery,
    PrayerTimesResponse,
    TimeSpan,
)
from app.services import cache
from app.upstream.client import IslamicApiClient, coordinate
from app.upstream.models import PrayerTimeResponse, UpstreamSpan

MAX_PARALLEL_UPSTREAM_CALLS = 5


def area_key(lat: float, lon: float) -> str:
    """The only form of a location the server ever stores or uses as a key: 2 decimal places."""
    return f"{coordinate(lat)},{coordinate(lon)}"


def _span(span: UpstreamSpan) -> TimeSpan:
    return TimeSpan(start=span.start, end=span.end)


def normalise(upstream: PrayerTimeResponse) -> PrayerDay:
    data = upstream.data
    return PrayerDay(
        date=data.date.gregorian.date,
        fajr=data.times.fajr,
        sunrise=data.times.sunrise,
        zuhr=data.times.dhuhr,
        asr=data.times.asr,
        maghrib=data.times.maghrib,
        isha=data.times.isha,
        hijri=HijriDate(
            day=data.date.hijri.day,
            month=data.date.hijri.month.number,
            month_name=data.date.hijri.month.en,
            year=data.date.hijri.year,
        ),
        avoid=AvoidTimes(
            sunrise=_span(data.prohibited_times.sunrise),
            before_noon=_span(data.prohibited_times.noon),
            sunset=_span(data.prohibited_times.sunset),
        ),
    )


def _from_cache(rows: dict[dt.date, JsonObject]) -> dict[dt.date, PrayerDay]:
    days: dict[dt.date, PrayerDay] = {}
    for date, payload in rows.items():
        try:
            days[date] = PrayerDay.model_validate(payload)
        except ValidationError:
            continue  # a row we cannot read is a miss, never a guess
    return days


async def prayer_times(
    query: PrayerTimesQuery, *, store: Store, upstream: IslamicApiClient, now: dt.datetime
) -> PrayerTimesResponse:
    start = query.from_ or now.date()
    dates = [start + dt.timedelta(days=offset) for offset in range(query.days)]
    key = area_key(query.lat, query.lon)
    method, school = query.method, int(query.school)

    found = _from_cache(await cache.read_prayer_days(store, key, dates, method, school, fresh_after=now - PRAYER_TTL))
    missing = [date for date in dates if date not in found]
    if missing:
        gate = asyncio.Semaphore(MAX_PARALLEL_UPSTREAM_CALLS)

        async def fetch(date: dt.date) -> PrayerDay:
            async with gate:
                response = await upstream.prayer_time(
                    lat=query.lat, lon=query.lon, date=date, method=method, school=school
                )
            return normalise(response)

        results = await asyncio.gather(*(fetch(d) for d in missing), return_exceptions=True)
        fetched: dict[dt.date, PrayerDay] = {}
        for date, result in zip(missing, results, strict=True):
            if isinstance(result, BaseException):
                raise result
            fetched[date] = result
        await cache.write_prayer_days(
            store,
            key,
            method,
            school,
            {d: p.model_dump(mode="json", by_alias=True) for d, p in fetched.items()},
            now=now,
        )
        found.update(fetched)
    return PrayerTimesResponse(days=[found[date] for date in dates])
