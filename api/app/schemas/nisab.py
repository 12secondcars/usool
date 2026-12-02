import datetime as dt

from pydantic import Field

from app.schemas.common import Strict, Wire


class NisabQuery(Strict):
    currency: str = Field(pattern=r"^[A-Z]{3}$", description="ISO 4217 code, upper case.")


class MetalNisab(Wire):
    total: float
    per_gram: float


class NisabResponse(Wire):
    currency: str
    gold: MetalNisab
    silver: MetalNisab
    updated_at: dt.datetime
