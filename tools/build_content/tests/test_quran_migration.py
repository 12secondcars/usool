"""G0-31: the script that moves prototype-typed Quran Arabic to snapshot references (and the loose ends).

Stand-ins only: "w1 w2" words, U+0301 for a vowel mark, U+06DD for the verse sign. No Arabic is typed.
"""

from __future__ import annotations

import json
from pathlib import Path

import pytest
import yaml

from build_content import checks, quran, quran_migration, reviews
from build_content.framemap import LESSON_FRAMES
from build_content.lessonfile import dump_yaml
from build_content.loader import load_content

SEP = quran.VERSE_SEPARATOR
MARK = "́"
SURAHS = {"112": {"1": "w1 w2", "2": "w3"}, "5": {"6": "w1 w2 w3 w4 w5"}}
TYPED_WHOLE = f"w1{MARK} w2{SEP}w3"  # the prototype's encoding: marks differ, separator is the sign
TYPED_PART = f"w3 w4{MARK}"


def lesson_text(blocks: list[str], front_extra: str = "") -> str:
    head = (
        "---\nid: '5.7'\nstage: '5'\norder: 7\nslug: t\ntitle: T\nminutes: 1\nessential: false\ntemplate: article\n"
        f"followsSchool: all\nintro: i\n{front_extra}---\n\n"
    )
    return head + "\n\n".join(blocks) + "\n"


def qblock(ref: str, ar: str | None, en: str = "e") -> str:
    typed = f"ar: {ar}\n" if ar is not None else ""
    return f":::quran\nref: {ref}\n{typed}translit: t\nen: {en}\n:::"


def mini_repo(tmp_path: Path, blocks: list[str], proto_lines: list[str]) -> Path:
    root = tmp_path / "repo"
    for folder in ("content/sources", "content/lessons", "content/reviews", "prototype/txt", "docs/review-packets"):
        (root / folder).mkdir(parents=True)
    snapshot_file = root / "content" / "sources" / "quran-uthmani.json"
    snapshot_file.write_text(json.dumps({"source": "t", "translation_key": "t", "surahs": SURAHS}))
    digest = quran.sha256_of(snapshot_file.read_bytes())
    (root / "content" / "sources" / "SOURCES.md").write_text(
        f"{quran.SECTION_START}\n- sha256: {digest}\n{quran.SECTION_END}\n", encoding="utf-8"
    )
    (root / "content" / "lessons" / "5.7.md").write_text(lesson_text(blocks), encoding="utf-8")
    (root / "prototype" / "txt" / f"{LESSON_FRAMES['5.7']}.txt").write_text("\n".join(proto_lines), encoding="utf-8")
    (root / "content" / "parity-allowlist.yaml").write_text(
        "# header\nentries:\n- lessonId: '1.3'\n  kind: removed\n  prototype:\n  - x\n  reason: r\n"
        "  reviewRecord: content/reviews/1.3.yaml\n",
        encoding="utf-8",
    )
    return root


def standard(tmp_path: Path) -> Path:
    blocks = [qblock("Quran 112", TYPED_WHOLE), qblock("Quran 5:6", TYPED_PART)]
    return mini_repo(tmp_path, blocks, ["title", TYPED_WHOLE, "x", TYPED_PART, "end"])


def lesson_file(root: Path) -> str:
    return (root / "content" / "lessons" / "5.7.md").read_text(encoding="utf-8")


# --- planning -----------------------------------------------------------------------------------------------


def test_plan_finds_the_whole_surah_and_the_part_verse_span(tmp_path: Path) -> None:
    root = standard(tmp_path)
    changes = quran_migration.plan(root)
    assert [(c.lesson_id, c.block_id) for c in changes] == [("5.7", "b1"), ("5.7", "b2")]
    whole, part = changes
    assert whole.span is None and whole.snapshot_ar == SEP.join(["w1 w2", "w3"])
    assert part.span == quran.Span(3, 4) and part.snapshot_ar == "w3 w4"
    assert whole.prototype_ar == TYPED_WHOLE and part.prototype_ar == TYPED_PART


def test_plan_stops_when_the_typed_text_is_not_the_snapshot_text_in_another_encoding(tmp_path: Path) -> None:
    root = mini_repo(tmp_path, [qblock("Quran 112", f"w1 w2{SEP}wX")], ["t"])
    with pytest.raises(quran_migration.MigrationError, match="5.7 b1"):
        quran_migration.plan(root)


