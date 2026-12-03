from fastapi import APIRouter

from app.routers.stub import NOT_IMPLEMENTED, not_implemented
from app.schemas.report_content import ReportContentRequest, ReportContentResponse

router = APIRouter()


@router.post(
    "/report-content",
    response_model=ReportContentResponse,
    status_code=202,
    responses=NOT_IMPLEMENTED,
    summary="Report an issue with a lesson",
)
async def report_content(_body: ReportContentRequest) -> ReportContentResponse:
    not_implemented()
