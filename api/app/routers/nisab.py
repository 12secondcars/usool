from typing import Annotated

from fastapi import APIRouter, HTTPException, Query

from app.deps import ClockDep, StoreDep, UpstreamDep
from app.schemas.common import UPSTREAM_ERRORS, ErrorBody
from app.schemas.nisab import NisabQuery, NisabResponse
from app.services import fasting_nisab

router = APIRouter()

RESPONSES = {**UPSTREAM_ERRORS, 422: {"model": ErrorBody, "description": "Unsupported currency."}}


@router.get("/nisab", response_model=NisabResponse, responses=RESPONSES, summary="Zakah nisab")
async def nisab(
    query: Annotated[NisabQuery, Query()], store: StoreDep, upstream: UpstreamDep, clock: ClockDep
) -> NisabResponse:
    try:
        return await fasting_nisab.nisab(query, store=store, upstream=upstream, now=clock())
    except fasting_nisab.CurrencyNotSupportedError:
        raise HTTPException(status_code=422, detail=fasting_nisab.UNSUPPORTED_CURRENCY) from None
