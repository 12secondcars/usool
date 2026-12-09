"""A process-wide budget on how many calls are made to islamicapi.com over time (a token bucket).

The semaphore in the client bounds calls in flight; this bounds calls made. It lives in process memory only and
holds no request data: just a token count and a timestamp. The clock is injected so tests never sleep.

The numbers are placeholders until Josh chooses them from the islamicapi.com plan (H-07).
"""

import math
import time
from collections.abc import Callable
from dataclasses import dataclass

DEFAULT_BURST = 600  # ten cold /prayer-times requests (60 calls each) back to back
DEFAULT_PER_MINUTE = 300.0  # five cold requests a minute sustained, process-wide
COLD_REQUEST_CALLS = 60  # 30 dated calls for each of two schools: what Retry-After waits for


@dataclass(frozen=True)
class BudgetDecision:
    allowed: bool
    retry_after_s: int = 0
    first_in_period: bool = False  # True for the first refusal after the budget was last available


class UpstreamBudget:
    def __init__(
        self,
        *,
        capacity: int = DEFAULT_BURST,
        refill_per_second: float = DEFAULT_PER_MINUTE / 60,
        clock: Callable[[], float] = time.monotonic,
        retry_tokens: int = COLD_REQUEST_CALLS,
    ) -> None:
        if capacity <= 0 or refill_per_second <= 0:
            msg = "capacity and refill_per_second must be positive."
            raise ValueError(msg)
        self._capacity = float(capacity)
        self._rate = refill_per_second
        self._clock = clock
        self._retry_tokens = float(min(retry_tokens, capacity))
        self._tokens = float(capacity)
        self._stamp = clock()
        self._refused = False

    def _refill(self) -> None:
        now = self._clock()
        self._tokens = min(self._capacity, self._tokens + max(0.0, now - self._stamp) * self._rate)
        self._stamp = now

    def try_spend(self) -> BudgetDecision:
        """Take one token if there is one. Synchronous, so it is atomic on the event loop."""
        self._refill()
        if self._tokens >= 1.0:
            self._tokens -= 1.0
            self._refused = False
            return BudgetDecision(allowed=True)
        first = not self._refused
        self._refused = True
        wait = math.ceil(max(0.0, self._retry_tokens - self._tokens) / self._rate)
        return BudgetDecision(allowed=False, retry_after_s=max(1, wait), first_in_period=first)
