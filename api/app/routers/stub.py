"""Shared by every route that has a contract but no logic yet (G1 replaces these)."""

from typing import Any, NoReturn

from fastapi import HTTPException

from app.schemas.common import NotImplementedBody

NOT_IMPLEMENTED: dict[int | str, dict[str, Any]] = {
    501: {"model": NotImplementedBody, "description": "Not implemented yet."},
}


def not_implemented() -> NoReturn:
    raise HTTPException(status_code=501, detail="Not implemented yet.")
