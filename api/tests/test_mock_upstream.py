"""The fake islamicapi.com: recorded JSON when present, clearly labelled synthetic payloads otherwise."""

import json
from pathlib import Path

import pytest
from fastapi.testclient import TestClient
from pydantic import BaseModel

from app.upstream.models import (
    AsmaUlHusnaResponse,
    DuaListResponse,
    DuaOneResponse,
    FastingResponse,
    NisabResponse,
    PrayerTimeResponse,
)
from mock_upstream.fixtures import fixture_filename
from mock_upstream.main import app as default_mock_app
from mock_upstream.main import create_mock_app

PRAYER = {"lat": "43.65", "lon": "-79.38", "date": "2026-11-29", "method": "2", "school": "1", "api_key": "k"}


@pytest.fixture
def synthetic_only(tmp_path: Path) -> TestClient:
    return TestClient(create_mock_app(tmp_path))


def test_without_recordings_it_serves_labelled_synthetic_payloads(synthetic_only: TestClient) -> None:
    response = synthetic_only.get("/api/v1/prayer-time/", params=PRAYER)

    assert response.status_code == 200
    assert response.headers["X-Usool-Mock"] == "synthetic"
    assert "NOT A RECORDING" in response.json()["_mock"]
    parsed = PrayerTimeResponse.model_validate(response.json())
    assert str(parsed.data.date.gregorian.date) == "2026-11-29"


def test_school_two_changes_only_asr(synthetic_only: TestClient) -> None:
    standard = synthetic_only.get("/api/v1/prayer-time/", params=PRAYER).json()["data"]["times"]
    hanafi = synthetic_only.get("/api/v1/prayer-time/", params={**PRAYER, "school": "2"}).json()["data"]["times"]

    assert {k for k in standard if standard[k] != hanafi[k]} == {"Asr"}


def test_every_synthetic_endpoint_matches_its_model(synthetic_only: TestClient) -> None:
    key = {"api_key": "k"}
    checks: list[tuple[str, dict[str, str], type[BaseModel]]] = [
        ("/api/v1/fasting/", {**key, "lat": "43.65", "lon": "-79.38", "date": "2026-11-29"}, FastingResponse),
        ("/api/v1/zakat-nisab/", {**key, "standard": "common", "currency": "cad", "unit": "g"}, NisabResponse),
        ("/api/v1/asma-ul-husna/", {**key, "language": "en"}, AsmaUlHusnaResponse),
        ("/api/v1/dua/", {**key, "type": "translation", "lang": "en"}, DuaListResponse),
        ("/api/v1/dua/", {**key, "type": "translation", "lang": "en", "dua_id": "170"}, DuaOneResponse),
    ]
    for path, params, model in checks:
        response = synthetic_only.get(path, params=params)
        assert response.status_code == 200, path
        model.model_validate(response.json())


def test_a_recording_wins_over_synthetic(tmp_path: Path) -> None:
    params = {k: v for k, v in PRAYER.items() if k != "api_key"}
    body = {"code": 200, "status": "success", "data": "RECORDED-STAND-IN-FOR-THIS-TEST"}
    wrapper = {"request": {"path": "/api/v1/prayer-time/", "params": params}, "response": body}
    (tmp_path / fixture_filename("/api/v1/prayer-time/", params)).write_text(json.dumps(wrapper))

    response = TestClient(create_mock_app(tmp_path)).get("/api/v1/prayer-time/", params=PRAYER)

    assert response.headers["X-Usool-Mock"] == "recorded"
    assert response.json() == body


def test_a_missing_key_is_refused_like_the_real_service(synthetic_only: TestClient) -> None:
    response = synthetic_only.get("/api/v1/prayer-time/", params={k: v for k, v in PRAYER.items() if k != "api_key"})
    assert response.status_code == 401
    assert response.json()["status"] == "error"


def test_the_mock_never_echoes_the_key(synthetic_only: TestClient) -> None:
    response = synthetic_only.get("/api/v1/prayer-time/", params={**PRAYER, "api_key": "SECRET-SENTINEL"})
    assert "SECRET-SENTINEL" not in response.text
    assert "SECRET-SENTINEL" not in str(response.headers)


def test_unknown_currency_and_bad_date_are_400(synthetic_only: TestClient) -> None:
    nisab = synthetic_only.get(
        "/api/v1/zakat-nisab/", params={"api_key": "k", "standard": "common", "currency": "zzz", "unit": "g"}
    )
    prayer = synthetic_only.get("/api/v1/prayer-time/", params={**PRAYER, "date": "tomorrow"})
    assert nisab.status_code == 400
    assert prayer.status_code == 400


def test_fixture_filename_ignores_the_key_and_the_order_of_parameters() -> None:
    a = fixture_filename("/api/v1/prayer-time/", {"lat": "43.65", "api_key": "one", "lon": "-79.38"})
    b = fixture_filename("/api/v1/prayer-time/", {"lon": "-79.38", "lat": "43.65", "api_key": "two"})
    assert a == b
    assert "one" not in a
    assert "/" not in a
    assert a.endswith(".json")


def test_the_default_mock_reads_the_committed_fixture_directory() -> None:
    """With the repo's fixtures present (or absent) the mock still answers; this is the `make api` path."""
    assert TestClient(default_mock_app).get("/api/v1/prayer-time/", params=PRAYER).status_code == 200
