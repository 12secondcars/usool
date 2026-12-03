"""G0-26 golden test (Belief1 -> 2.1) and G0-27 parity over all 47 lesson frames (CT-11)."""

from __future__ import annotations

from pathlib import Path

import pytest

from build_content.framemap import LESSON_FRAMES, route
from build_content.lessonfile import dumps
from build_content.parity import check_lesson
from build_content.render import render_lesson
from build_content.schema import AllowlistEntry, Imam, LessonFields, Stage
from extract_prototype.assemble import Assembled, assemble
from extract_prototype.dom import load, parse
from extract_prototype.lessons import extract, inline
from extract_prototype.plaintext import lines

REPO = Path(__file__).resolve().parents[3]
PROTOTYPE = REPO / "prototype"
GOLDEN = Path(__file__).parent / "golden"


@pytest.fixture(scope="module")
def assembled() -> Assembled:
    return assemble(PROTOTYPE)


def test_belief1_matches_the_hand_checked_golden_file(assembled: Assembled) -> None:
    lesson = LessonFields.model_validate(assembled.lessons["2.1"])
    assert dumps(lesson.model_dump(exclude_none=True)) == (GOLDEN / "2.1.md").read_text(encoding="utf-8")


def test_belief1_arabic_is_byte_for_byte(assembled: Assembled) -> None:
    source = (PROTOTYPE / "Belief1.dc.html").read_bytes()
    phrase = next(b for b in assembled.lessons["2.1"]["blocks"] if b["type"] == "phrase")
    assert phrase["ar"].encode("utf-8") in source


@pytest.mark.parametrize("lesson_id", list(LESSON_FRAMES), ids=list(LESSON_FRAMES))
def test_ct11_parity_for_every_prototype_lesson(assembled: Assembled, lesson_id: str) -> None:
    lesson = LessonFields.model_validate(assembled.lessons[lesson_id])
    stages = {s["id"]: Stage.model_validate(s) for s in assembled.stages["stages"]}
    imams = [Imam.model_validate(i) for i in assembled.imams]
    entries = [AllowlistEntry.model_validate(e) for e in assembled.allowlist if e["lessonId"] == lesson_id]
    txt = lines(load(PROTOTYPE / f"{LESSON_FRAMES[lesson_id]}.dc.html"))
    result = check_lesson(lesson_id, txt, render_lesson(lesson, stages[lesson.stage_id], imams), entries)
    assert result.ok, result.message


def test_47_lessons_and_lesson_1_3_is_lesson_3_of_4(assembled: Assembled) -> None:
    assert len(assembled.lessons) == 47
    entry = next(e for e in assembled.allowlist if e["lessonId"] == "1.3")
    assert entry["content"][0] == "Stage 1 · Foundations · Lesson 3 of 4"
    assert assembled.stages["stages"][0]["lessonIds"] == ["1.1", "1.2", "1.3", "1.4"]
    assert [p["id"] for p in assembled.stages["pending"]] == ["1.1", "1.2"]


def test_lesson_3_13_loses_only_the_ask_a_teacher_button(assembled: Assembled) -> None:
    lesson = assembled.lessons["3.13"]
    assert not any(b.get("label") == "Ask a teacher" for b in lesson["blocks"])
    removed = [e for e in assembled.allowlist if e["kind"] == "removed"]
    assert [(e["lessonId"], e["prototype"], e["decision"]) for e in removed] == [("3.13", ["Ask a teacher"], "H-15")]
    assert any("ask a teacher you trust" in b.get("text", "") for b in lesson["blocks"])


def test_every_allowlist_entry_cites_its_review_record(assembled: Assembled) -> None:
    for e in assembled.allowlist:
        assert e["reviewRecord"] == f"content/reviews/{e['lessonId']}.yaml"


def test_imams_and_steps(assembled: Assembled) -> None:
    assert [i["school"] for i in assembled.imams] == ["hanafi", "maliki", "shafii", "hanbali"]
    wudu = [b for b in assembled.lessons["3.3"]["blocks"] if b["type"] == "steps"]
    assert len(wudu[0]["steps"]) == 9 and wudu[0]["steps"][0]["tag"] == "essential"
    prayer = [b for b in assembled.lessons["3.5"]["blocks"] if b["type"] == "steps"]
    assert len(prayer[0]["steps"]) == 12 and prayer[0]["steps"][3]["posture"] == "bowing"


def test_inline_keeps_emphasis_and_separates_boxes() -> None:
    frame = parse(
        "<html><body><x-dc><p>a <em>b</em> <strong>c</strong></p><div><span>x</span><span>y</span></div>"
        "</x-dc></body></html>"
    )
    p = next(n for n in frame.root.iter() if n.tag == "p")
    div = next(n for n in frame.root.iter() if n.tag == "div")
    assert inline(p) == "a *b* **c**"
    assert inline(div) == "x\ny"


def test_routes() -> None:
    assert route("Belief2.dc.html") == "lesson:2.2"
    assert route("Names.dc.html") == "names"
    assert route("Unknown.dc.html") == "frame:Unknown"


def test_extract_notes_inline_links() -> None:
    ex = extract(load(PROTOTYPE / "Prayer.dc.html"), "3.5")
    assert any("inline link to qiblah" in n for n in ex.notes)
