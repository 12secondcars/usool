"""FastAPI dependencies. Everything a route needs lives on `app.state`, set once at startup."""

import datetime as dt
from collections.abc import Callable
from typing import Annotated

from fastapi import Depends, Request

from app.db.store import Store
from app.upstream.client import IslamicApiClient

Clock = Callable[[], dt.datetime]


def utc_now() -> dt.datetime:
    return dt.datetime.now(dt.UTC)


def get_store(request: Request) -> Store:
    store: Store = request.app.state.store
    return store


def get_upstream(request: Request) -> IslamicApiClient:
    upstream: IslamicApiClient = request.app.state.upstream
    return upstream


def get_clock(request: Request) -> Clock:
    clock: Clock = request.app.state.clock
    return clock


StoreDep = Annotated[Store, Depends(get_store)]
UpstreamDep = Annotated[IslamicApiClient, Depends(get_upstream)]
ClockDep = Annotated[Clock, Depends(get_clock)]
