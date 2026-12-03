from typing import Annotated

from fastapi import APIRouter, Query

from app.routers.stub import NOT_IMPLEMENTED, not_implemented
from app.schemas.fasting import FastingQuery, FastingResponse

router = APIRouter()


@router.get("/fasting", response_model=FastingResponse, responses=NOT_IMPLEMENTED, summary="Suhur, iftar and length")
async def fasting(_query: Annotated[FastingQuery, Query()]) -> FastingResponse:
    not_implemented()
