"""PRD 6.13's content test: every issue on the Schools compared pages appears in at least one lesson's `schoolDiff`,
but the ʿAsr time, which Josh accepted on the page alone (H-51, 2 Jan 2027). No lesson or ruling text is typed here."""

from __future__ import annotations

import shutil
from pathlib import Path

from build_content.loader import Content, load_content

REPO = Path(__file__).resolve().parents[3]
ONLY_ON_THE_PAGE = {"When ʿAsr begins"}  # H-51: Today and the Prayer tab explain it in their own words


def issues_in_no_lesson(content: Content) -> set[str]:
    assert content.compared is not None
    in_lessons = {b.topic for lesson in content.lessons.values() for b in lesson.blocks if b.type == "schoolDiff"}
    issues = {i.topic for part in content.compared.parts for group in part.groups for i in group.issues}
    return issues - in_lessons


def test_every_issue_but_the_asr_time_is_in_a_lesson() -> None:
    assert issues_in_no_lesson(load_content(REPO)) == ONLY_ON_THE_PAGE


def test_an_issue_that_leaves_its_lesson_is_caught(tmp_path: Path) -> None:
    root = tmp_path / "repo"
    shutil.copytree(REPO / "content", root / "content", ignore=shutil.ignore_patterns("build"))
    lesson = root / "content" / "lessons" / "3.12.md"
    text = lesson.read_text(encoding="utf-8")
    assert ":::schoolDiff\ntopic: Witr\n" in text
    lesson.write_text(text.replace(":::schoolDiff\ntopic: Witr\n", ":::schoolDiff\ntopic: Not on the page\n"), "utf-8")
    assert issues_in_no_lesson(load_content(root)) == ONLY_ON_THE_PAGE | {"Witr"}
