"""Logging that can never hold a coordinate or an address.

Two defences. Our own middleware logs method, path and status only. And uvicorn's access log, which
prints the client address and the full request target, is scrubbed by a filter.
"""

import logging

APP_LOGGER = "usool"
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


# These libraries log full request URLs (the key and the coordinates are in them) at INFO, or SQL with its
# parameters at INFO when echo is on. Nothing from them is wanted below WARNING.
QUIET_LOGGERS = ("httpx", "httpcore", "sqlalchemy.engine", "sqlalchemy.pool")


def configure_logging() -> None:
    """Idempotent: scrub uvicorn's access logger and silence the libraries that would print URLs."""
    logger = logging.getLogger(UVICORN_ACCESS_LOGGER)
    if not any(isinstance(f, ScrubAccessLogFilter) for f in logger.filters):
        logger.addFilter(ScrubAccessLogFilter())
    for name in QUIET_LOGGERS:
        logging.getLogger(name).setLevel(logging.WARNING)
    app_logger = logging.getLogger(APP_LOGGER)
    if not app_logger.handlers:  # uvicorn configures only its own loggers; ours would otherwise print nothing
        handler = logging.StreamHandler()
        handler.setFormatter(logging.Formatter("%(asctime)s %(levelname)s %(name)s %(message)s"))
        app_logger.addHandler(handler)
    app_logger.setLevel(logging.INFO)
