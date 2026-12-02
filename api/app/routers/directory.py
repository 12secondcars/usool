from typing import Annotated

from fastapi import APIRouter, Query

from app.routers.stub import NOT_IMPLEMENTED, not_implemented
from app.schemas.directory import DirectoryQuery, DirectoryResponse

router = APIRouter()


@router.get("/directory", response_model=DirectoryResponse, responses=NOT_IMPLEMENTED, summary="Partner directory")
async def directory(_query: Annotated[DirectoryQuery, Query()]) -> DirectoryResponse:
    not_implemented()
