"""Test helpers: respx handlers that answer like the upstream, from synthetic payloads."""

import datetime as dt

import httpx
import respx

from mock_upstream import synthetic

PRAYER_PATH = "/api/v1/prayer-time/"
FASTING_PATH = "/api/v1/fasting/"
NISAB_PATH = "/api/v1/zakat-nisab/"


def serve_prayer_times(upstream: respx.MockRouter) -> respx.Route:
    def answer(request: httpx.Request) -> httpx.Response:
        params = request.url.params
        return httpx.Response(
            200, json=synthetic.prayer_time(dt.date.fromisoformat(params["date"]), int(params["school"]))
        )

    return upstream.get(PRAYER_PATH).mock(side_effect=answer)


def serve_fasting(upstream: respx.MockRouter) -> respx.Route:
    def answer(request: httpx.Request) -> httpx.Response:
        return httpx.Response(200, json=synthetic.fasting(dt.date.fromisoformat(request.url.params["date"])))

    return upstream.get(FASTING_PATH).mock(side_effect=answer)


def serve_nisab(upstream: respx.MockRouter) -> respx.Route:
    def answer(request: httpx.Request) -> httpx.Response:
        currency = request.url.params["currency"]
        if currency not in synthetic.SYNTHETIC_CURRENCIES:
            return httpx.Response(400, json=synthetic.error(400, "Unsupported currency"))
        return httpx.Response(200, json=synthetic.nisab(currency))

    return upstream.get(NISAB_PATH).mock(side_effect=answer)
