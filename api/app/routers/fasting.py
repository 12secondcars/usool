from typing import Annotated

from fastapi import APIRouter, Query

from app.deps import ClockDep, StoreDep, UpstreamDep
from app.schemas.common import UPSTREAM_ERRORS
from app.schemas.fasting import FastingQuery, FastingResponse
from app.services import fasting_nisab

router = APIRouter()


@router.get("/fasting", response_model=FastingResponse, responses=UPSTREAM_ERRORS, summary="Suhur, iftar and length")
async def fasting(
    query: Annotated[FastingQuery, Query()], store: StoreDep, upstream: UpstreamDep, clock: ClockDep
) -> FastingResponse:
    return await fasting_nisab.fasting(query, store=store, upstream=upstream, now=clock())
