import json
from pathlib import Path

import pytest
from fastapi.testclient import TestClient

from app.export_openapi import OPENAPI_PATH, render_openapi

GOOD_REPORT = {
    "lessonId": "1.3",
    "blockId": "b7",
    "contentVersion": "2026.12.1",
    "message": "Typo in the second paragraph.",
    "appVersion": "1.0.0",
}


def test_committed_openapi_matches_the_app() -> None:
    assert Path(OPENAPI_PATH).read_text() == render_openapi()


def test_export_is_deterministic() -> None:
    assert render_openapi() == render_openapi()


def test_every_prd_route_is_in_the_contract() -> None:
    paths = json.loads(render_openapi())["paths"]
    assert set(paths) == {
        "/health",
        "/prayer-times",
        "/fasting",
        "/nisab",
        "/directory",
        "/report-content",
        "/config",
    }


@pytest.mark.parametrize(
    "params",
    [
        {"lat": "43.651", "lon": "-79.38"},
        {"lat": "43.65", "lon": "-79.383"},
        {"lat": "91", "lon": "0"},
        {"lat": "0", "lon": "181"},
        {"lat": "43.65", "lon": "-79.38", "days": "0"},
        {"lat": "43.65", "lon": "-79.38", "days": "31"},
        {"lat": "43.65", "lon": "-79.38", "school": "3"},
        {"lat": "43.65", "lon": "-79.38", "method": "999"},
        {"lat": "43.65", "lon": "-79.38", "from": "not-a-date"},
        {"lat": "43.65", "lon": "-79.38", "extra": "x"},
        {"lon": "-79.38"},
    ],
)
def test_prayer_times_rejects_invalid_input(client: TestClient, params: dict[str, str]) -> None:
    assert client.get("/prayer-times", params=params).status_code == 422


def test_prayer_times_valid_input_reaches_the_501_stub(client: TestClient) -> None:
    response = client.get(
        "/prayer-times",
        params={"lat": "43.65", "lon": "-79.38", "from": "2026-11-29", "days": "7", "method": "2", "school": "2"},
    )
    assert response.status_code == 501


def test_prayer_times_defaults_are_optional(client: TestClient) -> None:
    assert client.get("/prayer-times", params={"lat": "43.65", "lon": "-79.38"}).status_code == 501


def test_directory_accepts_no_location(client: TestClient) -> None:
    assert client.get("/directory").status_code == 501
    assert client.get("/directory", params={"lat": "43.65", "lon": "-79.38"}).status_code == 422


def test_fasting_validates_location(client: TestClient) -> None:
    assert client.get("/fasting", params={"lat": "43.651", "lon": "0"}).status_code == 422
    assert client.get("/fasting", params={"lat": "43.65", "lon": "-79.38"}).status_code == 501


def test_nisab_validates_currency(client: TestClient) -> None:
    assert client.get("/nisab", params={"currency": "cad"}).status_code == 422
    assert client.get("/nisab", params={"currency": "CAD"}).status_code == 501
    assert client.get("/nisab").status_code == 422


def test_config_takes_no_parameters(client: TestClient) -> None:
    assert client.get("/config").status_code == 501
    assert client.get("/config", params={"x": "1"}).status_code == 422


def test_report_content_accepts_exact_body(client: TestClient) -> None:
    assert client.post("/report-content", json=GOOD_REPORT).status_code == 501


@pytest.mark.parametrize(
    "mutation",
    [
        {"message": "x" * 1001},
        {"message": ""},
        {"userId": "someone"},
        {"ip": "203.0.113.9"},
        {"lessonId": None},
    ],
)
def test_report_content_rejects_bad_bodies(client: TestClient, mutation: dict[str, object]) -> None:
    assert client.post("/report-content", json={**GOOD_REPORT, **mutation}).status_code == 422


def test_report_content_requires_every_field(client: TestClient) -> None:
    for field in GOOD_REPORT:
        body = {k: v for k, v in GOOD_REPORT.items() if k != field}
        assert client.post("/report-content", json=body).status_code == 422


def test_report_content_accepts_1000_chars(client: TestClient) -> None:
    assert client.post("/report-content", json={**GOOD_REPORT, "message": "x" * 1000}).status_code == 501
