from typing import Annotated

from fastapi import APIRouter, Query

from app.routers.stub import NOT_IMPLEMENTED, not_implemented
from app.schemas.config import ConfigQuery, ConfigResponse

router = APIRouter()


@router.get("/config", response_model=ConfigResponse, responses=NOT_IMPLEMENTED, summary="Remote config")
async def config(_query: Annotated[ConfigQuery, Query()]) -> ConfigResponse:
    not_implemented()