def test_plan_stops_on_an_ambiguous_part_verse(tmp_path: Path) -> None:
    surahs = {"5": {"6": "w1 w2 w1"}}
    root = mini_repo(tmp_path, [qblock("Quran 5:6", "w1")], ["t"])
    snapshot_file = root / "content" / "sources" / "quran-uthmani.json"
    snapshot_file.write_text(json.dumps({"source": "t", "translation_key": "t", "surahs": surahs}))
    (root / "content" / "sources" / "SOURCES.md").write_text(
        f"{quran.SECTION_START}\n- sha256: {quran.sha256_of(snapshot_file.read_bytes())}\n{quran.SECTION_END}\n",
        encoding="utf-8",
    )
    with pytest.raises(quran_migration.MigrationError, match="ambiguous"):
        quran_migration.plan(root)


def test_plan_needs_the_pinned_snapshot(tmp_path: Path) -> None:
    root = standard(tmp_path)
    (root / "content" / "sources" / "SOURCES.md").unlink()
    with pytest.raises(quran_migration.MigrationError, match="SHA-256"):
        quran_migration.plan(root)


# --- applying --------------------------------------------------------------------------------------------


def test_apply_removes_only_the_ar_lines_and_records_the_span(tmp_path: Path) -> None:
    root = standard(tmp_path)
    before = lesson_file(root)
    changes = quran_migration.apply(root)
    after = lesson_file(root)
    assert len(changes) == 2
    expected = before.replace(f"ar: {TYPED_WHOLE}\n", "").replace(f"ar: {TYPED_PART}\n", "span: words 3-4\n")
    assert after == expected
    assert quran_migration.apply(root) == []  # nothing left to do: idempotent
    assert lesson_file(root) == after


def test_apply_makes_ct4_pass_with_snapshot_bytes(tmp_path: Path) -> None:
    root = standard(tmp_path)
    quran_migration.apply(root)
    content = load_content(root)
    blocks = [b for b in content.lessons["5.7"].blocks if b.type == "quran"]
    assert [b.ar for b in blocks] == [SEP.join(["w1 w2", "w3"]), "w3 w4"]
    assert checks.ct4_quran(content).ok


def test_apply_writes_the_allowlist_entries_after_the_existing_ones(tmp_path: Path) -> None:
    root = standard(tmp_path)
    quran_migration.apply(root)
    text = (root / "content" / "parity-allowlist.yaml").read_text(encoding="utf-8")
    assert text.startswith("# header\nentries:\n- lessonId: '1.3'")
    entries = yaml.safe_load(text)["entries"]
    assert [e["lessonId"] for e in entries] == ["1.3", "5.7", "5.7"]
    assert entries[1]["kind"] == "replaced"
    assert entries[1]["prototype"] == [TYPED_WHOLE] and entries[1]["content"] == [SEP.join(["w1 w2", "w3"])]
    assert entries[2]["prototype"] == [TYPED_PART] and entries[2]["content"] == ["w3 w4"]
    assert "pinned Quran snapshot" in entries[1]["reason"] and "rule 1" in entries[1]["reason"]
    assert entries[1]["reviewRecord"] == "content/reviews/5.7.yaml"
    quran_migration.apply(root)
    assert len(yaml.safe_load((root / "content" / "parity-allowlist.yaml").read_text(encoding="utf-8"))["entries"]) == 3


def test_a_block_whose_text_is_unchanged_needs_no_allowlist_entry(tmp_path: Path) -> None:
    same = f"w1 w2{SEP}w3"
    root = mini_repo(tmp_path, [qblock("Quran 112", same)], ["t", same])
    changes = quran_migration.apply(root)
    assert len(changes) == 1 and changes[0].unchanged
    entries = yaml.safe_load((root / "content" / "parity-allowlist.yaml").read_text(encoding="utf-8"))["entries"]
    assert [e["lessonId"] for e in entries] == ["1.3"]


def test_apply_refuses_when_the_prototype_text_has_no_such_line(tmp_path: Path) -> None:
    root = mini_repo(tmp_path, [qblock("Quran 112", TYPED_WHOLE)], ["title"])
    with pytest.raises(quran_migration.MigrationError, match="prototype"):
        quran_migration.apply(root)
    assert f"ar: {TYPED_WHOLE}" in lesson_file(root)  # nothing was written


