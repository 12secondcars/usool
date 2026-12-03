from typing import Literal

from app.schemas.common import Strict, Wire


class HealthQuery(Strict):
    """GET /health takes no parameters."""


class HealthResponse(Wire):
    status: Literal["ok"]
    version: str
