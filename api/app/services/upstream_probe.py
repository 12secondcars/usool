"""A synthetic check of islamicapi.com for /health/upstream: Toronto, today, answered from memory for 15 minutes
(1 minute after a failure, so recovery shows quickly) so no number of monitors can fan out to the upstream.

The probe does not spend from the users' call budget: it makes at most one call a minute (the cache above), so it
cannot starve users, and an exhausted budget cannot make health report the upstream as down."""

import asyncio
import datetime as dt

from app.schemas.health import UpstreamHealthResponse
from app.upstream.client import IslamicApiClient
from app.upstream.errors import UpstreamError

TORONTO = (43.65, -79.38)  # a public city, never a user's location
OK_TTL = dt.timedelta(minutes=15)
DOWN_TTL = dt.timedelta(minutes=1)
ISNA = 2
STANDARD_ASR = 1


class UpstreamProbe:
    def __init__(self) -> None:
        self._lock = asyncio.Lock()
        self._last: UpstreamHealthResponse | None = None

    async def check(self, upstream: IslamicApiClient, now: dt.datetime) -> UpstreamHealthResponse:
        async with self._lock:  # concurrent callers share one probe
            last = self._last
            if last is not None:
                ttl = OK_TTL if last.status == "ok" else DOWN_TTL
                if now - last.checked_at < ttl:
                    return last
            self._last = await self._probe(upstream, now)
            return self._last

    @staticmethod
    async def _probe(upstream: IslamicApiClient, now: dt.datetime) -> UpstreamHealthResponse:
        reason: str | None = None
        try:
            await upstream.prayer_time(
                lat=TORONTO[0], lon=TORONTO[1], date=now.date(), method=ISNA, school=STANDARD_ASR, spend_budget=False
            )
        except UpstreamError as error:
            reason = error.kind.value
        return UpstreamHealthResponse(status="down" if reason else "ok", reason=reason, checked_at=now)
