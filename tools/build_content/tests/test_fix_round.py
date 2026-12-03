"""G1 content-gate fix round (g1-source-check.md): ReviewRecord coverage of check-ins, reference regex, record
source lines, and the generated comparison packet. No Arabic or lesson text is typed here."""

from __future__ import annotations

import shutil
from pathlib import Path
from typing import Any

import pytest
import yaml

from build_content import checks, quran_migration, reviews
from build_content.loader import file_hash, load_content
from build_content.schema import ReviewRecord

REPO = Path(__file__).resolve().parents[3]


def copy_content(tmp_path: Path) -> Path:
    root = tmp_path / "repo"
    shutil.copytree(REPO / "content", root / "content", ignore=shutil.ignore_patterns("build"))
    (root / "docs").mkdir()
    shutil.copyfile(REPO / "docs" / "09-content-spec.md", root / "docs" / "09-content-spec.md")
    return root


def records() -> dict[str, dict[str, Any]]:
    out: dict[str, dict[str, Any]] = {}
    for path in sorted((REPO / "content" / "reviews").glob("*.yaml")):
        out[path.stem] = yaml.safe_load(path.read_text(encoding="utf-8"))
    return out


# --- 1. check-ins are covered by the ReviewRecord hash -------------------------------------------------------


def test_ct_9_one_changed_byte_in_a_check_in_makes_the_lesson_stale(tmp_path: Path) -> None:
    """CT-9: an edited answer in content/checkins/3.4.yaml makes lesson 3.4's ReviewRecord stale."""
    root = copy_content(tmp_path)
    assert checks.ct9_reviews(load_content(root)).ok
    path = root / "content" / "checkins" / "3.4.yaml"
    original = path.read_bytes()
    text = original.decode("utf-8")
    at = text.index("answer: ") + len("answer: ")
    flipped = text[:at] + ("0" if text[at] != "0" else "1") + text[at + 1 :]
    path.write_bytes(flipped.encode("utf-8"))
    result = checks.ct9_reviews(load_content(root))
    assert not result.ok
    assert [p for p in result.problems if p.startswith("3.4:") and "stale" in p]
    assert len(result.problems) == 1
    path.write_bytes(original)
    assert checks.ct9_reviews(load_content(root)).ok


def test_ct_9_output_says_check_ins_are_covered() -> None:
    result = checks.ct9_reviews(load_content(REPO))
    assert any("check-in" in note and "12" in note for note in result.notes)


def test_a_lesson_without_a_check_in_keeps_the_plain_file_hash() -> None:
    content = load_content(REPO)
    assert content.lesson_hashes["1.1"] == file_hash((REPO / "content" / "lessons" / "1.1.md").read_bytes())
    assert content.lesson_hashes["3.4"] != file_hash((REPO / "content" / "lessons" / "3.4.md").read_bytes())


# --- 2. Quran references in a list ---------------------------------------------------------------------------


def test_quran_reference_lists_give_every_verse() -> None:
    found = reviews.quran_refs("*References: Quran 2:30–31, 2:37.* and Quran 16:36; 33:40. and (112:1) Quran 112")
    assert found == ["(112:1)", "Quran 112", "Quran 16:36", "Quran 2:30–31", "Quran 2:37", "Quran 33:40"]


def test_the_1_2_record_notes_cite_2_37_and_33_40() -> None:
    notes = str(records()["1.2"]["notes"])
    assert "Quran 2:37" in notes and "Quran 33:40" in notes


# --- 3. record source lines are true and cannot read as content approval --------------------------------------


def test_no_source_line_says_the_snapshot_is_pending_or_reads_as_content_approval() -> None:
    for lesson_id, record in records().items():
        for line in record["sources"]:
            assert "pending (G0-29)" not in line, lesson_id
            if "approved" in line.lower():
                assert "download" in line and "not the content" in line, (lesson_id, line)
        assert record["status"] == "pending" and record["reviewedBy"] == []


def test_the_quran_arabic_line_names_the_pinned_file_and_its_hash_home() -> None:
    assert "content/sources/quran-uthmani.json" in reviews.QURAN_AR
    assert "content/sources/SOURCES.md" in reviews.QURAN_AR
    assert "2 Dec 2026" in reviews.QURAN_AR and "H-16" in reviews.QURAN_AR
    for lesson_id, record in records().items():
        lines = [s for s in record["sources"] if s.startswith("Quran Arabic:")]
        assert lines in ([], [reviews.QURAN_AR]), lesson_id


