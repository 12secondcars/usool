import datetime as dt
import logging
from typing import Annotated

from fastapi import APIRouter, Query
from pydantic import ValidationError

from app.deps import ClockDep, StoreDep
from app.schemas.common import error_responses
from app.schemas.directory import DirectoryQuery, DirectoryResponse, PartnerOrg

router = APIRouter()
log = logging.getLogger("usool.directory")


def twelve_months_before(today: dt.date) -> dt.date:
    """The same calendar day a year earlier (29 Feb becomes 28 Feb)."""
    try:
        return today.replace(year=today.year - 1)
    except ValueError:
        return today.replace(year=today.year - 1, day=28)


@router.get(
    "/directory",
    response_model=DirectoryResponse,
    responses=error_responses(429, 503),
    summary="Partner directory",
)
async def directory(_query: Annotated[DirectoryQuery, Query()], store: StoreDep, clock: ClockDep) -> DirectoryResponse:
    """Every active partner verified in the last 12 months. No location in, none used: the phone filters by distance."""
    cutoff = twelve_months_before(clock().date())
    partners: list[PartnerOrg] = []
    for row in await store.list_active_partners():
        try:
            partner = PartnerOrg.model_validate(row)
        except ValidationError:
            log.warning("skipping a partner row that does not match the contract")  # never guess a value
            continue
        if partner.verified_at >= cutoff:
            partners.append(partner)
    return DirectoryResponse(partners=partners)
