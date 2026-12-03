from typing import Annotated, Any

from fastapi import APIRouter, Query, Request
from fastapi.responses import JSONResponse

from app import __version__
from app.deps import ClockDep, UpstreamDep
from app.schemas.common import error_responses
from app.schemas.health import HealthQuery, HealthResponse, UpstreamHealthResponse
from app.services.upstream_probe import UpstreamProbe

router = APIRouter()

UPSTREAM_DOWN: dict[int | str, dict[str, Any]] = {
    503: {"model": UpstreamHealthResponse, "description": "The data source is not answering correctly."}
}


@router.get("/health", response_model=HealthResponse, responses=error_responses(429), summary="Liveness")
async def health(_query: Annotated[HealthQuery, Query()]) -> HealthResponse:
    return HealthResponse(status="ok", version=__version__)


@router.get(
    "/health/upstream",
    response_model=UpstreamHealthResponse,
    responses={**UPSTREAM_DOWN, **error_responses(429)},
    summary="Is the data source answering? Cached 15 minutes.",
)
async def health_upstream(
    _query: Annotated[HealthQuery, Query()], request: Request, upstream: UpstreamDep, clock: ClockDep
) -> UpstreamHealthResponse | JSONResponse:
    probe: UpstreamProbe = request.app.state.probe
    result = await probe.check(upstream, clock())
    if result.status == "down":
        return JSONResponse(result.model_dump(mode="json", by_alias=True), status_code=503)
    return result
