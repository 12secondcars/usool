"""Upstream failures. Messages are fixed strings: never a URL, a query, a body or the key."""

from enum import StrEnum


class UpstreamFailure(StrEnum):
    TIMEOUT = "timeout"
    UNREACHABLE = "unreachable"
    BAD_STATUS = "bad_status"
    BAD_SHAPE = "bad_shape"
    REJECTED = "rejected"  # upstream said the request itself was invalid (for example an unknown currency)


class UpstreamError(Exception):
    """Raised by the client for every failure. `kind` and `endpoint` are safe to log and to send to Sentry."""

    def __init__(self, kind: UpstreamFailure, endpoint: str) -> None:
        super().__init__(f"upstream {endpoint}: {kind.value}")
        self.kind = kind
        self.endpoint = endpoint
