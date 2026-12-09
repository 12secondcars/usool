"""SP-6 follow-up: a process-wide budget on upstream call volume over time, on top of the concurrency cap.

The budget is a token bucket with an injected clock, held in memory only. Exhaustion never reaches the upstream,
never writes the cache, and never puts a key or a coordinate in a log line.
"""

import asyncio
import datetime as dt
import logging

import httpx
import pytest
import respx
from fastapi.testclient import TestClient
from pydantic import SecretStr

from app.db.memory import MemoryStore
from app.main import create_app
from app.settings import Settings
from app.upstream.budget import UpstreamBudget
from app.upstream.client import IslamicApiClient
from app.upstream.errors import UpstreamBudgetExhaustedError, UpstreamError, UpstreamFailure
from mock_upstream import synthetic
from tests.conftest import NOW, TEST_KEY, UPSTREAM_BASE, FakeClock, live_settings
from tests.helpers import FASTING_PATH, NISAB_PATH, PRAYER_PATH, serve_prayer_times

PARAMS = {"lat": "43.65", "lon": "-79.38", "from": "2026-11-29", "days": "3", "method": "2", "school": "1"}


class Ticker:
    """A settable monotonic clock in seconds."""

    def __init__(self) -> None:
        self.now = 1000.0

    def __call__(self) -> float:
        return self.now


def test_the_bucket_starts_full_spends_one_per_call_and_then_refuses() -> None:
    ticker = Ticker()
    budget = UpstreamBudget(capacity=3, refill_per_second=1.0, clock=ticker)

    assert [budget.try_spend().allowed for _ in range(4)] == [True, True, True, False]


def test_tokens_return_over_time_with_the_injected_clock_and_never_beyond_capacity() -> None:
    ticker = Ticker()
    budget = UpstreamBudget(capacity=3, refill_per_second=1.0, clock=ticker)
    for _ in range(3):
        budget.try_spend()

    ticker.now += 2.0
    assert [budget.try_spend().allowed for _ in range(3)] == [True, True, False]

    ticker.now += 10_000.0  # a long quiet spell refills to capacity, not past it
    assert [budget.try_spend().allowed for _ in range(4)] == [True, True, True, False]


def test_retry_after_is_whole_seconds_until_a_useful_amount_of_budget_returns() -> None:
    ticker = Ticker()
    budget = UpstreamBudget(capacity=100, refill_per_second=2.0, clock=ticker, retry_tokens=60)
    for _ in range(100):
        budget.try_spend()

    refused = budget.try_spend()

    assert not refused.allowed
    assert refused.retry_after_s == 30  # 60 tokens at 2 a second


def test_only_the_first_refusal_of_an_exhaustion_period_is_marked_for_reporting() -> None:
    ticker = Ticker()
    budget = UpstreamBudget(capacity=1, refill_per_second=1.0, clock=ticker)
    budget.try_spend()

    first, second, third = budget.try_spend(), budget.try_spend(), budget.try_spend()
    assert (first.first_in_period, second.first_in_period, third.first_in_period) == (True, False, False)

    ticker.now += 5.0
    assert budget.try_spend().allowed  # budget came back: the period is over
    assert budget.try_spend().first_in_period  # a new period reports once again


def test_bad_budget_numbers_are_refused_at_construction() -> None:
    with pytest.raises(ValueError, match="positive"):
        UpstreamBudget(capacity=0, refill_per_second=1.0)
    with pytest.raises(ValueError, match="positive"):
        UpstreamBudget(capacity=1, refill_per_second=0.0)


def test_settings_read_the_budget_from_the_environment_with_safe_defaults() -> None:
    base = {"USOOL_UPSTREAM": "mock"}
    default = Settings.from_env(base)
    assert default.upstream_budget_burst > 0
    assert default.upstream_budget_per_minute > 0

    tuned = Settings.from_env({**base, "UPSTREAM_BUDGET_BURST": "50", "UPSTREAM_BUDGET_PER_MINUTE": "120"})
    assert (tuned.upstream_budget_burst, tuned.upstream_budget_per_minute) == (50, 120.0)


@pytest.mark.parametrize("bad", ["0", "-1", "abc"])
def test_settings_refuse_a_bad_budget_without_echoing_it(bad: str) -> None:
    from app.settings import ConfigError

    with pytest.raises(ConfigError, match=r"^UPSTREAM_BUDGET_BURST must be a positive number\.$"):
        Settings.from_env({"USOOL_UPSTREAM": "mock", "UPSTREAM_BUDGET_BURST": bad})


