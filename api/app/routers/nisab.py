from typing import Annotated

from fastapi import APIRouter, Query

from app.routers.stub import NOT_IMPLEMENTED, not_implemented
from app.schemas.nisab import NisabQuery, NisabResponse

router = APIRouter()


@router.get("/nisab", response_model=NisabResponse, responses=NOT_IMPLEMENTED, summary="Zakah nisab")
async def nisab(_query: Annotated[NisabQuery, Query()]) -> NisabResponse:
    not_implemented()
