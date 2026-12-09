"""Upstream failures. Messages are fixed strings: never a URL, a query, a body or the key."""

from enum import StrEnum


class UpstreamFailure(StrEnum):
    TIMEOUT = "timeout"
    UNREACHABLE = "unreachable"
    BAD_STATUS = "bad_status"
    BAD_SHAPE = "bad_shape"
    REJECTED = "rejected"  # upstream said the request itself was invalid (for example an unknown currency)
    BUDGET_EXHAUSTED = "budget_exhausted"  # our own call budget is spent; the upstream was not called


class UpstreamError(Exception):
    """Raised by the client for every failure. `kind` and `endpoint` are safe to log and to send to Sentry."""

    def __init__(self, kind: UpstreamFailure, endpoint: str) -> None:
        super().__init__(f"upstream {endpoint}: {kind.value}")
        self.kind = kind
        self.endpoint = endpoint


class UpstreamBudgetExhaustedError(UpstreamError):
    """The process-wide call budget is spent. The upstream was not called. Routes answer 503 with `Retry-After`."""

    def __init__(self, endpoint: str, *, retry_after_s: int, first_in_period: bool) -> None:
        super().__init__(UpstreamFailure.BUDGET_EXHAUSTED, endpoint)
        self.retry_after_s = retry_after_s
        self.first_in_period = first_in_period
