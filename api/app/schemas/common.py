"""Building blocks shared by the public schemas."""

from typing import Annotated, Any

from pydantic import AfterValidator, BaseModel, ConfigDict, Field
from pydantic.alias_generators import to_camel

# Calculation methods the app may ask for (PRD §7.1 and docs/04 §6 Settings).
# Open question for G1: confirm the islamicapi.com method numbers before the upstream client lands.
ALLOWED_METHODS: frozenset[int] = frozenset({1, 2, 3, 4, 5})
DEFAULT_METHOD = 2  # ISNA


def _at_most_two_decimals(value: float) -> float:
    if abs(value * 100 - round(value * 100)) > 1e-6:
        msg = "must have at most 2 decimal places"
        raise ValueError(msg)
    return value


def _allowed_method(value: int) -> int:
    if value not in ALLOWED_METHODS:
        msg = f"method must be one of {sorted(ALLOWED_METHODS)}"
        raise ValueError(msg)
    return value


Latitude = Annotated[
    float,
    Field(ge=-90, le=90, description="Latitude, already rounded to 2 decimal places on the device."),
    AfterValidator(_at_most_two_decimals),
]
Longitude = Annotated[
    float,
    Field(ge=-180, le=180, description="Longitude, already rounded to 2 decimal places on the device."),
    AfterValidator(_at_most_two_decimals),
]
Method = Annotated[
    int,
    Field(description="Calculation method. 2 is ISNA."),
    AfterValidator(_allowed_method),
]
Clock = Annotated[str, Field(pattern=r"^([01]\d|2[0-3]):[0-5]\d$", description="Local time, HH:MM, 24 hour.")]


class Strict(BaseModel):
    """Request model: unknown fields and parameters are rejected (422)."""

    model_config = ConfigDict(extra="forbid", populate_by_name=True)


class Wire(BaseModel):
    """Response model: camelCase on the wire."""

    model_config = ConfigDict(alias_generator=to_camel, populate_by_name=True)


class ErrorBody(BaseModel):
    """Every non-422 error body: a fixed sentence, never an echo of the request."""

    detail: str


_ERROR_DESCRIPTIONS = {
    413: "The request body is larger than 8 KB.",
    422: "The request or a parameter is not acceptable.",
    429: "Too many requests from this address. Try again in a minute.",
    502: "The data source did not answer correctly. Retry after the Retry-After seconds.",
    503: "Temporarily unavailable. Retry after the Retry-After seconds.",
}


def error_responses(*codes: int) -> dict[int | str, dict[str, Any]]:
    """OpenAPI `responses` for the listed error codes. 429 applies to every route, so every route lists it."""
    return {code: {"model": ErrorBody, "description": _ERROR_DESCRIPTIONS[code]} for code in codes}
