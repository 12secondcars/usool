"""G1-31: comparing the Names and the phrases in content/ with Josh's islamicapi.com recordings.

Every string below is a made-up run of codepoints written as escapes. None is a Name, a verse or a supplication,
and none is written to the repo: files are made inside pytest's temporary folders only.
"""

import json
from pathlib import Path

import pytest

from build_content.loader import load_content
from source_check import (
    DUA_PATH,
    END,
    REPO,
    START,
    ContentPhrase,
    Difference,
    SourceDua,
    SourceError,
    SourceName,
    compare_names,
    compare_phrase,
    content_phrases,
    differences,
    main,
    read_recording,
    render,
    write_section,
)

BEH, ALEF, WASLA, LAM, MEEM = "ب", "ا", "ٱ", "ل", "م"
FATHA, KASRA, SUKUN = "َ", "ِ", "ْ"
PLAIN = BEH + FATHA + ALEF + LAM + SUKUN + MEEM
OTHER_MARKS = BEH + FATHA + ALEF + LAM + MEEM + KASRA


def dua(dua_id: int, arabic: str, reference: str = "ref") -> SourceDua:
    return SourceDua(dua_id=dua_id, arabic=arabic, reference=reference, title=f"entry {dua_id}")


def phrase(value: str, cited: str | None = None) -> ContentPhrase:
    return ContentPhrase(file="content/lessons/9.9.md", key="b1", value=value, cited=cited)


def test_identical_strings_have_no_differences() -> None:
    assert differences(PLAIN, PLAIN) == []


def test_a_replaced_codepoint_is_reported_with_its_place_and_both_sides() -> None:
    assert differences(WASLA + LAM, ALEF + LAM) == [Difference(at=0, content=WASLA, source=ALEF)]


def test_a_mark_only_the_source_has_is_reported() -> None:
    assert differences(BEH + ALEF, BEH + FATHA + ALEF) == [Difference(at=1, content="", source=FATHA)]


def test_canonically_equivalent_strings_still_differ() -> None:
    composed, decomposed = "أ", "أ"
    assert differences(composed, decomposed) != []


def test_names_are_paired_by_number_and_every_field_is_compared() -> None:
    content = load_content(REPO).names
    assert content is not None
    first = content.names[0]
    source = [
        SourceName(
            number=name.n, name=name.ar, transliteration=name.translit, translation=name.en, meaning=name.meaning
        )
        for name in reversed(content.names)
    ]
    source[-1] = source[-1].model_copy(update={"name": first.ar + FATHA})
    pairs = compare_names(content.names, source)
    assert len(pairs) == 99 * 4
    wrong = [pair for pair in pairs if not pair.matches]
    assert [(pair.key, pair.field) for pair in wrong] == [("n: 1", "ar")]
    assert wrong[0].differences == [Difference(at=len(first.ar), content="", source=FATHA)]


def test_names_that_do_not_line_up_are_refused() -> None:
    content = load_content(REPO).names
    assert content is not None
    with pytest.raises(SourceError, match="99"):
        compare_names(content.names, [])


def test_a_phrase_identical_to_an_entry_matches() -> None:
    result = compare_phrase(phrase(PLAIN), [dua(4, "unrelated"), dua(9, PLAIN), dua(12, PLAIN)])
    assert result.verdict == "match"
    assert [candidate.ids for candidate in result.candidates] == [(9, 12)]


def test_the_same_letters_with_other_marks_is_a_difference_not_a_match() -> None:
    result = compare_phrase(phrase(PLAIN), [dua(9, OTHER_MARKS)])
    assert result.verdict == "differs"
    assert result.candidates[0].differences == [
        Difference(at=4, content=SUKUN, source=""),
        Difference(at=6, content="", source=KASRA),
    ]


def test_alef_wasla_against_alef_is_found_and_reported_as_a_difference() -> None:
    result = compare_phrase(phrase(WASLA + LAM + MEEM), [dua(3, ALEF + LAM + MEEM)])
    assert result.verdict == "differs"
    assert result.candidates[0].differences == [Difference(at=0, content=WASLA, source=ALEF)]


def test_identical_entries_are_listed_before_differing_ones() -> None:
    result = compare_phrase(phrase(PLAIN), [dua(1, OTHER_MARKS), dua(2, PLAIN)])
    assert result.verdict == "match"
    assert [candidate.ids for candidate in result.candidates] == [(2,), (1,)]


def test_a_phrase_with_no_entry_is_not_in_the_recording() -> None:
    result = compare_phrase(phrase(PLAIN), [dua(1, MEEM + LAM), dua(2, "")])
    assert result.verdict == "not in the recording"
    assert result.candidates == []
    assert result.contained_in == ()


