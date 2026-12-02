"""Logging that can never hold a coordinate or an address.

Two defences. Our own middleware logs method, path and status only. And uvicorn's access log, which
prints the client address and the full request target, is scrubbed by a filter.
"""

import logging

ACCESS_LOGGER = "usool.access"
UVICORN_ACCESS_LOGGER = "uvicorn.access"
_UVICORN_ARGS = 5  # client address, method, target, http version, status


class ScrubAccessLogFilter(logging.Filter):
    """Drops the query string and the client address from uvicorn access records."""

    def filter(self, record: logging.LogRecord) -> bool:
        args = record.args
        if isinstance(args, tuple) and len(args) == _UVICORN_ARGS:
            _client, method, target, version, status = args
            path = str(target).split("?", 1)[0]
            record.args = ("-", method, path, version, status)
        return True


def configure_logging() -> None:
    """Idempotent: attach the scrub filter to uvicorn's access logger."""
    logger = logging.getLogger(UVICORN_ACCESS_LOGGER)
    if not any(isinstance(f, ScrubAccessLogFilter) for f in logger.filters):
        logger.addFilter(ScrubAccessLogFilter())
