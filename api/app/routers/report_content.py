from fastapi import APIRouter, Depends, HTTPException

from app.deps import ClockDep, StoreDep
from app.limits import enforce_report_limit
from app.sanitize import strip_markup
from app.schemas.common import error_responses
from app.schemas.report_content import ReportContentRequest, ReportContentResponse
from app.services import cache

router = APIRouter()


@router.post(
    "/report-content",
    response_model=ReportContentResponse,
    status_code=202,
    responses=error_responses(413, 429, 503),
    dependencies=[Depends(enforce_report_limit)],
    summary="Report an issue with a lesson",
)
async def report_content(body: ReportContentRequest, store: StoreDep, clock: ClockDep) -> ReportContentResponse:
    """Stores the five fields as plain text. The sender's address is never read here, so it cannot be stored."""
    fields = {name: strip_markup(value) for name, value in body.model_dump().items()}
    if not all(fields.values()):
        raise HTTPException(status_code=422, detail="Nothing is left of the report once markup is removed.")
    await store.add_report(fields, created_at=cache.day_floor(clock()))
    return ReportContentResponse(status="received")
