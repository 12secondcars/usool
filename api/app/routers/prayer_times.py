from typing import Annotated

from fastapi import APIRouter, Query

from app.deps import ClockDep, StoreDep, UpstreamDep
from app.schemas.common import UPSTREAM_ERRORS
from app.schemas.prayer_times import PrayerTimesQuery, PrayerTimesResponse
from app.services import prayer_times as service

router = APIRouter()


@router.get("/prayer-times", response_model=PrayerTimesResponse, responses=UPSTREAM_ERRORS, summary="Prayer times")
async def prayer_times(
    query: Annotated[PrayerTimesQuery, Query()], store: StoreDep, upstream: UpstreamDep, clock: ClockDep
) -> PrayerTimesResponse:
    return await service.prayer_times(query, store=store, upstream=upstream, now=clock())
