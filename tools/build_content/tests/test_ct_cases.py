"""One named test per QA case CT-1 to CT-13 (QA plan §4.2), on the real content, so `make verify-g1` can find each.

The failing fixtures for each check live in test_checks.py; these tests state what each case promises today.
"""

from __future__ import annotations

import copy
import dataclasses
from pathlib import Path

import pytest

from build_content import checks
from build_content.loader import Content, load_content
from build_content.schema import SchoolsComparedFile, json_schema_text

REPO = Path(__file__).resolve().parents[3]


@pytest.fixture(scope="module")
def real() -> Content:
    return load_content(REPO)


def test_ct_1_every_file_is_valid_against_the_pydantic_schema(real: Content) -> None:
    """CT-1: schema valid for every file (119 files: 49 lessons, 12 check-ins, the quiz file, the shared files)."""
    result = checks.ct1_schema(real)
    assert result.ok and real.errors == []


def test_ct_2_counts_are_the_full_g1_counts(real: Content) -> None:
    """CT-2: 7 stages, 49 lessons, 12 essential, 58 words, 99 names, 3 x 8 tour, 12 + 9 steps, 12 check-ins x 3."""
    result = checks.ct2_counts(real)
    assert result.ok and result.line().startswith("CT-2 counts: PASS") and "49" in result.line()


def test_ct_3_every_reference_resolves(real: Content) -> None:
    """CT-3: wordIds, next lessons, orphans and check-in links; chips without a Words entry are only reported."""
    assert checks.ct3_references(real).ok


def test_ct_4_every_quran_block_is_the_pinned_snapshot_text_verse_by_verse(real: Content) -> None:
    """CT-4: Quran Arabic equals the pinned snapshot, per verse. Without the snapshot it is BLOCKED, never PASS."""
    result = checks.ct4_quran(real)
    assert result.ok and not result.blocked and result.line().startswith("CT-4 Quran text: PASS (13/13")
    gone = dataclasses.replace(real, snapshot=None)
    assert checks.ct4_quran(gone).blocked and "PASS" not in checks.ct4_quran(gone).line()
    assert not checks.ct4_quran(gone, launch=True).ok


def test_ct_5_phrases_have_transliteration_and_english(real: Content) -> None:
    """CT-5: every phrase with Arabic has transliteration and English (one prototype gap is reported)."""
    assert checks.ct5_phrases(real).ok


def test_ct_6_every_school_difference_covers_all_four_once(real: Content) -> None:
    """CT-6: every schoolDiff covers hanafi, maliki, shafii and hanbali exactly once."""
    assert checks.ct6_schools(real).ok


def test_ct_7_rulings_have_followsschool_and_the_standard_footer(real: Content) -> None:
    """CT-7: every lesson with a ruling has followsSchool set; the one standard footer exists."""
    result = checks.ct7_school_footer(real)
    assert result.ok and "16 lessons with rulings" in result.summary


def test_ct_7_fails_when_the_footer_is_missing_or_differs(real: Content) -> None:
    """CT-7 failure fixtures: no footer text, and two parts with different footers."""
    assert real.compared is not None
    content = copy.copy(real)
    parts = [p.model_copy(update={"footer": " "}) for p in real.compared.parts]
    content.compared = SchoolsComparedFile(parts=parts)
    assert not checks.ct7_school_footer(content).ok
    parts = [real.compared.parts[0], real.compared.parts[1].model_copy(update={"footer": "Different words."})]
    content.compared = SchoolsComparedFile(parts=parts)
    assert not checks.ct7_school_footer(content).ok
    content.compared = None
    assert not checks.ct7_school_footer(content).ok


def test_ct_7_fails_when_a_lesson_with_a_ruling_has_no_followsschool(real: Content) -> None:
    """CT-7 failure fixture: a lesson that follows a school but names none."""
    content = copy.copy(real)
    content.lessons = dict(real.lessons)
    bad = real.lessons["3.3"].model_copy(update={"follows_school": "none"})
    content.lessons["3.3"] = bad
    assert any("3.3" in p for p in checks.ct7_school_footer(content).problems)


def test_ct_8_style_has_no_new_problems(real: Content) -> None:
    """CT-8: no em dashes, ﷺ after the Prophet, no placeholders; prototype-verbatim text is reported only."""
    assert checks.ct8_style(real).ok


def test_ct_9_reports_all_49_lessons_as_pending_and_none_stale(real: Content) -> None:
    """CT-9: every lesson has a current ReviewRecord; all 49 are pending, and the count is stated."""
    result = checks.ct9_reviews(real)
    assert result.ok and result.summary == "49/49 current; 49 pending Josh's approval"
    assert not checks.ct9_reviews(real, launch=True).ok


def test_ct_10_check_in_answers_are_in_range_with_a_why(real: Content) -> None:
    """CT-10: 12 check-ins x 3 questions; each answer index in range and each why non-empty."""
    result = checks.ct10_check_ins(real)
    assert result.ok and result.summary == "36/36 questions"


def test_ct_11_the_47_extracted_lessons_still_match_the_prototype(real: Content) -> None:
    """CT-11: plain text of the 47 extracted lessons equals the prototype (the new 1.1 and 1.2 have no frame)."""
    result = checks.ct11_parity(real)
    assert result.ok and result.summary == "47/47"


def test_ct_12_manifest_hash_matches_the_pack(real: Content) -> None:
    """CT-12: the manifest SHA-256 matches the pack; the schema version is supported."""
    assert checks.ct12_manifest(real).ok


def test_ct_13_committed_content_schema_matches_the_pydantic_models() -> None:
    """CT-13 (Python half): content/content-schema.json is exactly the schema exported from the models.
    The Swift half (the Codable models decode the real pack) is in UsoolContent."""
    committed = (REPO / "content" / "content-schema.json").read_text(encoding="utf-8")
    assert committed == json_schema_text()
