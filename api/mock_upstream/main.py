"""The fake islamicapi.com. Recorded JSON when present, otherwise synthetic payloads built in code.

Every response says which it is: header `X-Usool-Mock: recorded | synthetic`. It checks only that an `api_key`
parameter exists (like the real service refusing a request with none), and never echoes it.
Run alone with `uvicorn mock_upstream.main:app`, or in-process via `USOOL_UPSTREAM=mock` (the default for `make api`).
"""

import datetime as dt
import os
from pathlib import Path
from typing import Any

from fastapi import FastAPI, Request
from fastapi.responses import JSONResponse

from mock_upstream import synthetic
from mock_upstream.fixtures import DEFAULT_FIXTURE_DIR, load_recorded

HEADER = "X-Usool-Mock"
_UNAUTHORIZED = 401
_BAD_REQUEST = 400


def _reply(body: Any, source: str, status_code: int = 200) -> JSONResponse:
    return JSONResponse(body, status_code=status_code, headers={HEADER: source})


def _refuse(code: int, message: str) -> JSONResponse:
    return _reply(synthetic.error(code, message), "synthetic", code)


def _date(raw: str | None) -> dt.date | None:
    try:
        return dt.date.fromisoformat(raw or "")
    except ValueError:
        return None


def create_mock_app(fixture_dir: Path | None = None) -> FastAPI:
    directory = fixture_dir or Path(os.environ.get("MOCK_UPSTREAM_FIXTURES", DEFAULT_FIXTURE_DIR))
    app = FastAPI(title="Usool mock upstream", docs_url=None, redoc_url=None, openapi_url=None)

    def recorded(request: Request) -> Any | None:
        return load_recorded(directory, request.url.path, dict(request.query_params))

    @app.get("/api/v1/prayer-time/")
    async def prayer_time(request: Request) -> JSONResponse:
        query = request.query_params
        if "api_key" not in query:
            return _refuse(_UNAUTHORIZED, "Missing api_key")
        if (found := recorded(request)) is not None:
            return _reply(found, "recorded")
        day = _date(query.get("date"))
        if day is None:
            return _refuse(_BAD_REQUEST, "Invalid date")
        return _reply(synthetic.prayer_time(day, int(query.get("school", "1"))), "synthetic")

    @app.get("/api/v1/fasting/")
    async def fasting(request: Request) -> JSONResponse:
        query = request.query_params
        if "api_key" not in query:
            return _refuse(_UNAUTHORIZED, "Missing api_key")
        if (found := recorded(request)) is not None:
            return _reply(found, "recorded")
        day = _date(query.get("date"))
        if day is None:
            return _refuse(_BAD_REQUEST, "Invalid date")
        return _reply(synthetic.fasting(day), "synthetic")

    @app.get("/api/v1/zakat-nisab/")
    async def zakat_nisab(request: Request) -> JSONResponse:
        query = request.query_params
        if "api_key" not in query:
            return _refuse(_UNAUTHORIZED, "Missing api_key")
        if (found := recorded(request)) is not None:
            return _reply(found, "recorded")
        currency = query.get("currency", "").lower()
        if currency not in synthetic.SYNTHETIC_CURRENCIES:
            return _refuse(_BAD_REQUEST, "Unsupported currency")
        return _reply(synthetic.nisab(currency), "synthetic")

    @app.get("/api/v1/asma-ul-husna/")
    async def asma_ul_husna(request: Request) -> JSONResponse:
        query = request.query_params
        if "api_key" not in query:
            return _refuse(_UNAUTHORIZED, "Missing api_key")
        if (found := recorded(request)) is not None:
            return _reply(found, "recorded")
        return _reply(synthetic.asma_ul_husna(query.get("language", "en")), "synthetic")

    @app.get("/api/v1/dua/")
    async def dua(request: Request) -> JSONResponse:
        query = request.query_params
        if "api_key" not in query:
            return _refuse(_UNAUTHORIZED, "Missing api_key")
        if (found := recorded(request)) is not None:
            return _reply(found, "recorded")
        raw_id = query.get("dua_id")
        return _reply(synthetic.dua_response(int(raw_id) if raw_id and raw_id.isdigit() else None), "synthetic")

    return app


app = create_mock_app()
