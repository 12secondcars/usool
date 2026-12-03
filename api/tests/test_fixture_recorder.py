"""The recorder is written and tested here but never run against the network by an agent (H-08: Josh runs it)."""

import datetime as dt
import json
from pathlib import Path

import httpx
import pytest
import respx

from mock_upstream import synthetic
from mock_upstream.fixtures import fixture_filename
from tests.fixtures import record
from tests.fixtures.guard import find_leaks

KEY = "RECORDER-TEST-KEY-0123456789abcdef"
HOST = "https://islamicapi.com"


def test_plan_covers_the_qa_city_date_method_and_school_set() -> None:
    plan = record.build_plan()
    prayer = [r for r in plan if r.path == "/api/v1/prayer-time/"]
    fields = ("lat", "lon", "date", "method", "school")
    keys = {tuple(r.params[f] for f in fields) for r in prayer}

    assert len(record.CITIES) == 21
    for city in record.CITIES.values():
        assert any(k[:2] == city.coordinates for k in keys)
    toronto = ("43.65", "-79.38")
    for date in ("2026-11-29", "2027-03-21", "2027-06-21", "2027-12-21", "2027-02-20", "2027-03-14", "2027-11-07"):
        for school in ("1", "2"):
            assert (*toronto, date, "2", school) in keys
    assert ("51.51", "-0.13", "2027-03-28", "3", "1") in keys
    assert ("51.51", "-0.13", "2027-10-31", "3", "2") in keys
    assert not any(k[0] == "-33.87" and k[2] == "2027-03-14" for k in keys), "DST dates only for NA and Europe"
    assert all(len(r.params["lat"].split(".")[1]) == 2 for r in prayer), "coordinates are 2 dp, like production"


def test_plan_covers_fasting_nisab_asma_and_dua() -> None:
    paths = {(r.path, tuple(sorted(r.params.items()))) for r in record.build_plan()}
    paths_only = {p for p, _ in paths}

    assert {"/api/v1/fasting/", "/api/v1/zakat-nisab/", "/api/v1/asma-ul-husna/", "/api/v1/dua/"} <= paths_only
    assert ("/api/v1/asma-ul-husna/", (("language", "en"),)) in paths
    assert any(("dua_id", "170") in params for _, params in paths)
    assert any(("type", "translation") in params and not any(k == "dua_id" for k, _ in params) for _, params in paths)
    assert {dict(p)["currency"] for path, p in paths if path == "/api/v1/zakat-nisab/"} == {"usd", "cad", "gbp", "eur"}


def test_dst_boundaries_are_computed_not_typed() -> None:
    assert record.second_sunday(2027, 3) == dt.date(2027, 3, 14)
    assert record.first_sunday(2027, 11) == dt.date(2027, 11, 7)
    assert record.last_sunday(2027, 3) == dt.date(2027, 3, 28)
    assert record.last_sunday(2027, 10) == dt.date(2027, 10, 31)


def one(path: str, params: dict[str, str]) -> record.Request:
    return record.Request(path, params)


def test_recording_saves_files_without_the_key_and_prints_nothing_secret(
    tmp_path: Path, capsys: pytest.CaptureFixture[str]
) -> None:
    day = dt.date(2026, 11, 29)
    params = {"lat": "43.65", "lon": "-79.38", "date": "2026-11-29", "method": "2", "school": "1"}
    echoing = {**synthetic.prayer_time(day), "message": f"debug api_key={KEY} {HOST}/x?api_key={KEY}&lat=1"}
    with respx.mock(base_url=HOST) as mock:
        route = mock.get("/api/v1/prayer-time/").respond(json=echoing)
        with httpx.Client(base_url=HOST) as http:
            summary = record.record(http, KEY, [one("/api/v1/prayer-time/", params)], tmp_path, throttle_s=0)

    assert dict(route.calls.last.request.url.params)["api_key"] == KEY  # it was sent...
    saved = tmp_path / fixture_filename("/api/v1/prayer-time/", params)
    text = saved.read_text()
    assert KEY not in text  # ...and never saved
    assert find_leaks(text) == []
    saved_json = json.loads(text)
    assert "api_key" not in saved_json["request"]["params"]
    assert saved_json["request"]["params"] == params
    assert saved_json["response"]["data"]["times"]["Fajr"] == "05:00"
    assert summary.saved == 1
    assert summary.problems == []
    out = capsys.readouterr()
    assert KEY not in out.out + out.err
    assert "43.65" not in out.out + out.err, "progress lines name the city, never coordinates"


