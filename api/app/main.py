import logging
from collections.abc import Awaitable, Callable

from fastapi import Depends, FastAPI, Request, Response

from app import __version__
from app.limits import build_limiter, enforce_default_limit
from app.logging_config import ACCESS_LOGGER, configure_logging
from app.routers import config, directory, fasting, health, nisab, prayer_times, report_content

access_log = logging.getLogger(ACCESS_LOGGER)


def create_app() -> FastAPI:
    configure_logging()
    app = FastAPI(
        title="Usool API",
        version=__version__,
        docs_url=None,
        redoc_url=None,
        dependencies=[Depends(enforce_default_limit)],
    )
    app.state.limiter = build_limiter()

    @app.middleware("http")
    async def log_request(request: Request, call_next: Callable[[Request], Awaitable[Response]]) -> Response:
        response = await call_next(request)
        # Path only. Never the query string (coordinates) and never the client address.
        access_log.info("%s %s %d", request.method, request.url.path, response.status_code)
        return response

    for module in (health, prayer_times, fasting, nisab, directory, report_content, config):
        app.include_router(module.router)
    return app


app = create_app()