def test_refresh_pending_rewrites_lines_through_the_tool_and_refuses_approved(tmp_path: Path) -> None:
    root = copy_content(tmp_path)
    path = root / "content" / "reviews" / "2.1.yaml"
    data = yaml.safe_load(path.read_text(encoding="utf-8"))
    data["sources"] = [s for s in data["sources"] if not s.startswith("Quran English:")]
    data["sources"].append("Quran English: our own renderings, source-checked by code-reviewer and approved by Josh")
    path.write_text(yaml.safe_dump(data, allow_unicode=True), encoding="utf-8")
    assert "2.1" in reviews.refresh_pending(root)
    after = yaml.safe_load(path.read_text(encoding="utf-8"))
    assert reviews.QURAN_EN in after["sources"] and not any("approved by Josh" in s for s in after["sources"])
    assert reviews.refresh_pending(root) == []
    data = yaml.safe_load(path.read_text(encoding="utf-8"))
    data.update(status="approved", reviewedBy=["x"], reviewedAt="2026-12-12")
    ReviewRecord.model_validate(data)
    path.write_text(yaml.safe_dump(data, allow_unicode=True), encoding="utf-8")
    with pytest.raises(ValueError, match="not pending"):
        reviews.refresh_pending(root, only=["2.1"])


# --- 4. the comparison packet lists every differing position --------------------------------------------------


def test_all_differences_lists_every_position() -> None:
    marks = quran_migration.all_differences("aXbYc", "aPbQc")
    assert len(marks) == 2 and "character 1" in marks[0] and "character 3" in marks[1]
    assert quran_migration.all_differences("abc", "abc") == ["identical"]
    inserted = quran_migration.all_differences("abc", "abXc")
    assert inserted == ["character 2: prototype (nothing), snapshot U+0058 LATIN CAPITAL LETTER X (inserted)"]
    deleted = quran_migration.all_differences("abXc", "abc")
    assert deleted == ["character 2: prototype U+0058 LATIN CAPITAL LETTER X, snapshot (nothing) (deleted)"]


def test_the_packet_has_a_row_difference_cell_per_position() -> None:
    change = quran_migration.BlockChange("9.9", "b1", "Quran 1", "aXbYc", "aPbQc", None)
    packet = quran_migration.diff_packet([change])
    assert "| Every difference |" in packet and "First difference" not in packet
    assert packet.count("<br>") == 1


def test_the_committed_packet_has_no_first_difference_column() -> None:
    packet = (REPO / "docs" / "review-packets" / "quran-snapshot-diff.md").read_text(encoding="utf-8")
    assert "Every difference" in packet and "First difference" not in packet


# --- 5. the check-in button reason is true for every lesson ---------------------------------------------------


def test_the_button_reason_only_claims_a_next_link_where_the_frame_has_one(tmp_path: Path) -> None:
    from build_content.tests.test_quran_migration import allowlist_entries, check_in_repo

    root = check_in_repo(tmp_path / "a", "Next: X", "Next: X")
    quran_migration.link_check_ins(root)
    assert allowlist_entries(root)[-1]["reason"] == quran_migration.BUTTON_REASON
    root = check_in_repo(tmp_path / "b", None, "last line")
    quran_migration.link_check_ins(root)
    assert allowlist_entries(root)[-1]["reason"] == quran_migration.BUTTON_REASON_NO_NEXT
    assert "its Next link" not in quran_migration.BUTTON_REASON_NO_NEXT


def test_committed_button_entries_state_what_their_frame_shows() -> None:
    entries = yaml.safe_load((REPO / "content" / "parity-allowlist.yaml").read_text(encoding="utf-8"))["entries"]
    buttons = [e for e in entries if "Check your understanding" in e.get("content", []) and e["kind"] == "replaced"]
    assert buttons
    for entry in buttons:
        if entry["content"] == ["Check your understanding"]:
            assert entry["reason"] == quran_migration.BUTTON_REASON, entry["lessonId"]
        else:
            assert entry["reason"] == quran_migration.BUTTON_REASON_NO_NEXT, entry["lessonId"]
    ids = [e["lessonId"] for e in buttons]
    assert ids.index("3.7") == ids.index("3.5") + 1