def test_a_phrase_found_only_inside_a_longer_entry_is_not_a_match() -> None:
    result = compare_phrase(phrase(PLAIN), [dua(6, MEEM + " " + PLAIN + " " + MEEM)])
    assert result.verdict == "not in the recording"
    assert result.contained_in == (6,)


def test_a_declared_entry_decides_the_verdict_even_when_another_entry_is_identical() -> None:
    result = compare_phrase(phrase(PLAIN), [dua(5, PLAIN), dua(7, OTHER_MARKS)], declared=7)
    assert result.verdict == "differs"


def test_a_declared_entry_missing_from_the_recording_is_refused() -> None:
    with pytest.raises(SourceError, match="170"):
        compare_phrase(phrase(PLAIN), [dua(5, PLAIN)], declared=170)


def test_every_phrase_in_content_is_listed_once_under_its_file_and_key() -> None:
    phrases = content_phrases(load_content(REPO))
    places = [(item.file, item.key) for item in phrases]
    assert len(places) == len(set(places))
    wudu = [item for item in phrases if (item.file, item.key) == ("content/lessons/3.3.md", "b7")]
    assert len(wudu) == 1
    assert wudu[0].cited is not None and "Sahih Muslim 234" in wudu[0].cited
    assert ("content/lessons/3.5.md", "b4 step 5 phrases[0]") in places
    assert sum(item.file == "content/heart.yaml" for item in phrases) == 4


def recording(folder: Path, body: object) -> Path:
    file = folder / "dua.json"
    file.write_text(json.dumps(body), encoding="utf-8")
    return file


def test_a_recording_is_read_from_the_recorders_shape(tmp_path: Path) -> None:
    file = recording(tmp_path, {"request": {"path": DUA_PATH, "params": {}}, "response": {"data": [1, 2]}})
    assert read_recording(file, DUA_PATH) == [1, 2]


def test_a_synthetic_payload_is_not_a_source(tmp_path: Path) -> None:
    file = recording(tmp_path, {"_mock": "NOT A RECORDING", "request": {"path": DUA_PATH}, "response": {"data": []}})
    with pytest.raises(SourceError, match="synthetic"):
        read_recording(file, DUA_PATH)


def test_a_recording_of_another_endpoint_is_not_a_source(tmp_path: Path) -> None:
    file = recording(tmp_path, {"request": {"path": "/api/v1/fasting/"}, "response": {"data": []}})
    with pytest.raises(SourceError, match="/api/v1/dua/"):
        read_recording(file, DUA_PATH)


def test_a_missing_recording_is_not_a_source(tmp_path: Path) -> None:
    with pytest.raises(SourceError, match="H-08"):
        read_recording(tmp_path / "absent.json", DUA_PATH)


def test_the_report_gives_each_difference_as_codepoints() -> None:
    result = compare_phrase(phrase(WASLA + LAM + MEEM, cited="a cited line"), [dua(3, ALEF + LAM + MEEM, "Book: 1")])
    report = render([], [result], provenance=["a file"])
    assert report.startswith(START) and report.endswith(END + "\n")
    assert "content U+0671, recording U+0627 (at 0)" in report
    assert "| U+0671 | ARABIC LETTER ALEF WASLA |" in report
    assert "| U+0671 | U+0627 | 0 | 1 |" in report
    assert "3 · entry 3 · Book: 1" in report
    assert WASLA + LAM + MEEM in report and ALEF + LAM + MEEM in report


def test_writing_replaces_only_the_marked_section(tmp_path: Path) -> None:
    packet = tmp_path / "packet.md"
    packet.write_text(f"before\n\n{START}\nold\n{END}\n\nafter\n", encoding="utf-8")
    write_section(packet, f"{START}\nnew\n{END}\n")
    assert packet.read_text(encoding="utf-8") == f"before\n\n{START}\nnew\n{END}\n\nafter\n"


def test_writing_needs_the_markers(tmp_path: Path) -> None:
    packet = tmp_path / "packet.md"
    packet.write_text("no markers here\n", encoding="utf-8")
    with pytest.raises(SourceError, match="markers"):
        write_section(packet, f"{START}\nnew\n{END}\n")
    assert packet.read_text(encoding="utf-8") == "no markers here\n"


def test_the_real_recordings_cover_every_name_and_every_phrase(capsys: pytest.CaptureFixture[str]) -> None:
    assert main([]) == 0
    report = capsys.readouterr().out
    assert report.count("\n| ") > 99 * 3
    for item in content_phrases(load_content(REPO)):
        assert item.value in report