def test_a_shape_the_models_reject_is_still_saved_and_reported(tmp_path: Path) -> None:
    params = {"lat": "43.65", "lon": "-79.38", "date": "2026-11-29", "method": "2", "school": "1"}
    with respx.mock(base_url=HOST) as mock:
        mock.get("/api/v1/prayer-time/").respond(json={"code": 200, "status": "success", "data": {}})
        with httpx.Client(base_url=HOST) as http:
            summary = record.record(http, KEY, [one("/api/v1/prayer-time/", params)], tmp_path, throttle_s=0)

    assert (tmp_path / fixture_filename("/api/v1/prayer-time/", params)).exists()
    assert summary.saved == 1
    assert len(summary.problems) == 1
    assert KEY not in summary.problems[0]


def test_an_upstream_error_is_reported_and_not_saved(tmp_path: Path) -> None:
    params = {"lat": "43.65", "lon": "-79.38", "date": "2026-11-29", "method": "2", "school": "1"}
    with respx.mock(base_url=HOST) as mock:
        mock.get("/api/v1/prayer-time/").respond(status_code=401, json={"message": f"bad key {KEY}"})
        with httpx.Client(base_url=HOST) as http:
            summary = record.record(http, KEY, [one("/api/v1/prayer-time/", params)], tmp_path, throttle_s=0)

    assert list(tmp_path.iterdir()) == []
    assert summary.saved == 0
    assert len(summary.problems) == 1
    assert KEY not in summary.problems[0]


def test_a_network_error_never_prints_the_url(tmp_path: Path) -> None:
    params = {"lat": "43.65", "lon": "-79.38", "date": "2026-11-29", "method": "2", "school": "1"}
    with respx.mock(base_url=HOST) as mock:
        mock.get("/api/v1/prayer-time/").mock(side_effect=httpx.ConnectError("down"))
        with httpx.Client(base_url=HOST) as http:
            summary = record.record(http, KEY, [one("/api/v1/prayer-time/", params)], tmp_path, throttle_s=0)

    assert summary.saved == 0
    assert KEY not in "".join(summary.problems)
    assert "43.65" not in "".join(summary.problems)


def test_scrub_removes_the_key_from_urls_and_nested_values() -> None:
    dirty = {"a": [f"x?api_key={KEY}&y=1", {"b": KEY}], "api_key": KEY, "n": 3}
    clean = record.scrub(dirty, KEY)

    assert KEY not in json.dumps(clean)
    assert "api_key" not in json.dumps(clean)
    assert clean["n"] == 3


def test_main_without_a_key_exits_2_and_says_how(
    monkeypatch: pytest.MonkeyPatch, capsys: pytest.CaptureFixture[str], tmp_path: Path
) -> None:
    monkeypatch.delenv("ISLAMICAPI_KEY", raising=False)

    assert record.main(["--out", str(tmp_path)]) == 2
    assert "ISLAMICAPI_KEY" in capsys.readouterr().err


def test_main_dry_run_lists_the_plan_without_a_key_or_the_network(
    monkeypatch: pytest.MonkeyPatch, capsys: pytest.CaptureFixture[str], tmp_path: Path
) -> None:
    monkeypatch.delenv("ISLAMICAPI_KEY", raising=False)

    assert record.main(["--out", str(tmp_path), "--dry-run"]) == 0
    assert "requests" in capsys.readouterr().out
    assert list(tmp_path.iterdir()) == []


def test_main_runs_against_a_mocked_upstream_and_exits_0(
    monkeypatch: pytest.MonkeyPatch, tmp_path: Path, capsys: pytest.CaptureFixture[str]
) -> None:
    monkeypatch.setenv("ISLAMICAPI_KEY", KEY)
    with respx.mock(base_url=HOST) as mock:
        mock.get("/api/v1/asma-ul-husna/").respond(json=synthetic.asma_ul_husna("en"))
        code = record.main(["--out", str(tmp_path), "--only", "asma", "--throttle", "0"])

    assert code == 0
    assert len(list(tmp_path.iterdir())) == 1
    assert KEY not in capsys.readouterr().out
