"""Per-IP rate limits. The IP is a key in process memory only; it is never stored or logged.

slowapi's `Limiter` owns the storage, the strategy and the key function. Its middleware cannot find route
handlers behind this FastAPI's `_IncludedRouter` (default limits silently never apply), so limits are enforced
by a dependency that hits the limiter directly. `limits.parse` comes with slowapi.
"""

from fastapi import HTTPException, Request
from limits import parse
from slowapi import Limiter
from slowapi.util import get_remote_address

DEFAULT_LIMIT = "60/minute"
REPORT_CONTENT_LIMIT = "5/minute"  # POST /report-content, on top of the default


def build_limiter() -> Limiter:
    """A fresh limiter per app, so tests and workers do not share counters."""
    return Limiter(key_func=get_remote_address, storage_uri="memory://")


def _hit(request: Request, spec: str, scope: str) -> None:
    limiter: Limiter = request.app.state.limiter
    if not limiter.limiter.hit(parse(spec), scope, get_remote_address(request)):
        raise HTTPException(status_code=429, detail="Too many requests.", headers={"Retry-After": "60"})


def enforce_default_limit(request: Request) -> None:
    _hit(request, DEFAULT_LIMIT, "default")


def enforce_report_limit(request: Request) -> None:
    _hit(request, REPORT_CONTENT_LIMIT, "report-content")
