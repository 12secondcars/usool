from typing import Annotated

from fastapi import APIRouter, Query

from app.routers.stub import NOT_IMPLEMENTED, not_implemented
from app.schemas.prayer_times import PrayerTimesQuery, PrayerTimesResponse

router = APIRouter()


@router.get("/prayer-times", response_model=PrayerTimesResponse, responses=NOT_IMPLEMENTED, summary="Prayer times")
async def prayer_times(_query: Annotated[PrayerTimesQuery, Query()]) -> PrayerTimesResponse:
    not_implemented()
