"""Configuration from the process environment only. No `.env` file is read, and the key is never printed.

ISLAMICAPI_KEY    the islamicapi.com key (live mode only; absent from the app, tests and logs)
USOOL_UPSTREAM    `mock` serves the in-process fake upstream (make api, CI); anything else is live
ISLAMICAPI_BASE_URL  override for staging proxies; must be https unless the mock is on
DATABASE_URL      Postgres for the caches, directory, config and reports (the `usool_api` role)
SENTRY_DSN        unset means Sentry is off
UPSTREAM_BUDGET_BURST       islamicapi.com calls allowed in a burst (process-wide token bucket)
UPSTREAM_BUDGET_PER_MINUTE  islamicapi.com calls added back per minute
    Both budget numbers are PLACEHOLDERS until Josh chooses them from the islamicapi.com plan (H-07).
"""

import os
from collections.abc import Mapping
from dataclasses import dataclass, field

from pydantic import SecretStr

from app.upstream.budget import DEFAULT_BURST, DEFAULT_PER_MINUTE

DEFAULT_BASE_URL = "https://islamicapi.com"
MOCK_BASE_URL = "http://mock-upstream.invalid"
DEFAULT_TIMEOUT_S = 5.0


def _positive(source: Mapping[str, str], name: str, default: float) -> float:
    raw = source.get(name)
    if not raw:
        return default
    try:
        value = float(raw)
    except ValueError:
        value = 0.0
    if not value > 0 or value == float("inf"):
        msg = f"{name} must be a positive number."
        raise ConfigError(msg)
    return value


class ConfigError(RuntimeError):
    """Startup misconfiguration. The message never contains a value from the environment."""


@dataclass(frozen=True)
class Settings:
    mock_upstream: bool = False
    islamicapi_key: SecretStr | None = field(default=None, repr=False)
    upstream_base_url: str = DEFAULT_BASE_URL
    timeout_s: float = DEFAULT_TIMEOUT_S
    database_url: SecretStr | None = field(default=None, repr=False)
    sentry_dsn: SecretStr | None = field(default=None, repr=False)
    environment: str = "development"
    upstream_budget_burst: int = DEFAULT_BURST  # placeholder pending H-07
    upstream_budget_per_minute: float = DEFAULT_PER_MINUTE  # placeholder pending H-07

    @classmethod
    def from_env(cls, env: Mapping[str, str] | None = None) -> "Settings":
        source = os.environ if env is None else env
        mock = source.get("USOOL_UPSTREAM", "").lower() == "mock"
        key = source.get("ISLAMICAPI_KEY") or None
        base_url = source.get("ISLAMICAPI_BASE_URL") or (MOCK_BASE_URL if mock else DEFAULT_BASE_URL)
        if not mock and key is None:
            msg = "ISLAMICAPI_KEY is not set (or set USOOL_UPSTREAM=mock for local development)."
            raise ConfigError(msg)
        if not mock and not base_url.startswith("https://"):
            msg = "ISLAMICAPI_BASE_URL must be https."
            raise ConfigError(msg)
        database_url = source.get("DATABASE_URL") or None
        if not mock and database_url is None:
            msg = "DATABASE_URL is not set."
            raise ConfigError(msg)
        dsn = source.get("SENTRY_DSN") or None
        return cls(
            mock_upstream=mock,
            islamicapi_key=SecretStr(key or "MOCK-KEY-NOT-A-SECRET") if mock or key else None,
            upstream_base_url=base_url,
            timeout_s=float(source.get("UPSTREAM_TIMEOUT_S") or DEFAULT_TIMEOUT_S),
            database_url=SecretStr(database_url) if database_url else None,
            sentry_dsn=SecretStr(dsn) if dsn else None,
            environment=source.get("USOOL_ENV", "development"),
            upstream_budget_burst=max(1, int(_positive(source, "UPSTREAM_BUDGET_BURST", DEFAULT_BURST))),
            upstream_budget_per_minute=_positive(source, "UPSTREAM_BUDGET_PER_MINUTE", DEFAULT_PER_MINUTE),
        )
