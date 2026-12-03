import logging

import pytest
from fastapi.testclient import TestClient

from app.logging_config import ScrubAccessLogFilter


def test_request_with_query_string_is_logged_without_it(
    client: TestClient, caplog: pytest.LogCaptureFixture
) -> None:
    with caplog.at_level(logging.DEBUG):
        client.get("/prayer-times", params={"lat": "43.65", "lon": "-79.38"})

    # The test client (httpx) logs its own outgoing request; only the server's records matter here.
    server_log = "\n".join(r.getMessage() for r in caplog.records if not r.name.startswith(("httpx", "httpcore")))
    assert "/prayer-times" in server_log
    assert "43.65" not in server_log
    assert "79.38" not in server_log
    assert "lat=" not in server_log


def test_uvicorn_access_records_lose_query_and_client_address() -> None:
    record = logging.LogRecord(
        name="uvicorn.access",
        level=logging.INFO,
        pathname=__file__,
        lineno=1,
        msg='%s - "%s %s HTTP/%s" %d',
        args=("203.0.113.9:51234", "GET", "/prayer-times?lat=43.65&lon=-79.38", "1.1", 200),
        exc_info=None,
    )

    assert ScrubAccessLogFilter().filter(record) is True

    rendered = record.getMessage()
    assert "43.65" not in rendered
    assert "203.0.113.9" not in rendered
    assert "/prayer-times" in rendered
    assert "200" in rendered


def test_filter_leaves_unexpected_records_alone() -> None:
    record = logging.LogRecord("uvicorn.access", logging.INFO, __file__, 1, "plain message", None, None)

    assert ScrubAccessLogFilter().filter(record) is True
    assert record.getMessage() == "plain message"