@pytest.mark.anyio
async def test_a_refused_call_never_reaches_the_upstream_and_says_how_long_to_wait() -> None:
    ticker = Ticker()
    budget = UpstreamBudget(capacity=2, refill_per_second=1.0, clock=ticker, retry_tokens=2)
    calls = 0

    def answer(request: httpx.Request) -> httpx.Response:
        nonlocal calls
        calls += 1
        return httpx.Response(200, json=synthetic.prayer_time(dt.date.fromisoformat(request.url.params["date"]), 1))

    with respx.mock(base_url=UPSTREAM_BASE) as mock:
        mock.get(PRAYER_PATH).mock(side_effect=answer)
        async with httpx.AsyncClient(base_url=UPSTREAM_BASE) as http:
            client = IslamicApiClient(http, SecretStr(TEST_KEY), budget=budget)
            await client.prayer_time(lat=43.65, lon=-79.38, date=NOW.date(), method=2, school=1)
            await client.prayer_time(lat=43.65, lon=-79.38, date=NOW.date(), method=2, school=1)
            with pytest.raises(UpstreamBudgetExhaustedError) as caught:
                await client.prayer_time(lat=43.65, lon=-79.38, date=NOW.date(), method=2, school=1)

    assert calls == 2
    assert caught.value.kind is UpstreamFailure.BUDGET_EXHAUSTED
    assert caught.value.retry_after_s == 2
    assert isinstance(caught.value, UpstreamError)
    assert TEST_KEY not in str(caught.value)


@pytest.mark.anyio
async def test_a_burst_for_many_new_areas_cannot_exceed_the_budget() -> None:
    ticker = Ticker()
    budget = UpstreamBudget(capacity=40, refill_per_second=0.5, clock=ticker)
    calls = 0

    def answer(request: httpx.Request) -> httpx.Response:
        nonlocal calls
        calls += 1
        return httpx.Response(200, json=synthetic.prayer_time(dt.date.fromisoformat(request.url.params["date"]), 1))

    refused = 0
    with respx.mock(base_url=UPSTREAM_BASE) as mock:
        mock.get(PRAYER_PATH).mock(side_effect=answer)
        async with httpx.AsyncClient(base_url=UPSTREAM_BASE) as http:
            client = IslamicApiClient(http, SecretStr(TEST_KEY), budget=budget)

            async def one(index: int) -> None:
                nonlocal refused
                try:
                    await client.prayer_time(
                        lat=round(-60 + index / 100, 2), lon=-79.38, date=NOW.date(), method=2, school=1
                    )
                except UpstreamBudgetExhaustedError:
                    refused += 1

            await asyncio.gather(*(one(i) for i in range(500)))

    assert calls == 40
    assert refused == 460


@pytest.mark.anyio
async def test_the_concurrency_cap_still_holds_alongside_the_budget() -> None:
    budget = UpstreamBudget(capacity=1000, refill_per_second=1.0)
    in_flight = 0
    peak = 0

    async def slow(request: httpx.Request) -> httpx.Response:
        nonlocal in_flight, peak
        in_flight += 1
        peak = max(peak, in_flight)
        await asyncio.sleep(0.01)
        in_flight -= 1
        return httpx.Response(200, json=synthetic.prayer_time(dt.date.fromisoformat(request.url.params["date"]), 1))

    with respx.mock(base_url=UPSTREAM_BASE) as mock:
        mock.get(PRAYER_PATH).mock(side_effect=slow)
        async with httpx.AsyncClient(base_url=UPSTREAM_BASE) as http:
            client = IslamicApiClient(http, SecretStr(TEST_KEY), max_concurrent=3, budget=budget)
            await asyncio.gather(
                *(client.prayer_time(lat=43.65, lon=-79.38, date=NOW.date(), method=2, school=1) for _ in range(30))
            )

    assert peak <= 3


def _app(budget: UpstreamBudget, store: MemoryStore, clock: FakeClock, http: httpx.AsyncClient) -> TestClient:
    upstream = IslamicApiClient(http, SecretStr(TEST_KEY), budget=budget)
    return TestClient(create_app(live_settings(), store=store, upstream=upstream, clock=clock))


def test_exhausted_with_a_cache_hit_the_answer_is_served_and_the_upstream_is_not_called(
    store: MemoryStore, upstream: respx.MockRouter, clock: FakeClock
) -> None:
    ticker = Ticker()
    budget = UpstreamBudget(capacity=3, refill_per_second=0.01, clock=ticker)
    route = serve_prayer_times(upstream)
    http = httpx.AsyncClient(base_url=UPSTREAM_BASE)
    with _app(budget, store, clock, http) as api:
        warm = api.get("/prayer-times", params=PARAMS)
        assert warm.status_code == 200
        assert route.call_count == 3  # the whole budget

        again = api.get("/prayer-times", params=PARAMS)

        assert again.status_code == 200
        assert again.json() == warm.json()
        assert route.call_count == 3


