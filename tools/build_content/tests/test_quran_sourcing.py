"""G0-31 (CT-4): every quran block takes its Arabic from the pinned snapshot, verse by verse.

No Arabic is typed here. Verses are ASCII stand-ins ("v1 v2 v3") and combining accents (escaped code points)
stand in for Arabic marks. The real snapshot is only read by the tests that check the real content.
"""

from __future__ import annotations

import json
from pathlib import Path

import pytest

from build_content import checks, quran, quran_spans
from build_content.loader import load_content
from build_content.quran import VERSE_SEPARATOR, QuranSnapshot

REPO = Path(__file__).resolve().parents[3]
SEP = VERSE_SEPARATOR


def snap(surahs: dict[str, dict[str, str]]) -> QuranSnapshot:
    return QuranSnapshot(source="test", translation_key="test", surahs=surahs)


FAKE = snap({"112": {"1": "a1 a2", "2": "b1 b2 b3", "3": "c1"}, "5": {"6": "w1 w2 w3 w4 w5 w6"}})


# --- the separator ------------------------------------------------------------------------------------------


def test_the_verse_separator_is_one_named_constant_the_prototype_sign_between_spaces() -> None:
    assert SEP == " ۝ "


def test_verses_are_joined_by_the_separator_and_segments_are_whole_verses() -> None:
    ref = quran.parse_ref("Quran 112")
    assert FAKE.segments(ref) == ["a1 a2", "b1 b2 b3", "c1"]
    assert FAKE.text(ref) == SEP.join(["a1 a2", "b1 b2 b3", "c1"])
    assert FAKE.text(quran.parse_ref("Quran 112:2")) == "b1 b2 b3"


# --- spans -----------------------------------------------------------------------------------------------


@pytest.mark.parametrize(("text", "expected"), [("words 3-5", (3, 5)), ("words 2-2", (2, 2))])
def test_parse_span(text: str, expected: tuple[int, int]) -> None:
    span = quran.parse_span(text)
    assert (span.first, span.last) == expected
    assert str(span) == text


@pytest.mark.parametrize("text", ["", "3-5", "words 0-2", "words 5-3", "words 1", "words a-b"])
def test_parse_span_rejects_bad_spans(text: str) -> None:
    with pytest.raises(ValueError, match="span"):
        quran.parse_span(text)


def test_a_span_is_a_contiguous_run_of_whole_words_of_one_verse() -> None:
    ref = quran.parse_ref("Quran 5:6")
    assert FAKE.segments(ref, quran.parse_span("words 3-5")) == ["w3 w4 w5"]
    with pytest.raises(ValueError, match="span"):
        FAKE.segments(ref, quran.parse_span("words 3-9"))
    with pytest.raises(ValueError, match="span"):
        FAKE.segments(quran.parse_ref("Quran 112"), quran.parse_span("words 1-2"))


# --- the filler -------------------------------------------------------------------------------------------


def test_the_filler_builds_ar_from_the_snapshot_and_consumes_the_span() -> None:
    data = {
        "blocks": [
            {"type": "quran", "id": "b1", "ref": "Quran 112", "en": "x"},
            {"type": "quran", "id": "b2", "ref": "Quran 5:6", "en": "y", "span": "words 2-3"},
        ]
    }
    spans: dict[str, quran.Span] = {}
    assert quran.fill_quran_blocks(data, FAKE, spans) == []
    assert data["blocks"][0]["ar"] == SEP.join(["a1 a2", "b1 b2 b3", "c1"])
    assert data["blocks"][1]["ar"] == "w2 w3"
    assert all("span" not in b for b in data["blocks"])
    assert list(spans) == ["b2"] and str(spans["b2"]) == "words 2-3"


def test_a_bad_span_leaves_the_block_unresolved_not_guessed() -> None:
    data = {"blocks": [{"type": "quran", "id": "b1", "ref": "Quran 5:6", "en": "y", "span": "words 4-40"}]}
    assert quran.fill_quran_blocks(data, FAKE, {}) == ["b1"]
    assert data["blocks"][0]["ar"] == quran.QURAN_PLACEHOLDER


# --- CT-4 compares every verse, byte for byte ------------------------------------------------------------


def test_ct4_block_comparison_names_the_first_wrong_verse() -> None:
    good = SEP.join(["a1 a2", "b1 b2 b3", "c1"])
    segments = ["a1 a2", "b1 b2 b3", "c1"]
    assert quran.compare_block(good, segments) is None
    bad = SEP.join(["a1 a2", "b1 bX b3", "c1"])
    message = quran.compare_block(bad, segments)
    assert message is not None and "verse 2 of 3" in message and "character 4" in message
    assert quran.compare_block(" ".join(segments), segments) is not None  # a space is not the separator
    assert quran.compare_block(good + SEP + "extra", segments) is not None
    assert quran.compare_block("a1 a2", segments) is not None  # missing verses


def test_ct4_does_not_accept_a_substring_any_more() -> None:
    assert quran.compare_block("b1 b2", ["b1 b2 b3"]) is not None


