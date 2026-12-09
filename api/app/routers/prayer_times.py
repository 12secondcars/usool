from typing import Annotated

from fastapi import APIRouter, Query

from app.deps import ClockDep, StoreDep, UpstreamDep
from app.schemas.common import ensure_in_window, error_responses
from app.schemas.prayer_times import PrayerTimesQuery, PrayerTimesResponse
from app.services import prayer_times as service

router = APIRouter()


@router.get(
    "/prayer-times",
    response_model=PrayerTimesResponse,
    responses=error_responses(429, 502, 503),
    summary="Prayer times",
)
async def prayer_times(
    query: Annotated[PrayerTimesQuery, Query()], store: StoreDep, upstream: UpstreamDep, clock: ClockDep
) -> PrayerTimesResponse:
    now = clock()
    if query.from_ is not None:
        ensure_in_window(query.from_, now)
    return await service.prayer_times(query, store=store, upstream=upstream, now=now)
