"""Defects found by the second G1 privacy gate (code-reviewer, 3 Dec 2026). Each test stays red until its owner
fixes it."""

import datetime as dt
import re
from pathlib import Path

import httpx
import pytest
import respx
from pydantic import SecretStr

from app.upstream.client import IslamicApiClient
from app.upstream.errors import UpstreamError
from mock_upstream import synthetic
from tests.conftest import NOW, TEST_KEY, UPSTREAM_BASE

STREAM = 3000
REPO = Path(__file__).resolve().parents[2]
KEY_ON_THE_COMMAND_LINE = re.compile(r"ISLAMICAPI_KEY=\S")


@pytest.mark.anyio
async def test_sp_6_upstream_call_volume_is_bounded_not_only_its_concurrency() -> None:
    """SP-6: the first gate asked for a process-wide upstream call *budget* (threat model, B1 to B2, the D row on
    quota and cost). The fix round added `MAX_CONCURRENT_UPSTREAM_CALLS = 8`, a semaphore: it bounds how many calls
    are in flight, not how many are made. A steady stream of cache misses (a new area per request is enough: 30
    upstream calls each, 60 requests a minute per address) still reaches islamicapi.com at about 8 calls per
    round trip, for as long as the stream lasts, and can spend the whole quota.

    Expected: once a process-wide budget for the period is spent, a further miss fails as an `UpstreamError`
    (which the routes already turn into 502 or 503 with `Retry-After`) without calling the upstream. The size of
    the budget is Josh's decision with the islamicapi.com plan (H-07); any budget below this stream passes.
    """
    route_calls = 0

    def answer(request: httpx.Request) -> httpx.Response:
        nonlocal route_calls
        route_calls += 1
        return httpx.Response(200, json=synthetic.prayer_time(dt.date.fromisoformat(request.url.params["date"]), 1))

    refused = 0
    with respx.mock(base_url=UPSTREAM_BASE) as mock:
        mock.get("/api/v1/prayer-time/").mock(side_effect=answer)
        async with httpx.AsyncClient(base_url=UPSTREAM_BASE) as http:
            client = IslamicApiClient(http, SecretStr(TEST_KEY))
            for index in range(STREAM):
                # A different area every call, as a cache-busting caller would send.
                lat = round(-60 + (index % 12000) / 100, 2)
                try:
                    await client.prayer_time(lat=lat, lon=-79.38, date=NOW.date(), method=2, school=1)
                except UpstreamError:
                    refused += 1

    assert route_calls < STREAM, "every one of the calls reached the upstream: there is no budget"
    assert refused == STREAM - route_calls


def test_api_6_the_recorder_command_josh_is_given_keeps_the_key_out_of_shell_history() -> None:
    """API-6 (no key in logs, extended to the operator's shell): the first gate asked for recorder instructions that
    keep the key out of shell history. The fix round changed the fixture README and the recorder's docstring, and
    its test reads only those two. H-08 in `docs/HUMAN-PENDING.md`, the instruction Josh will actually follow,
    still says `ISLAMICAPI_KEY=<your key> uv run ...`, which zsh saves to `~/.zsh_history` with the key in it.

    Expected: no document that tells someone how to run the recorder puts a value after `ISLAMICAPI_KEY=`; each one
    reads the key with `read -rs` instead.
    """
    docs = [REPO / "docs" / "HUMAN-PENDING.md", REPO / "api" / "tests" / "fixtures" / "islamicapi" / "README.md"]
    offending: list[str] = []
    for doc in docs:
        for number, line in enumerate(doc.read_text(encoding="utf-8").splitlines(), start=1):
            if "tests.fixtures.record" in line and KEY_ON_THE_COMMAND_LINE.search(line):
                offending.append(f"{doc.relative_to(REPO)}:{number}")
    assert offending == [], f"the key would be typed on the command line at {offending}"