def fake_repo(tmp_path: Path, lesson_ar: str | None, span: str | None = None) -> Path:
    root = tmp_path / "repo"
    (root / "content" / "sources").mkdir(parents=True)
    (root / "content" / "lessons").mkdir()
    snapshot_file = root / "content" / "sources" / "quran-uthmani.json"
    snapshot_file.write_text(json.dumps({"source": "t", "translation_key": "t", "surahs": FAKE.surahs}))
    digest = quran.sha256_of(snapshot_file.read_bytes())
    (root / "content" / "sources" / "SOURCES.md").write_text(
        f"{quran.SECTION_START}\n- sha256: {digest}\n{quran.SECTION_END}\n", encoding="utf-8"
    )
    ar = f"ar: {lesson_ar}\n" if lesson_ar is not None else ""
    sp = f"span: {span}\n" if span else ""
    (root / "content" / "lessons" / "7.9.md").write_text(
        f"---\nid: '7.9'\nstage: '7'\norder: 9\nslug: t\ntitle: T\nminutes: 1\nessential: false\ntemplate: article\n"
        f"followsSchool: all\nintro: i\n---\n\n:::quran\nref: Quran 112\n{ar}{sp}en: e\n:::\n",
        encoding="utf-8",
    )
    return root


def ct4(root: Path) -> checks.CheckResult:
    content = load_content(root)
    content.lessons = {k: v for k, v in content.lessons.items() if k == "7.9"}
    return checks.ct4_quran(content)


def test_ct4_passes_for_a_block_sourced_by_reference(tmp_path: Path) -> None:
    result = ct4(fake_repo(tmp_path, None))
    assert result.ok and result.summary == "1/1 blocks match the snapshot"


def test_ct4_passes_typed_arabic_only_if_it_equals_the_snapshot_per_verse(tmp_path: Path) -> None:
    assert ct4(fake_repo(tmp_path / "ok", "'" + SEP.join(["a1 a2", "b1 b2 b3", "c1"]) + "'")).ok
    result = ct4(fake_repo(tmp_path / "bad", "'a1 a2 b1 b2 b3 c1'"))
    assert not result.ok and any("7.9 b1" in p and "verse" in p for p in result.problems)


def test_ct4_reports_a_span_it_cannot_resolve(tmp_path: Path) -> None:
    result = ct4(fake_repo(tmp_path, None, span="words 1-2"))
    assert not result.ok and "7.9 b1" in result.problems[0]


# --- the locator (comparison-only normalisation) ---------------------------------------------------------


ACUTE = "́"  # stands in for a vowel mark
TATWEEL = "ـ"


def test_comparison_form_drops_marks_and_tatweel_and_folds_alef_variants_and_is_comparison_only() -> None:
    assert quran_spans.comparison_form(f"a{ACUTE}b{TATWEEL}c") == "abc"
    assert quran_spans.comparison_form("ٱأإآ") == "ا" * 4
    assert quran_spans.comparison_form("x  y") == "x y"


def test_locate_finds_a_unique_contiguous_word_run_and_copies_snapshot_bytes() -> None:
    aya = f"w1{ACUTE} w2 w3 w4{TATWEEL} w5"
    found = quran_spans.locate("w3 w4 ", aya)
    assert found == [quran.Span(3, 4)]
    assert quran_spans.span_text(aya, found[0]) == f"w3 w4{TATWEEL}"


def test_locate_reports_no_match_and_ambiguity_instead_of_guessing() -> None:
    assert quran_spans.locate("zz", "w1 w2") == []
    assert quran_spans.locate("w1", "w1 w2 w1") == [quran.Span(1, 1), quran.Span(3, 3)]
    with pytest.raises(quran_spans.SpanError, match="ambiguous"):
        quran_spans.locate_unique("w1", "w1 w2 w1")
    with pytest.raises(quran_spans.SpanError, match="not found"):
        quran_spans.locate_unique("zz", "w1 w2")
    assert quran_spans.locate_unique("w2", "w1 w2 w1") == quran.Span(2, 2)


# --- the real content ------------------------------------------------------------------------------------


def test_ct4_on_the_real_content_matches_all_thirteen_blocks() -> None:
    result = checks.ct4_quran(load_content(REPO))
    assert result.ok and result.summary == "13/13 blocks match the snapshot", result.problems


def test_no_lesson_file_types_quran_arabic_any_more() -> None:
    for path in (REPO / "content" / "lessons").glob("*.md"):
        text = path.read_text(encoding="utf-8")
        for part in text.split(":::quran")[1:]:
            block = part.split("\n:::", 1)[0]
            assert "\nar:" not in "\n" + block, path.name


def test_stages_lists_no_pending_lessons_now_that_every_lesson_file_exists() -> None:
    content = load_content(REPO)
    assert content.stages is not None and content.stages.pending == []
    assert len(content.lessons) == 49


def test_every_lesson_with_a_check_in_file_links_it_and_no_placeholder_reaches_the_pack() -> None:
    from build_content import pack

    content = load_content(REPO)
    for check_in in content.check_ins:
        assert content.lessons[check_in.lesson_id].check_in_id == check_in.id
    built, _ = pack.pack_bytes(content)
    assert quran.QURAN_PLACEHOLDER.encode() not in built
    for path in (REPO / "ios" / "Usool" / "Resources").glob("*.json"):
        assert quran.QURAN_PLACEHOLDER not in path.read_text(encoding="utf-8"), path.name
