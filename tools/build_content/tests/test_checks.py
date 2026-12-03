"""G0-30/31/32/33: each content check passes on the real content and fails on a broken copy."""

from __future__ import annotations

import copy
import dataclasses
from pathlib import Path
from typing import Any

import pytest

from build_content import checks, expected
from build_content.loader import Content, load_content
from build_content.schema import CheckIn, LessonFields, Paragraph, PendingLesson, ReviewRecord

REPO = Path(__file__).resolve().parents[3]


@pytest.fixture(scope="module")
def real() -> Content:
    return load_content(REPO)


@pytest.fixture
def content(real: Content) -> Content:
    return _clone(real)


def _clone(real: Content) -> Content:
    clone = copy.copy(real)
    clone.lessons = dict(real.lessons)
    clone.lesson_hashes = dict(real.lesson_hashes)
    clone.reviews = dict(real.reviews)
    clone.check_ins = list(real.check_ins)
    clone.errors = list(real.errors)
    return clone


def _edit(content: Content, lesson_id: str, **changes: Any) -> None:
    data = content.lessons[lesson_id].model_dump()
    data.update(changes)
    content.lessons[lesson_id] = LessonFields.model_validate(data)


def _edit_block(content: Content, lesson_id: str, index: int, **changes: Any) -> None:
    data = content.lessons[lesson_id].model_dump()
    data["blocks"][index].update(changes)
    content.lessons[lesson_id] = LessonFields.model_validate(data)


def _first_block(content: Content, lesson_id: str, kind: str) -> int:
    return next(i for i, b in enumerate(content.lessons[lesson_id].blocks) if b.type == kind)


@pytest.mark.parametrize("check", checks.CHECKS, ids=lambda c: c.__name__)
def test_every_check_passes_on_the_real_content(real: Content, check: Any) -> None:
    result = check(real)
    assert result.ok, result.problems


def test_ct9_passes_with_pending_records(real: Content) -> None:
    result = checks.ct9_reviews(real)
    assert result.ok and "49 pending" in result.summary


def test_ct1_reports_schema_errors(content: Content) -> None:
    content.errors.append("content/words.yaml: words.0.set: bad")
    assert not checks.ct1_schema(content).ok


def test_ct2_reports_the_full_g1_counts(real: Content) -> None:
    line = checks.ct2_counts(real).line()
    assert "49 lessons (47 from the prototype, 2 from Content Spec §4; 0 pending)" in line
    assert "58 words 16/25/17" in line and "99 names" in line and "tour 3×8" in line
    assert "check-ins 12 of 12, 3 questions each" in line


def test_ct2_fails_on_wrong_counts(content: Content) -> None:
    del content.lessons["7.8"]
    result = checks.ct2_counts(content)
    assert not result.ok and any("48 lesson files, expected 49 in G1" in p for p in result.problems)
    assert not checks.ct2_counts(content, phase="G0").ok
    assert expected.BY_PHASE["G1"].extracted == 49


def test_ct2_fails_when_a_check_in_is_missing(content: Content) -> None:
    del content.check_ins[-1]
    problems = checks.ct2_counts(content).problems
    assert any("11 check-ins, expected 12" in p for p in problems)
    assert any("one per Essential lesson" in p for p in problems)


def test_ct2_notes_a_stale_pending_entry_without_failing(real: Content) -> None:
    assert real.stages is not None and real.stages.pending == []  # G0-31: 1.1 and 1.2 exist, nothing is pending
    stale = PendingLesson(id="1.1", title="Advice for the journey", reason="No lesson file yet")
    stages = real.stages.model_copy(update={"pending": [stale]})
    notes = checks.ct2_counts(dataclasses.replace(real, stages=stages)).notes
    assert any("stages.yaml still lists 1.1" in n for n in notes)


def test_ct3_fails_on_unknown_word_and_next(content: Content) -> None:
    _edit(content, "2.1", wordIds=["no-such-word"], wordChips=[{"wordId": "no-such-word", "label": "x"}])
    _edit(content, "2.2", next={"lessonId": "2.99", "label": "Next"})
    problems = checks.ct3_references(content).problems
    assert any("no-such-word" in p for p in problems)
    assert any("2.99" in p for p in problems)


def test_ct3_fails_on_orphans_and_unknown_check_ins(content: Content) -> None:
    content.lessons["2.9"] = content.lessons["2.8"].model_copy(update={"id": "2.9", "order": 9})
    del content.lessons["7.8"]
    _edit(content, "2.1", checkInId="nope")
    problems = checks.ct3_references(content).problems
    assert any("orphan" in p for p in problems)
    assert any("7.8" in p for p in problems)
    assert any("check-in nope" in p for p in problems)


