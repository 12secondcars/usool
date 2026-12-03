from typing import Annotated

from fastapi import APIRouter, HTTPException, Query
from pydantic import ValidationError

from app.deps import StoreDep
from app.schemas.common import error_responses
from app.schemas.config import ConfigQuery, ConfigResponse

router = APIRouter()


@router.get("/config", response_model=ConfigResponse, responses=error_responses(429, 503), summary="Remote config")
async def config(_query: Annotated[ConfigQuery, Query()], store: StoreDep) -> ConfigResponse:
    """Minimum app version, content version and kill switches, exactly as stored. Missing or malformed is 503."""
    rows = await store.get_config()
    try:
        return ConfigResponse.model_validate(
            {
                "min_supported_version": rows.get("min_supported_version"),
                "content_version": rows.get("content_version"),
                "kill_switches": rows.get("kill_switches"),
            },
            strict=True,
        )
    except ValidationError:
        raise HTTPException(
            status_code=503, detail="Config is not set up yet.", headers={"Retry-After": "60"}
        ) from None
