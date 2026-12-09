import logging
from collections.abc import AsyncIterator, Awaitable, Callable
from contextlib import asynccontextmanager

import httpx
import sentry_sdk
from fastapi import Depends, FastAPI, Request, Response
from fastapi.responses import JSONResponse

from app import __version__
from app.body_limit import BodySizeLimitMiddleware
from app.db.memory import MemoryStore
from app.db.postgres import PostgresStore, normalise_url
from app.db.store import Store, StoreUnavailableError
from app.deps import Clock, utc_now
from app.limits import build_limiter, enforce_default_limit
from app.logging_config import ACCESS_LOGGER, configure_logging
from app.observability.sentry import init_sentry
from app.routers import config, directory, fasting, health, nisab, prayer_times, report_content
from app.services.upstream_probe import UpstreamProbe
from app.settings import ConfigError, Settings
from app.upstream.budget import UpstreamBudget
from app.upstream.client import IslamicApiClient, build_http_client
from app.upstream.errors import UpstreamBudgetExhaustedError, UpstreamError

access_log = logging.getLogger(ACCESS_LOGGER)
failure_log = logging.getLogger("usool.upstream")
RETRY_AFTER_S = "60"


def build_store(settings: Settings) -> Store:
    if settings.database_url is not None:
        return PostgresStore(normalise_url(settings.database_url.get_secret_value()))
    return MemoryStore()  # mock mode only: Settings.from_env refuses a live server without a database


def create_app(
    settings: Settings | None = None,
    *,
    store: Store | None = None,
    upstream: IslamicApiClient | None = None,
    clock: Clock | None = None,
) -> FastAPI:
    """`store`, `upstream` and `clock` are for tests. In production they are built at startup from the environment."""
    configure_logging()

    @asynccontextmanager
    async def lifespan(app: FastAPI) -> AsyncIterator[None]:
        active = settings or Settings.from_env()
        init_sentry(active)
        http: httpx.AsyncClient | None = None
        active_upstream = upstream
        if active_upstream is None:
            http = build_http_client(active)
            if active.islamicapi_key is None:
                msg = "ISLAMICAPI_KEY is not set."
                raise ConfigError(msg)
            budget = UpstreamBudget(
                capacity=active.upstream_budget_burst, refill_per_second=active.upstream_budget_per_minute / 60
            )
            active_upstream = IslamicApiClient(http, active.islamicapi_key, budget=budget)
        active_store = store or build_store(active)
        app.state.upstream = active_upstream
        app.state.store = active_store
        app.state.clock = clock or utc_now
        try:
            yield
        finally:
            if http is not None:
                await http.aclose()
            await active_store.aclose()

    app = FastAPI(
        title="Usool API",
        version=__version__,
        docs_url=None,
        redoc_url=None,
        dependencies=[Depends(enforce_default_limit)],
        lifespan=lifespan,
    )
    app.state.limiter = build_limiter()
    app.state.probe = UpstreamProbe()

    @app.exception_handler(UpstreamBudgetExhaustedError)
    async def upstream_budget_exhausted(_request: Request, error: UpstreamBudgetExhaustedError) -> JSONResponse:
        # Our own limit, not the upstream failing. Log and tell Sentry once per exhaustion period, not per request.
        if error.first_in_period:
            failure_log.warning("upstream call budget exhausted endpoint=%s", error.endpoint)
            with sentry_sdk.new_scope() as scope:
                scope.set_tag("upstream.endpoint", error.endpoint)
                scope.set_tag("upstream.kind", error.kind.value)
                sentry_sdk.capture_exception(error)
        return JSONResponse(
            {"detail": "Temporarily unavailable. Try again shortly."},
            status_code=503,
            headers={"Retry-After": str(error.retry_after_s)},
        )

    @app.exception_handler(UpstreamError)
    async def upstream_failed(_request: Request, error: UpstreamError) -> JSONResponse:
        # Only the endpoint name and the failure kind: never the URL, query, body or key.
        failure_log.warning("upstream failure endpoint=%s kind=%s", error.endpoint, error.kind.value)
        with sentry_sdk.new_scope() as scope:  # no-op when Sentry is off
            scope.set_tag("upstream.endpoint", error.endpoint)
            scope.set_tag("upstream.kind", error.kind.value)
            sentry_sdk.capture_exception(error)
        return JSONResponse(
            {"detail": "The data source is not answering correctly. Try again shortly."},
            status_code=502,
            headers={"Retry-After": RETRY_AFTER_S},
        )

    @app.exception_handler(StoreUnavailableError)
    async def store_unavailable(_request: Request, _error: StoreUnavailableError) -> JSONResponse:
        return JSONResponse(
            {"detail": "Temporarily unavailable. Try again shortly."},
            status_code=503,
            headers={"Retry-After": RETRY_AFTER_S},
        )

    app.add_middleware(BodySizeLimitMiddleware)  # inside the access log, so 413s are logged too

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
