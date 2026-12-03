"""GET /directory (API-9), GET /config, POST /report-content (API-7)."""

import datetime as dt
import json
from collections.abc import Iterator
from typing import Any

import pytest
from fastapi.testclient import TestClient

from app.db.memory import MemoryStore
from app.db.store import StoreUnavailableError
from app.main import create_app
from app.routers.directory import twelve_months_before
from app.sanitize import strip_markup
from app.schemas.config import ConfigResponse
from app.schemas.directory import DirectoryResponse
from tests.conftest import NOW, mock_settings

TODAY = NOW.date()  # 2026-11-29

GOOD_REPORT = {
    "lessonId": "1.3",
    "blockId": "b7",
    "contentVersion": "2026.12.1",
    "message": "Typo in the second paragraph.",
    "appVersion": "1.0.0",
}


def partner(slug: str, verified: dt.date, *, active: bool = True, **extra: Any) -> dict[str, Any]:
    """A test row shaped like partner_orgs. Names are obvious placeholders."""
    return {
        "id": f"00000000-0000-0000-0000-{abs(hash(slug)) % 10**12:012d}",
        "slug": slug,
        "name": f"TEST-ORG {slug}",
        "type": "masjid",
        "city": "TEST-CITY",
        "lat": 43.65,
        "lon": -79.38,
        "jumuah": {"time": "13:30"},
        "new_muslim_circle": None,
        "contact_url": None,
        "schools": ["hanafi"],
        "verified_at": verified,
        "active": active,
        **extra,
    }


@pytest.fixture
def directory_client() -> Iterator[tuple[TestClient, MemoryStore]]:
    store = MemoryStore(
        partners=[
            partner("fresh", dt.date(2026, 11, 1)),
            partner("edge-in", dt.date(2025, 11, 29)),
            partner("edge-out", dt.date(2025, 11, 28)),
            partner("stale", dt.date(2024, 1, 1)),
            partner("inactive", dt.date(2026, 11, 1), active=False),
        ]
    )
    with TestClient(create_app(mock_settings(), store=store, clock=lambda: NOW)) as test_client:
        yield test_client, store


def test_api_9_directory_returns_only_active_partners_verified_within_twelve_months(
    directory_client: tuple[TestClient, MemoryStore],
) -> None:
    """API-9"""
    client, _ = directory_client

    response = client.get("/directory")

    assert response.status_code == 200
    body = DirectoryResponse.model_validate(response.json())
    assert sorted(p.slug for p in body.partners) == ["edge-in", "fresh"]
    first = response.json()["partners"][0]
    assert {"verifiedAt", "contactUrl", "newMuslimCircle"} <= set(first)


@pytest.mark.parametrize("param", ["lat", "lon", "near", "radius", "city", "location", "q"])
def test_api_9_no_request_parameter_accepts_a_location(
    directory_client: tuple[TestClient, MemoryStore], param: str
) -> None:
    """API-9"""
    client, _ = directory_client
    assert client.get("/directory", params={param: "43.65"}).status_code == 422


def test_api_9_the_contract_declares_no_directory_parameters() -> None:
    """API-9"""
    spec = create_app().openapi()
    operation = spec["paths"]["/directory"]["get"]
    assert operation.get("parameters", []) == []


def test_twelve_months_before_handles_leap_day() -> None:
    assert twelve_months_before(dt.date(2026, 11, 29)) == dt.date(2025, 11, 29)
    assert twelve_months_before(dt.date(2028, 2, 29)) == dt.date(2027, 2, 28)


def test_a_partner_row_we_cannot_read_is_skipped_not_guessed() -> None:
    store = MemoryStore(
        partners=[partner("good", dt.date(2026, 11, 1)), partner("bad", dt.date(2026, 11, 1), type="x")]
    )
    with TestClient(create_app(mock_settings(), store=store, clock=lambda: NOW)) as client:
        assert [p["slug"] for p in client.get("/directory").json()["partners"]] == ["good"]


def test_config_returns_the_three_documented_values() -> None:
    store = MemoryStore(
        config={"min_supported_version": "1.2.0", "content_version": "2026.12.1", "kill_switches": {"zakat": False}}
    )
    with TestClient(create_app(mock_settings(), store=store)) as client:
        response = client.get("/config")

    assert response.status_code == 200
    assert ConfigResponse.model_validate(response.json()).kill_switches == {"zakat": False}
    assert response.json() == {
        "minSupportedVersion": "1.2.0",
        "contentVersion": "2026.12.1",
        "killSwitches": {"zakat": False},
    }


@pytest.mark.parametrize(
    "config",
    [
        {},
        {"min_supported_version": "1.0.0", "content_version": "x"},
        {"min_supported_version": 1, "content_version": "x", "kill_switches": {}},
        {"min_supported_version": "1.0.0", "content_version": "x", "kill_switches": {"a": "yes"}},
    ],
)
def test_config_that_is_missing_or_malformed_is_503_never_a_guess(config: dict[str, Any]) -> None:
    with TestClient(create_app(mock_settings(), store=MemoryStore(config=config))) as client:
        response = client.get("/config")

    assert response.status_code == 503
    assert response.headers["Retry-After"] == "60"


async def _broken(*_args: object, **_kwargs: object) -> None:
    raise StoreUnavailableError


