import datetime as dt
from typing import Literal

from app.schemas.common import Strict, Wire


class HealthQuery(Strict):
    """GET /health takes no parameters."""


class HealthResponse(Wire):
    status: Literal["ok"]
    version: str


class UpstreamHealthResponse(Wire):
    """Whether islamicapi.com is answering with a shape we accept. Never the payload, never the key."""

    status: Literal["ok", "down"]
    reason: str | None = None
    checked_at: dt.datetime
