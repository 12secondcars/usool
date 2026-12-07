"""httpx client for islamicapi.com. The key goes in the query string (the upstream's own design) and nowhere else.

Every failure leaves here as an `UpstreamError` raised outside any `except` block, so no httpx exception (whose
message holds the full URL, key included) is ever chained to it, logged, or sent to Sentry.
"""

import asyncio
import datetime as dt
from typing import Any

import httpx
from pydantic import BaseModel, SecretStr, ValidationError

from app.settings import Settings
from app.upstream.budget import UpstreamBudget
from app.upstream.errors import UpstreamBudgetExhaustedError, UpstreamError, UpstreamFailure
from app.upstream.models import FastingResponse, NisabResponse, PrayerTimeResponse

PRAYER_TIME = "/api/v1/prayer-time/"
FASTING = "/api/v1/fasting/"
ZAKAT_NISAB = "/api/v1/zakat-nisab/"
GRAMS = frozenset({"g", "gram"})  # we ask for `unit=g`; the real service answers "gram" (recorded 7 Dec 2026)

# Calls in flight across all requests. This bounds concurrency only; how many calls are made over time is bounded
# by `UpstreamBudget`, which every call except the health probe spends from.
MAX_CONCURRENT_UPSTREAM_CALLS = 8
_HTTP_OK = 200
_HTTP_BAD_REQUEST = 400


def coordinate(value: float) -> str:
    """Two decimal places, always. `+ 0.0` turns -0.0 into 0.0."""
    return f"{round(value, 2) + 0.0:.2f}"


def build_http_client(settings: Settings) -> httpx.AsyncClient:
    """The live client, or, in mock mode, one wired straight to the in-process fake upstream."""
    if settings.mock_upstream:
        from mock_upstream.main import app as mock_app  # only imported in mock mode

        return httpx.AsyncClient(
            transport=httpx.ASGITransport(app=mock_app), base_url=settings.upstream_base_url, timeout=settings.timeout_s
        )
    return httpx.AsyncClient(base_url=settings.upstream_base_url, timeout=settings.timeout_s, follow_redirects=False)


class IslamicApiClient:
    def __init__(
        self,
        http: httpx.AsyncClient,
        api_key: SecretStr,
        *,
        max_concurrent: int = MAX_CONCURRENT_UPSTREAM_CALLS,
        budget: UpstreamBudget | None = None,
    ) -> None:
        self._http = http
        self._api_key = api_key
        self._gate = asyncio.Semaphore(max_concurrent)
        self._budget = budget or UpstreamBudget()

    async def prayer_time(
        self, *, lat: float, lon: float, date: dt.date, method: int, school: int, spend_budget: bool = True
    ) -> PrayerTimeResponse:
        params = {"lat": coordinate(lat), "lon": coordinate(lon), "date": date.isoformat(), "method": method,
                  "school": school}  # fmt: skip
        result = await self._get(PRAYER_TIME, params, PrayerTimeResponse, spend_budget=spend_budget)
        if result.data.date.gregorian.date != date:
            raise UpstreamError(UpstreamFailure.BAD_SHAPE, PRAYER_TIME)
        return result

    async def fasting(self, *, lat: float, lon: float, method: int, date: dt.date) -> FastingResponse:
        params = {"lat": coordinate(lat), "lon": coordinate(lon), "date": date.isoformat(), "method": method}
        result = await self._get(FASTING, params, FastingResponse)
        if not any(day.date == date for day in result.data.fasting):
            raise UpstreamError(UpstreamFailure.BAD_SHAPE, FASTING)
        return result

    async def nisab(self, *, currency: str) -> NisabResponse:
        params = {"standard": "common", "currency": currency.lower(), "unit": "g"}
        result = await self._get(ZAKAT_NISAB, params, NisabResponse)
        if result.currency.lower() != currency.lower() or result.weight_unit not in GRAMS:
            raise UpstreamError(UpstreamFailure.BAD_SHAPE, ZAKAT_NISAB)
        return result

    async def _get[M: BaseModel](
        self, path: str, params: dict[str, Any], model: type[M], *, spend_budget: bool = True
    ) -> M:
        if spend_budget:
            decision = self._budget.try_spend()
            if not decision.allowed:
                raise UpstreamBudgetExhaustedError(
                    path, retry_after_s=decision.retry_after_s, first_in_period=decision.first_in_period
                )
        failure: UpstreamFailure | None = None
        parsed: M | None = None
        try:
            async with self._gate:
                response = await self._http.get(path, params={**params, "api_key": self._api_key.get_secret_value()})
        except httpx.TimeoutException:
            failure = UpstreamFailure.TIMEOUT
        except httpx.HTTPError:
            failure = UpstreamFailure.UNREACHABLE
        else:
            if response.status_code == _HTTP_BAD_REQUEST:
                failure = UpstreamFailure.REJECTED
            elif response.status_code != _HTTP_OK:
                failure = UpstreamFailure.BAD_STATUS
            else:
                try:
                    parsed = model.model_validate_json(response.content)
                except ValidationError:
                    failure = UpstreamFailure.BAD_SHAPE
        if parsed is None:
            raise UpstreamError(failure or UpstreamFailure.BAD_SHAPE, path)
        return parsed
