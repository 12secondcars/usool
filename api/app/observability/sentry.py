"""Sentry for the API (sentry-sdk 3). Off unless SENTRY_DSN is set.

Defence in depth, because a leaked coordinate or key cannot be unsent:
1. `data_collection` switches off everything the SDK would gather on its own: user info, cookies, request headers,
   bodies, query parameters, stack-frame variables and source lines. Breadcrumbs are off.
2. `before_send` then scrubs whatever is left: query strings out of URLs, anything shaped like a key, a
   coordinate or an address out of messages, and request, user and server details out of the event.
Sentry 3 replaced `send_default_pii` with `data_collection`; `user_info: False` is the same promise.
"""

import re
from functools import partial
from typing import Any

import sentry_sdk

from app import __version__
from app.settings import Settings

_QUERY_PARAMS = re.compile(r"(?i)(?:[?&;]|\b)(?:api[_-]?key|lat|lon|latitude|longitude|key|token)=[^&\s\"']*")
_COORDINATE_PAIR = re.compile(r"-?\d{1,3}\.\d{2,}\s*,\s*-?\d{1,3}\.\d{2,}")
_IPV4 = re.compile(r"\b\d{1,3}(?:\.\d{1,3}){3}\b")
_DROPPED_EVENT_KEYS = ("user", "breadcrumbs", "server_name")
_KEPT_REQUEST_KEYS = ("method", "url")
_OFF = {"mode": "off"}


def sentry_options(settings: Settings) -> dict[str, Any]:
    if settings.sentry_dsn is None:
        msg = "Sentry options need a DSN."
        raise ValueError(msg)
    secrets = [settings.islamicapi_key.get_secret_value()] if settings.islamicapi_key else []
    return {
        "dsn": settings.sentry_dsn.get_secret_value(),
        "environment": settings.environment,
        "release": __version__,
        "traces_sample_rate": None,
        "max_breadcrumbs": 0,
        "server_name": "",
        "data_collection": {
            "user_info": False,
            "cookies": dict(_OFF),
            "http_headers": {"request": dict(_OFF)},
            "http_bodies": [],
            "url_query_params": dict(_OFF),
            "database_query_data": False,
            "stack_frame_variables": False,
            "frame_context_lines": 0,
        },
        "before_send": partial(scrub_event, secrets=secrets),
    }


def init_sentry(settings: Settings) -> bool:
    """Start Sentry only when a DSN is configured. Returns whether it started."""
    if settings.sentry_dsn is None:
        return False
    sentry_sdk.init(**sentry_options(settings))
    return True


def _clean(text: str, secrets: list[str]) -> str:
    for secret in secrets:
        if secret:
            text = text.replace(secret, "REDACTED")
    text = _QUERY_PARAMS.sub("", text)
    text = _COORDINATE_PAIR.sub("", text)
    return _IPV4.sub("", text)


def _clean_all(value: Any, secrets: list[str]) -> Any:
    if isinstance(value, str):
        return _clean(value, secrets)
    if isinstance(value, dict):
        return {k: _clean_all(v, secrets) for k, v in value.items() if k != "api_key"}
    if isinstance(value, list):
        return [_clean_all(v, secrets) for v in value]
    return value


def scrub_event(event: Any, hint: Any, *, secrets: list[str] | None = None) -> Any:
    """Never drops the event (an error report is worth more than none), only what could identify a person or a key."""
    known = secrets or []
    for key in _DROPPED_EVENT_KEYS:
        event.pop(key, None)
    request = event.get("request")
    if isinstance(request, dict):
        url = str(request.get("url", "")).split("?", 1)[0]
        event["request"] = {
            **{k: request[k] for k in _KEPT_REQUEST_KEYS if k in request and k != "url"},
            **({"url": url} if url else {}),
        }
    for key in ("message", "logentry", "exception", "extra", "tags", "transaction"):
        if key in event:
            event[key] = _clean_all(event[key], known)
    return event