def test_ct4_is_reported_blocked_when_the_snapshot_is_missing(real: Content) -> None:
    result = checks.ct4_quran(dataclasses.replace(real, snapshot=None))
    assert result.ok and result.line().startswith("CT-4 Quran text: BLOCKED")


def test_ct5_fails_on_a_new_phrase_without_transliteration(content: Content) -> None:
    index = _first_block(content, "2.1", "phrase")
    _edit_block(content, "2.1", index, translit="", en="A new English line not in the prototype.")
    result = checks.ct5_phrases(content)
    assert not result.ok and "2.1" in result.problems[0]


def test_ct5_reports_a_gap_that_is_already_in_the_prototype(real: Content) -> None:
    result = checks.ct5_phrases(real)
    assert result.ok and any("7.8" in n and "TODO(content)" in n for n in result.notes)


def test_ct6_fails_when_a_school_is_missing(content: Content) -> None:
    index = _first_block(content, "3.9", "schoolDiff")
    _edit_block(
        content, "3.9", index, rows=[{"schools": ["hanafi"], "text": "x"}, {"schools": ["maliki"], "text": "y"}]
    )
    assert not checks.ct6_schools(content).ok


def test_ct8_fails_on_new_em_dash_placeholder_and_missing_salutation(content: Content) -> None:
    index = _first_block(content, "2.1", "paragraph")
    _edit_block(content, "2.1", index, text="A new line — with [MENTOR NAME] and the Prophet said TBD.")
    problems = checks.ct8_style(content).problems
    assert any("em dash" in p for p in problems)
    assert any("placeholder" in p for p in problems)
    assert any("ﷺ" in p for p in problems)


def test_ct8_reports_prototype_word_counts_without_failing(real: Content) -> None:
    result = checks.ct8_style(real)
    assert result.ok and any("2.2 reflect" in n for n in result.notes)


def test_ct8_fails_a_long_new_reflect(content: Content) -> None:
    _edit(content, "2.1", reflect="word " * 30)
    assert any("reflect" in p for p in checks.ct8_style(content).problems)


def test_ct9_fails_on_stale_missing_and_unapproved_records(content: Content) -> None:
    content.lesson_hashes["2.1"] = "sha256:" + "f" * 64
    del content.reviews["2.2"]
    content.reviews["9.9"] = content.reviews["2.3"].model_copy(update={"lessonId": "9.9"})
    problems = checks.ct9_reviews(content).problems
    assert any("2.1" in p and "stale" in p for p in problems)
    assert any("2.2" in p and "no ReviewRecord" in p for p in problems)
    assert any("9.9" in p for p in problems)
    assert not checks.ct9_reviews(load_content(REPO), launch=True).ok


def test_ct9_passes_an_approved_current_record(content: Content) -> None:
    record = content.reviews["2.1"].model_dump()
    record.update(status="approved", reviewedBy=["Josh Kapur"], reviewedAt="2026-12-12")
    content.reviews["2.1"] = ReviewRecord.model_validate(record)
    assert checks.ct9_reviews(content).ok


def test_ct10_fails_on_bad_answers(content: Content) -> None:
    quiz = content.check_ins[0].model_dump()
    quiz["questions"][0]["answer"] = 9
    quiz["questions"][1]["why"] = " "
    content.check_ins = [CheckIn.model_validate(quiz)]
    problems = checks.ct10_check_ins(content).problems
    assert len(problems) == 2


def test_ct11_fails_on_a_changed_word(content: Content) -> None:
    index = _first_block(content, "2.1", "paragraph")
    block = content.lessons["2.1"].blocks[index]
    assert isinstance(block, Paragraph)
    text = block.text
    _edit_block(content, "2.1", index, text=text.replace("denial", "refusal"))
    result = checks.ct11_parity(content)
    assert not result.ok and result.summary == "46/47"


def test_ct11_fails_on_a_missing_lesson(content: Content) -> None:
    del content.lessons["2.1"]
    assert any("lesson file missing" in p for p in checks.ct11_parity(content).problems)


def test_ct12_fails_when_the_pack_cant_be_built(content: Content) -> None:
    del content.reviews["2.1"]
    assert not checks.ct12_manifest(content).ok


def test_run_checks_prints_one_line_per_check(capsys: pytest.CaptureFixture[str]) -> None:
    assert checks.run_checks(REPO)
    out = capsys.readouterr().out
    for ct in (
        "CT-1 ",
        "CT-2 ",
        "CT-3 ",
        "CT-4 ",
        "CT-5 ",
        "CT-6 ",
        "CT-7 ",
        "CT-8 ",
        "CT-9 ",
        "CT-10 ",
        "CT-11 ",
        "CT-12 ",
    ):
        assert ct in out
    assert "CT-11 parity: PASS (47/47)" in out
