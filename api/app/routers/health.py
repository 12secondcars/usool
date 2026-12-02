from typing import Annotated

from fastapi import APIRouter, Query

from app import __version__
from app.schemas.health import HealthQuery, HealthResponse

router = APIRouter()


@router.get("/health", response_model=HealthResponse, summary="Liveness")
async def health(_query: Annotated[HealthQuery, Query()]) -> HealthResponse:
    return HealthResponse(status="ok", version=__version__)
