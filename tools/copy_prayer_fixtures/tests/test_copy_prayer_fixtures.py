"""G1-07: copying Josh's prayer-time recordings to where the Swift parity suite reads them.

Every payload below is made up inside pytest's temporary folders only; nothing here is written to the repo.
"""

import json
from pathlib import Path

import pytest

from copy_prayer_fixtures import (
    PRAYER_TIME,
    REPO,
    SOURCE,
    TARGET,
    copy_recordings,
    expected_name,
    main,
)

TORONTO = {"date": "2026-11-29", "lat": "43.65", "lon": "-79.38", "method": "2", "school": "1"}
TIMES = {"Fajr": "06:04", "Sunrise": "07:29", "Dhuhr": "12:06", "Asr": "14:24", "Maghrib": "16:43", "Isha": "18:08"}


def recording(folder: Path, params: dict[str, str], *, extra: str = "", path: str = PRAYER_TIME) -> Path:
    """A file in the recorder's shape and under the recorder's name."""
    body = {"request": {"path": path, "params": params}, "response": {"code": 200, "status": "success",
            "data": {"times": TIMES, "note": extra}}}  # fmt: skip
    folder.mkdir(parents=True, exist_ok=True)
    file = folder / expected_name(params)
    file.write_text(json.dumps(body, indent=2, sort_keys=True, ensure_ascii=False) + "\n", encoding="utf-8")
    return file


def test_names_match_the_recorder_and_the_swift_suite() -> None:
    assert expected_name(TORONTO) == "prayer-time__date=2026-11-29__lat=43.65__lon=-79.38__method=2__school=1.json"


def test_default_folders_are_the_recorder_output_and_the_gate_folder() -> None:
    assert SOURCE.relative_to(REPO).as_posix() == "api/tests/fixtures/islamicapi"
    assert TARGET.relative_to(REPO).as_posix() == "ios/Packages/UsoolDomain/Tests/UsoolDomainTests/Fixtures/islamicapi"


def test_copies_only_prayer_time_recordings_byte_for_byte(tmp_path: Path) -> None:
    source, target = tmp_path / "src", tmp_path / "dst"
    first = recording(source, TORONTO)
    second = recording(source, {**TORONTO, "school": "2"})
    (source / "README.md").write_text("Empty until Josh runs the recorder.\n", encoding="utf-8")
    (source / "fasting__date=2026-11-29.json").write_text("{}\n", encoding="utf-8")
    result = copy_recordings(source, target)
    assert result.problems == []
    assert sorted(p.name for p in target.iterdir()) == sorted([first.name, second.name])
    assert (target / first.name).read_bytes() == first.read_bytes()


def test_nothing_to_copy_makes_no_folder(tmp_path: Path) -> None:
    source, target = tmp_path / "src", tmp_path / "dst"
    source.mkdir()
    (source / "README.md").write_text("Empty until Josh runs the recorder.\n", encoding="utf-8")
    result = copy_recordings(source, target)
    assert len(result.problems) == 1
    assert "H-08" in result.problems[0]
    assert not target.exists()


@pytest.mark.parametrize(
    ("extra", "path"),
    [
        ("SYNTHETIC TEST PAYLOAD", PRAYER_TIME),
        ("_mock", PRAYER_TIME),
        ("https://x/?api_key=abc", PRAYER_TIME),
        ("", "/api/v1/fasting/"),
    ],
)
def test_anything_synthetic_keyed_or_not_prayer_time_stops_the_whole_copy(
    tmp_path: Path, extra: str, path: str
) -> None:
    source, target = tmp_path / "src", tmp_path / "dst"
    recording(source, {**TORONTO, "school": "2"})
    recording(source, TORONTO, extra=extra, path=path)
    result = copy_recordings(source, target)
    assert result.problems
    assert not target.exists()


def test_a_renamed_or_unreadable_file_is_refused(tmp_path: Path) -> None:
    source, target = tmp_path / "src", tmp_path / "dst"
    good = recording(source, TORONTO)
    good.rename(source / "prayer-time__date=2026-11-30__lat=43.65__lon=-79.38__method=2__school=1.json")
    (source / "prayer-time__broken.json").write_text("not json", encoding="utf-8")
    result = copy_recordings(source, target)
    assert len(result.problems) == 2
    assert not target.exists()


def test_the_target_mirrors_the_recordings(tmp_path: Path) -> None:
    source, target = tmp_path / "src", tmp_path / "dst"
    kept = recording(source, TORONTO)
    stale = recording(target, {**TORONTO, "date": "2027-01-01"})
    unrelated = target / "notes.txt"
    unrelated.write_text("left alone\n", encoding="utf-8")
    result = copy_recordings(source, target)
    assert result.removed == [stale.name]
    assert not stale.exists()
    assert unrelated.exists()
    assert (target / kept.name).exists()


def test_dry_run_changes_nothing(tmp_path: Path) -> None:
    source, target = tmp_path / "src", tmp_path / "dst"
    recording(source, TORONTO)
    result = copy_recordings(source, target, dry_run=True)
    assert result.copied == [expected_name(TORONTO)]
    assert not target.exists()


def test_main_exit_codes(tmp_path: Path) -> None:
    source, target = tmp_path / "src", tmp_path / "dst"
    source.mkdir()
    assert main(["--source", str(source), "--target", str(target)]) == 1
    recording(source, TORONTO)
    assert main(["--source", str(source), "--target", str(target), "--dry-run"]) == 0
    assert not target.exists()
    assert main(["--source", str(source), "--target", str(target)]) == 0
    assert (target / expected_name(TORONTO)).exists()