def test_exhausted_with_a_cache_miss_is_503_with_retry_after_and_nothing_cached(
    store: MemoryStore, upstream: respx.MockRouter, clock: FakeClock
) -> None:
    ticker = Ticker()
    budget = UpstreamBudget(capacity=3, refill_per_second=0.5, clock=ticker, retry_tokens=3)
    route = serve_prayer_times(upstream)
    http = httpx.AsyncClient(base_url=UPSTREAM_BASE)
    with _app(budget, store, clock, http) as api:
        response = api.get("/prayer-times", params={**PARAMS, "days": "4"})  # 4 dates, 3 tokens: the fourth is refused

        assert response.status_code == 503
        assert response.json() == {"detail": "Temporarily unavailable. Try again shortly."}
        assert response.headers["Retry-After"] == "6"  # 3 tokens at half a token a second
        assert TEST_KEY not in response.text

        ticker.now += 1000.0  # budget is back and nothing partial was cached: the next request is a full miss
        route.reset()
        retry = api.get("/prayer-times", params=PARAMS)
        assert retry.status_code == 200
        assert route.call_count == 3


def test_fasting_and_nisab_misses_are_503_when_exhausted(
    store: MemoryStore, upstream: respx.MockRouter, clock: FakeClock
) -> None:
    budget = UpstreamBudget(capacity=1, refill_per_second=0.01, clock=Ticker())
    upstream.get(FASTING_PATH).mock(return_value=httpx.Response(200, json=synthetic.fasting(NOW.date())))
    upstream.get(NISAB_PATH).mock(return_value=httpx.Response(200, json=synthetic.nisab("cad")))
    http = httpx.AsyncClient(base_url=UPSTREAM_BASE)
    with _app(budget, store, clock, http) as api:
        assert api.get("/fasting", params={"lat": "43.65", "lon": "-79.38", "method": "2"}).status_code == 200

        refused = api.get("/nisab", params={"currency": "CAD"})

        assert refused.status_code == 503
        assert "Retry-After" in refused.headers


def test_a_refusal_logs_no_key_and_no_coordinates_and_sentry_hears_once_per_period(
    store: MemoryStore,
    upstream: respx.MockRouter,
    clock: FakeClock,
    caplog: pytest.LogCaptureFixture,
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    captured: list[BaseException] = []
    monkeypatch.setattr("app.main.sentry_sdk.capture_exception", lambda error=None, **_: captured.append(error))
    ticker = Ticker()
    budget = UpstreamBudget(capacity=1, refill_per_second=0.01, clock=ticker)
    upstream.get(NISAB_PATH).mock(return_value=httpx.Response(200, json=synthetic.nisab("cad")))
    serve_prayer_times(upstream)
    http = httpx.AsyncClient(base_url=UPSTREAM_BASE)
    with _app(budget, store, clock, http) as api, caplog.at_level(logging.DEBUG):
        api.get("/nisab", params={"currency": "CAD"})  # spends the one token
        for index in range(5):
            response = api.get("/prayer-times", params={**PARAMS, "lat": f"43.6{index}", "days": "1"})
            assert response.status_code == 503

    assert len(captured) == 1
    text = "\n".join(record.getMessage() for record in caplog.records)
    assert TEST_KEY not in text
    assert "43.6" not in text
    assert "-79.38" not in text


def test_the_health_probe_neither_spends_budget_nor_is_starved_by_it(
    store: MemoryStore, upstream: respx.MockRouter, clock: FakeClock
) -> None:
    ticker = Ticker()
    budget = UpstreamBudget(capacity=2, refill_per_second=0.01, clock=ticker)
    route = serve_prayer_times(upstream)
    http = httpx.AsyncClient(base_url=UPSTREAM_BASE)
    with _app(budget, store, clock, http) as api:
        for _ in range(2):  # users drain the budget
            api.get("/prayer-times", params={**PARAMS, "days": "1", "lat": f"43.{_}0"})
        users_calls = route.call_count
        assert users_calls == 2

        health = api.get("/health/upstream")  # still answers, because it does not need budget

        assert health.status_code == 200
        assert route.call_count == users_calls + 1

        clock.advance(minutes=20)
        ticker.now += 0.0
        assert api.get("/health/upstream").status_code == 200  # a recheck costs the users nothing
        assert budget.try_spend().allowed is False  # the probe left the users' budget exactly as it was


def test_the_default_budget_comfortably_serves_cold_requests_and_stays_far_below_the_stream() -> None:
    settings = Settings.from_env({"USOOL_UPSTREAM": "mock"})
    cold_request = 60  # 30 dates for each of two schools
    assert settings.upstream_budget_burst >= 5 * cold_request
    assert settings.upstream_budget_burst < 3000
    assert settings.upstream_budget_per_minute >= cold_request
