from typing import Annotated

from fastapi import APIRouter, Query

from app.deps import ClockDep, StoreDep, UpstreamDep
from app.schemas.common import ensure_in_window, error_responses
from app.schemas.fasting import FastingQuery, FastingResponse
from app.services import fasting_nisab

router = APIRouter()


@router.get(
    "/fasting",
    response_model=FastingResponse,
    responses=error_responses(429, 502, 503),
    summary="Suhur, iftar and length",
)
async def fasting(
    query: Annotated[FastingQuery, Query()], store: StoreDep, upstream: UpstreamDep, clock: ClockDep
) -> FastingResponse:
    now = clock()
    if query.date is not None:
        ensure_in_window(query.date, now)
    return await fasting_nisab.fasting(query, store=store, upstream=upstream, now=now)