# --- the comparison packet ---------------------------------------------------------------------------------


def test_the_packet_lists_both_strings_and_names_the_first_differing_code_point(tmp_path: Path) -> None:
    root = standard(tmp_path)
    changes = quran_migration.plan(root)
    packet = quran_migration.diff_packet(changes)
    assert packet.startswith("# Quran snapshot comparison")
    assert TYPED_WHOLE in packet and SEP.join(["w1 w2", "w3"]) in packet and "w3 w4" in packet
    assert "5.7 b1" in packet and "Quran 112" in packet and "words 3-4" in packet
    assert "COMBINING ACUTE ACCENT" in packet and "U+0301" in packet
    assert "generated by" in packet.lower()


def test_first_difference_names_both_code_points_or_says_identical() -> None:
    assert quran_migration.first_difference("abc", "abc") == "identical"
    assert quran_migration.first_difference("á", "a") == (
        "character 1: prototype U+0301 COMBINING ACUTE ACCENT, snapshot end of string"
    )
    assert quran_migration.first_difference("a", "ab") == (
        "character 1: prototype end of string, snapshot U+0062 LATIN SMALL LETTER B"
    )


# --- re-stamping review records ------------------------------------------------------------------------------


def record(root: Path, status: str = "pending") -> Path:
    path = root / "content" / "reviews" / "5.7.yaml"
    path.write_text(
        dump_yaml(
            {
                "lessonId": "5.7",
                "contentHash": "sha256:" + "0" * 64,
                "status": status,
                "reviewedBy": [] if status == "pending" else ["Josh"],
                "reviewedAt": None if status == "pending" else "2026-12-01",
                "sourceCheckedBy": None,
                "sources": ["S1"],
                "notes": "N1.",
            }
        ),
        encoding="utf-8",
    )
    return path


def test_restamp_updates_the_hash_and_adds_the_note_but_stays_pending(tmp_path: Path) -> None:
    root = standard(tmp_path)
    path = record(root)
    reviews.restamp(root, "5.7", source_line="SRC line", note="Note line.")
    data = yaml.safe_load(path.read_text(encoding="utf-8"))
    assert data["contentHash"] == load_content(root).lesson_hashes["5.7"]
    assert data["status"] == "pending" and data["reviewedBy"] == []
    assert data["sources"] == ["S1", "SRC line"] and data["notes"] == "N1. Note line."
    reviews.restamp(root, "5.7", source_line="SRC line", note="Note line.")  # same lines are not added twice
    again = yaml.safe_load(path.read_text(encoding="utf-8"))
    assert again["sources"] == ["S1", "SRC line"] and again["notes"] == "N1. Note line."


def test_restamp_refuses_a_record_that_is_not_pending(tmp_path: Path) -> None:
    root = standard(tmp_path)
    record(root, status="approved")
    with pytest.raises(ValueError, match="pending"):
        reviews.restamp(root, "5.7", source_line="x", note="y")


def test_the_migration_command_restamps_the_changed_lessons(tmp_path: Path) -> None:
    root = standard(tmp_path)
    path = record(root)
    assert quran_migration.run(root) == ["5.7"]
    data = yaml.safe_load(path.read_text(encoding="utf-8"))
    assert data["contentHash"] == load_content(root).lesson_hashes["5.7"] and data["status"] == "pending"
    line = next(s for s in data["sources"] if "snapshot-sourced" in s)
    assert "b1 Quran 112" in line and "b2 Quran 5:6 (words 3-4)" in line
    packet = (root / "docs" / "review-packets" / "quran-snapshot-diff.md").read_text(encoding="utf-8")
    assert "5.7 b2" in packet


# --- front matter links ----------------------------------------------------------------------------------------


