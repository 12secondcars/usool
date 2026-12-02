import datetime as dt
from typing import Any, Literal

from app.schemas.common import Strict, Wire


class DirectoryQuery(Strict):
    """GET /directory takes no parameters, and in particular no location (API-9). The phone filters by distance."""


class PartnerOrg(Wire):
    id: str
    slug: str
    name: str
    type: Literal["masjid", "org", "circle"]
    city: str
    lat: float
    lon: float
    jumuah: dict[str, Any] | None = None
    new_muslim_circle: dict[str, Any] | None = None
    contact_url: str | None = None
    schools: list[str]
    verified_at: dt.date


class DirectoryResponse(Wire):
    partners: list[PartnerOrg]
