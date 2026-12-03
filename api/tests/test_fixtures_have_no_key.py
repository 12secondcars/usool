"""Nothing under api/tests/fixtures/islamicapi/ may hold the key, and nothing synthetic may be put there."""

from pathlib import Path

import pytest

from tests.fixtures.guard import find_leaks, find_synthetic

RECORDINGS = Path(__file__).resolve().parent / "fixtures" / "islamicapi"
TEST_FILES = sorted(Path(__file__).resolve().parent.glob("**/*.py"))


def recorded_files() -> list[Path]:
    return sorted(p for p in RECORDINGS.rglob("*") if p.is_file())


def test_saved_fixtures_contain_no_api_key_or_key_pattern() -> None:
    offenders = {
        p.name: find_leaks(p.read_text()) for p in recorded_files() if p.suffix == ".json" and find_leaks(p.read_text())
    }
    assert offenders == {}


def test_recordings_are_only_json_and_never_synthetic() -> None:
    files = recorded_files()
    assert [p.name for p in files if p.suffix != ".json" and p.name != "README.md"] == []
    json_files = [p for p in files if p.suffix == ".json"]
    assert {p.name: find_synthetic(p.read_text()) for p in json_files if find_synthetic(p.read_text())} == {}


@pytest.mark.parametrize(
    "dirty",
    [
        "https://islamicapi.com/api/v1/prayer-time/?lat=1&api_key=abc",
        '{"API-KEY": "x"}',
        "ISLAMICAPI_KEY=abc",
        "https://x.invalid/?key=abc",
        "Authorization: Bearer abcdefghijklmnop12345",
    ],
)
def test_the_scanner_is_not_vacuous(dirty: str) -> None:
    assert find_leaks(dirty) != []


def test_the_scanner_passes_ordinary_recordings() -> None:
    assert find_leaks('{"data": {"times": {"Fajr": "06:04"}}, "monkey": "keyboard"}') == []


@pytest.mark.parametrize("marker", ["_mock", "NOT A RECORDING"])
def test_the_synthetic_scanner_is_not_vacuous(marker: str) -> None:
    assert find_synthetic(f'{{"{marker}": 1}}') != []


def test_no_test_or_source_file_writes_into_the_recordings_directory() -> None:
    """Only the recorder (run by Josh) writes there. Tests use tmp_path."""
    writers = []
    for path in [*TEST_FILES, *Path(__file__).resolve().parent.parent.glob("mock_upstream/**/*.py")]:
        if path.name in {"record.py", "test_fixtures_have_no_key.py", "fixtures.py", "main.py"}:
            continue
        text = path.read_text()
        if "fixtures/islamicapi" in text and ("write_text" in text or "write_bytes" in text):
            writers.append(path.name)
    assert writers == []