def test_link_check_ins_adds_the_front_matter_line_only(tmp_path: Path) -> None:
    root = standard(tmp_path)
    (root / "content" / "checkins").mkdir()
    (root / "content" / "checkins" / "5.7.yaml").write_text(
        dump_yaml({"id": "5.7", "lessonId": "5.7", "questions": []}), encoding="utf-8"
    )
    before = lesson_file(root)
    record(root)
    assert quran_migration.link_check_ins(root) == ["5.7"]
    after = lesson_file(root)
    assert after == before.replace("intro: i\n", "intro: i\ncheckInId: '5.7'\n")
    assert quran_migration.link_check_ins(root) == []
    assert after.split("\n---\n", 1)[1] == before.split("\n---\n", 1)[1]  # the body is untouched
    data = yaml.safe_load((root / "content" / "reviews" / "5.7.yaml").read_text(encoding="utf-8"))
    assert data["contentHash"] == load_content(root).lesson_hashes["5.7"] and data["status"] == "pending"


def check_in_repo(tmp_path: Path, next_label: str | None, proto_last: str) -> Path:
    root = standard(tmp_path)
    (root / "content" / "checkins").mkdir()
    (root / "content" / "checkins" / "5.7.yaml").write_text(
        dump_yaml({"id": "5.7", "lessonId": "5.7", "questions": []}), encoding="utf-8"
    )
    if next_label:
        text = lesson_file(root).replace("intro: i\n", f"intro: i\nnext:\n  label: '{next_label}'\n")
        (root / "content" / "lessons" / "5.7.md").write_text(text, encoding="utf-8")
    proto = root / "prototype" / "txt" / f"{LESSON_FRAMES['5.7']}.txt"
    proto.write_text("title\nbody\n" + proto_last, encoding="utf-8")
    record(root)
    return root


def allowlist_entries(root: Path) -> list[dict[str, object]]:
    return list(yaml.safe_load((root / "content" / "parity-allowlist.yaml").read_text(encoding="utf-8"))["entries"])


def test_link_check_ins_puts_the_front_matter_line_before_next(tmp_path: Path) -> None:
    root = check_in_repo(tmp_path, "Next: X", "Next: X")
    assert quran_migration.link_check_ins(root) == ["5.7"]
    assert "intro: i\ncheckInId: '5.7'\nnext:\n  label: 'Next: X'\n---" in lesson_file(root)


def test_link_check_ins_allowlists_the_primary_button_that_replaces_the_next_line(tmp_path: Path) -> None:
    """PRD 6.5: a lesson with a check-in shows 'Check your understanding' where the prototype shows 'Next: ...'."""
    root = check_in_repo(tmp_path, "Next: X", "Next: X")
    quran_migration.link_check_ins(root)
    entry = allowlist_entries(root)[-1]
    assert entry["lessonId"] == "5.7" and entry["kind"] == "replaced"
    assert entry["prototype"] == ["Next: X"] and entry["content"] == ["Check your understanding"]
    assert "PRD 6.5" in str(entry["reason"]) and entry["reviewRecord"] == "content/reviews/5.7.yaml"
    quran_migration.link_check_ins(root)
    assert len(allowlist_entries(root)) == 2  # idempotent


def test_link_check_ins_allowlists_an_added_button_when_the_prototype_has_none(tmp_path: Path) -> None:
    root = check_in_repo(tmp_path, None, "last line")
    quran_migration.link_check_ins(root)
    entry = allowlist_entries(root)[-1]
    assert entry["prototype"] == ["last line"] and entry["content"] == ["last line", "Check your understanding"]


def test_link_check_ins_anchors_on_the_last_prototype_line_no_earlier_entry_removes(tmp_path: Path) -> None:
    root = check_in_repo(tmp_path, None, "kept line\nfooter note")
    path = root / "content" / "parity-allowlist.yaml"
    path.write_text(
        path.read_text(encoding="utf-8")
        + "- lessonId: '5.7'\n  kind: removed\n  prototype:\n  - footer note\n  reason: r\n"
        "  reviewRecord: content/reviews/5.7.yaml\n",
        encoding="utf-8",
    )
    quran_migration.link_check_ins(root)
    entry = allowlist_entries(root)[-1]
    assert entry["prototype"] == ["kept line"] and entry["content"] == ["kept line", "Check your understanding"]


def test_link_check_ins_adds_no_entry_when_the_prototype_already_shows_the_button(tmp_path: Path) -> None:
    root = check_in_repo(tmp_path, None, "Check your understanding\nmore")
    quran_migration.link_check_ins(root)
    assert [e["lessonId"] for e in allowlist_entries(root)] == ["1.3"]