def test_a_database_outage_is_503_on_every_database_route(monkeypatch: pytest.MonkeyPatch) -> None:
    store = MemoryStore()
    for name in ("list_active_partners", "get_config", "add_report"):
        monkeypatch.setattr(store, name, _broken)
    with TestClient(create_app(mock_settings(), store=store)) as client:
        statuses = [
            client.get("/directory").status_code,
            client.get("/config").status_code,
            client.post("/report-content", json=GOOD_REPORT).status_code,
        ]

    assert statuses == [503, 503, 503]


@pytest.fixture
def reports() -> Iterator[tuple[TestClient, MemoryStore]]:
    store = MemoryStore()
    with TestClient(create_app(mock_settings(), store=store)) as client:
        yield client, store


def test_report_content_is_202_and_stores_exactly_the_five_fields(reports: tuple[TestClient, MemoryStore]) -> None:
    client, store = reports

    response = client.post("/report-content", json=GOOD_REPORT, headers={"X-Forwarded-For": "203.0.113.9"})

    assert response.status_code == 202
    assert response.json() == {"status": "received"}
    assert store.reports == [
        {
            "lesson_id": "1.3",
            "block_id": "b7",
            "content_version": "2026.12.1",
            "message": "Typo in the second paragraph.",
            "app_version": "1.0.0",
        }
    ]
    assert "203.0.113.9" not in json.dumps(store.reports)
    assert "testclient" not in json.dumps(store.reports)


def test_api_7_more_than_1000_characters_is_rejected(reports: tuple[TestClient, MemoryStore]) -> None:
    """API-7"""
    client, store = reports

    assert client.post("/report-content", json={**GOOD_REPORT, "message": "x" * 1001}).status_code == 422
    assert client.post("/report-content", json={**GOOD_REPORT, "message": "x" * 1000}).status_code == 202
    assert len(store.reports) == 1


def test_api_7_a_body_over_8_kb_is_rejected_before_it_is_read(reports: tuple[TestClient, MemoryStore]) -> None:
    """API-7"""
    client, store = reports
    body = json.dumps({**GOOD_REPORT, "blockId": "b" * 9000})

    response = client.post("/report-content", content=body, headers={"Content-Type": "application/json"})

    assert response.status_code == 413
    assert store.reports == []


def test_api_7_a_streamed_body_over_8_kb_is_rejected_too(reports: tuple[TestClient, MemoryStore]) -> None:
    """API-7: no Content-Length to trust, so the bytes are counted as they arrive."""
    client, store = reports

    def chunks() -> Iterator[bytes]:
        yield b'{"message": "'
        for _ in range(20):
            yield b"x" * 1000

    response = client.post("/report-content", content=chunks(), headers={"Content-Type": "application/json"})

    assert response.status_code == 413
    assert store.reports == []


def test_a_body_just_under_8_kb_is_accepted(reports: tuple[TestClient, MemoryStore]) -> None:
    client, _ = reports
    padding = {"message": "x" * 1000, "blockId": "b" * 64, "lessonId": "1" * 32, "appVersion": "v" * 32}
    body = json.dumps({**GOOD_REPORT, **padding})
    assert len(body) < 8192

    assert client.post("/report-content", content=body, headers={"Content-Type": "application/json"}).status_code == 202


def test_a_bad_content_length_is_400(reports: tuple[TestClient, MemoryStore]) -> None:
    client, _ = reports
    response = client.post(
        "/report-content", content=b"{}", headers={"Content-Type": "application/json", "Content-Length": "abc"}
    )
    assert response.status_code in {400, 422}


def test_api_7_html_is_stripped_before_it_is_stored(reports: tuple[TestClient, MemoryStore]) -> None:
    """API-7"""
    client, store = reports
    message = '<b>Typo</b> in <a href="https://x.invalid" onclick="steal()">the text</a><script>alert(1)</script>.'

    assert client.post("/report-content", json={**GOOD_REPORT, "message": message}).status_code == 202

    assert store.reports[0]["message"] == "Typo in the text."


@pytest.mark.parametrize(
    ("raw", "expected"),
    [
        ("plain text", "plain text"),
        ("line one<br>line two", "line one\nline two"),
        ("<p>one</p><p>two</p>", "one\n\ntwo"),
        ("<style>p{color:red}</style>kept", "kept"),
        ("<!-- hidden -->shown", "shown"),
        ("&lt;script&gt;alert(1)&lt;/script&gt;", "scriptalert(1)/script"),
        ("a &amp; b", "a & b"),
        ("unfinished <b", "unfinished"),
        ("2 < 3 and 4 > 1", "2  3 and 4  1"),
        ("nul\x00byte and\x07bell", "nulbyte andbell"),
        ("tab\there\nnewline", "tab\there\nnewline"),
    ],
)
def test_strip_markup(raw: str, expected: str) -> None:
    result = strip_markup(raw)
    assert "<" not in result
    assert ">" not in result
    assert result == expected.strip()


def test_a_message_that_is_only_markup_is_422(reports: tuple[TestClient, MemoryStore]) -> None:
    client, store = reports
    response = client.post("/report-content", json={**GOOD_REPORT, "message": "<script>x()</script>"})
    assert response.status_code == 422
    assert store.reports == []


def test_report_content_is_limited_to_five_a_minute_per_ip(reports: tuple[TestClient, MemoryStore]) -> None:
    client, store = reports

    statuses = [client.post("/report-content", json=GOOD_REPORT).status_code for _ in range(6)]

    assert statuses == [202] * 5 + [429]
    assert len(store.reports) == 5
