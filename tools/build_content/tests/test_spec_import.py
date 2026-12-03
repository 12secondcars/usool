"""G1-29, G1-30: lessons 1.1 and 1.2 and the 12 check-ins are copied from docs/09 by a script, never typed.

The parity tests below read the doc and the produced files independently of the script's own parser: both sides
are reduced to plain text (markup and the " · " separators removed, whitespace squashed) and compared.
"""

from __future__ import annotations

import re
import shutil
from pathlib import Path

import pytest
import yaml

from build_content import checks, expected, quran, reviews, spec_import
from build_content.loader import load_content
from build_content.render import plain, render_lesson
from build_content.schema import LessonFields

REPO = Path(__file__).resolve().parents[3]
DOC = (REPO / "docs" / "09-content-spec.md").read_text(encoding="utf-8")
ESSENTIAL_ORDER = ["1.3", "2.1", "2.2", "3.2", "3.3", "3.4", "3.5", "3.7", "5.7", "6.2", "7.2", "7.5"]


def squash(text: str) -> str:
    text = re.sub(r"[·✓]", " ", text)
    return re.sub(r"\s+", " ", text).strip()


def doc_section(start: str, end: str) -> str:
    a = DOC.index(start)
    return DOC[a : DOC.index(end, a)]


# --- lessons ---------------------------------------------------------------------------------------------


def lesson_doc_text(section: str) -> str:
    """The section as the lesson screen shows it: markup, directives, field labels and the heading removed."""
    out = []
    for line in section.splitlines()[1:]:
        if line.startswith(("**English renderings", ":::quran", ":::keypoints", ":::")) or not line.strip():
            continue
        line = re.sub(r"^\*\*(Kicker|Intro|Button):\*\* ", "", line)
        line = re.sub(r"^\*\*(Words from this lesson|Reflect):\*\* ", r"\1 ", line)
        line = re.sub(r"^en: ", "", line)
        line = re.sub(r"^- ", "", line)
        out.append(plain(line))
    return squash(" ".join(out))


def lesson_file_text(root: Path, lesson_id: str) -> str:
    content = load_content(root)
    lesson = content.lessons[lesson_id]
    blocks = [b.model_copy(update={"ar": ""}) if b.type == "quran" else b for b in lesson.blocks]
    bare = LessonFields.model_construct(**{**dict(lesson), "blocks": blocks})
    stage = next(s for s in content.stages.stages if s.id == lesson.stage_id) if content.stages else None
    assert stage is not None
    lines = render_lesson(bare, stage)
    key_points = lines.index("Key points")
    lines = [*lines[:key_points], *lines[key_points + 1 :]]
    del lines[1:3]  # title and "n min read": checked against the doc heading below
    return squash(" ".join(lines))


@pytest.mark.parametrize(
    ("lesson_id", "start", "end"),
    [("1.1", "### 4.1 ", "### 4.2 "), ("1.2", "### 4.2 ", "---")],
)
def test_lesson_text_equals_the_doc_section(lesson_id: str, start: str, end: str) -> None:
    section = doc_section(start, end)
    assert lesson_file_text(REPO, lesson_id) == lesson_doc_text(section)


@pytest.mark.parametrize(
    ("lesson_id", "start", "title", "minutes"),
    [("1.1", "### 4.1 ", "Advice for the journey", 5), ("1.2", "### 4.2 ", "The human story", 7)],
)
def test_lesson_heading_gives_title_and_read_time(lesson_id: str, start: str, title: str, minutes: int) -> None:
    heading = DOC[DOC.index(start) :].splitlines()[0]
    assert heading.endswith(f"{title} · {minutes} min read")
    lesson = load_content(REPO).lessons[lesson_id]
    assert (lesson.title, lesson.minutes) == (title, minutes)


def test_quran_blocks_carry_only_their_reference_never_arabic() -> None:
    for lesson_id, refs in {
        "1.1": ["Quran 2:185", "Quran 2:286"],
        "1.2": ["Quran 51:56", "Quran 6:164", "Quran 67:2"],
    }.items():
        text = (REPO / "content" / "lessons" / f"{lesson_id}.md").read_text(encoding="utf-8")
        assert not re.search(r"[؀-ۿ]", text), "no Arabic is typed in the new lesson files"
        assert re.findall(r"^ref: (Quran [\d:]+)$", text, re.M) == refs
        lesson = load_content(REPO).lessons[lesson_id]
        assert [b.ref for b in lesson.blocks if b.type == "quran"] == refs


def test_front_matter_follows_the_doc_example() -> None:
    lessons = load_content(REPO).lessons
    for lesson_id, slug, nxt in (("1.1", "advice-for-the-journey", "1.2"), ("1.2", "the-human-story", "1.3")):
        lesson = lessons[lesson_id]
        assert (lesson.stage_id, lesson.slug, lesson.template, lesson.follows_school) == ("1", slug, "article", "all")
        assert lesson.essential is False and lesson.next is not None and lesson.next.lesson_id == nxt
        assert lesson.check_in_id is None  # check-ins for 1.1 and 1.2 are Phase 2


def test_word_chips_follow_the_words_line_and_link_only_existing_words() -> None:
    lessons = load_content(REPO).lessons
    assert [(c.word_id, c.label) for c in lessons["1.1"].word_chips or []] == [
        ("fard", "Fard · required"),
        ("shahadah", "Shahadah · testimony"),
        ("sunnah", "Sunnah · the Prophetic Way"),
        ("masjid", "Masjid · mosque"),
    ]
    assert [c.word_id for c in lessons["1.2"].word_chips or []] == ["fitrah", "nabi", "rasul", "akhirah"]


def test_the_script_is_idempotent_and_matches_the_committed_files(tmp_path: Path) -> None:
    out = spec_import.build_files(REPO)
    assert sorted(p.relative_to(REPO).as_posix() for p in out) == sorted(
        ["content/lessons/1.1.md", "content/lessons/1.2.md", *(f"content/checkins/{i}.yaml" for i in ESSENTIAL_ORDER)]
    )
    for path, text in out.items():
        assert path.read_text(encoding="utf-8") == text, path
    root = tmp_path / "repo"
    shutil.copytree(REPO / "content", root / "content", ignore=shutil.ignore_patterns("build"))
    (root / "docs").mkdir()
    shutil.copyfile(REPO / "docs" / "09-content-spec.md", root / "docs" / "09-content-spec.md")
    assert sorted(spec_import.write_files(root)) == sorted(p.relative_to(REPO) for p in out)


def test_a_changed_doc_changes_the_output_and_a_broken_doc_is_refused(tmp_path: Path) -> None:
    root = tmp_path / "repo"
    shutil.copytree(REPO / "content", root / "content", ignore=shutil.ignore_patterns("build"))
    (root / "docs").mkdir()
    doc = REPO / "docs" / "09-content-spec.md"
    (root / "docs" / "09-content-spec.md").write_text(
        doc.read_text(encoding="utf-8").replace("Small and steady", "SMALL"), encoding="utf-8"
    )
    assert spec_import.build_files(root) != spec_import.build_files(REPO)
    broken = doc.read_text(encoding="utf-8").replace(
        "**Pass message:** Alhamdulillah. Small manners", "**Pass:** Alhamdulillah. Small manners"
    )
    (root / "docs" / "09-content-spec.md").write_text(broken, encoding="utf-8")
    with pytest.raises(spec_import.SpecError, match="unexpected line"):
        spec_import.build_files(root)
    no_tick = doc.read_text(encoding="utf-8").replace("**Wa ʿalaykumus-salam ✓**", "Wa ʿalaykumus-salam")
    (root / "docs" / "09-content-spec.md").write_text(no_tick, encoding="utf-8")
    with pytest.raises(spec_import.SpecError, match="correct answer"):
        spec_import.build_files(root)


# --- check-ins -------------------------------------------------------------------------------------------


def checkin_sections() -> dict[str, str]:
    block = doc_section("## 5. Check-ins", "---")
    parts = re.split(r"^### 5\.\d+ · ", block, flags=re.M)[1:]
    return {part.split(" ", 1)[0]: part for part in parts}


def checkin_doc_text(section: str) -> str:
    out = []
    for line in section.splitlines()[1:]:
        match = re.match(r"^\d\. \*\*(.+?)\.\*\* (.*)$", line)
        if match:
            rest = re.sub(r" \(prototype\)$", "", match.group(2)).replace("*Why:* ", "")
            out.append(plain(f"{match.group(1)}. {rest}"))
        elif line.startswith("**Pass message:**"):
            out.append(line.removeprefix("**Pass message:** "))
    return squash(" ".join(out))


def checkin_file_text(path: Path) -> str:
    data = yaml.safe_load(path.read_text(encoding="utf-8"))
    out = []
    for q in data["questions"]:
        out.append(f"{q['topic']}. {q['prompt']} {' '.join(q['options'])} {q['why']}")
    out.append(data["passMessage"])
    return squash(" ".join(out))


def test_there_are_twelve_sections_in_the_doc_and_twelve_files() -> None:
    sections = checkin_sections()
    assert sorted(sections) == sorted(ESSENTIAL_ORDER)
    files = sorted(p.stem for p in (REPO / "content" / "checkins").glob("*.yaml"))
    assert files == sorted(ESSENTIAL_ORDER)


@pytest.mark.parametrize("lesson_id", ESSENTIAL_ORDER)
def test_checkin_text_equals_the_doc_section(lesson_id: str) -> None:
    section = checkin_sections()[lesson_id]
    path = REPO / "content" / "checkins" / f"{lesson_id}.yaml"
    assert checkin_file_text(path) == checkin_doc_text(section)


@pytest.mark.parametrize("lesson_id", ESSENTIAL_ORDER)
def test_checkin_answer_is_the_ticked_option(lesson_id: str) -> None:
    section = checkin_sections()[lesson_id]
    ticked = []
    for line in section.splitlines():
        if re.match(r"^\d\. ", line):
            match = re.search(r"\*\*([^*]+?) ✓\*\*", line)
            assert match, line
            ticked.append(plain(match.group(1)))
    data = yaml.safe_load((REPO / "content" / "checkins" / f"{lesson_id}.yaml").read_text(encoding="utf-8"))
    assert data["id"] == data["lessonId"] == lesson_id
    assert [q["options"][q["answer"]] for q in data["questions"]] == ticked
    assert all(len(q["options"]) in (3, 4) for q in data["questions"]) and len(data["questions"]) == 3


def test_checkin_for_1_3_is_the_spec_version_and_replaces_the_prototype_quiz_file() -> None:
    content = load_content(REPO)
    ones = [c for c in content.check_ins if c.id == "1.3"]
    assert len(ones) == 1
    assert [q.topic for q in ones[0].questions] == ["The three dimensions", "The story", "Why all three matter"]
    assert content.superseded == ["content/quiz-1.3.yaml"]
    assert (REPO / "content" / "quiz-1.3.yaml").exists()  # read-only: verify_g0 still requires it
    assert any("quiz-1.3.yaml" in n for n in checks.ct10_check_ins(content).notes)


def test_the_twelve_checkins_are_the_twelve_essential_lessons() -> None:
    content = load_content(REPO)
    essential = sorted(lesson_id for lesson_id, lesson in content.lessons.items() if lesson.essential)
    assert essential == sorted(c.lesson_id for c in content.check_ins) == sorted(ESSENTIAL_ORDER)


# --- counts and review records ---------------------------------------------------------------------------


def test_ct2_counts_pass_at_full_g1_counts() -> None:
    """CT-2: 49 lessons, 12 essential, 58 words, 99 names, 3 x 8 tour stops, 12 check-ins of 3 questions."""
    assert expected.PHASE == "G1"
    result = checks.ct2_counts(load_content(REPO))
    assert result.ok, result.problems
    line = result.line()
    assert line.startswith("CT-2") and "PASS" in line and "49" in line
    assert "49 lessons" in line and "12 essential" in line and "58 words 16/25/17" in line
    assert "99 names" in line and "tour 3×8" in line and "check-ins 12 of 12" in line


def test_ct2_fails_when_a_new_lesson_is_missing() -> None:
    content = load_content(REPO)
    del content.lessons["1.2"]
    assert not checks.ct2_counts(content).ok


def test_review_records_for_1_1_and_1_2_list_the_spec_6_4_references() -> None:
    content = load_content(REPO)
    for lesson_id, wanted in (
        ("1.1", ["Sahih al-Bukhari 6464", "Sahih Muslim 121", "Quran 2:185, 2:286, 31:15"]),
        ("1.2", ["Quran 51:56, 2:30–31, 2:37, 6:164, 30:30, 16:36, 33:40, 67:2", "Sahih al-Bukhari 1385"]),
    ):
        record = content.reviews[lesson_id]
        assert record.status == "pending" and record.reviewed_by == [] and record.reviewed_at is None
        assert record.content_hash == content.lesson_hashes[lesson_id]
        listed = next(s for s in record.sources if s.startswith("Content Spec §6.4"))
        for ref in wanted:
            assert ref in listed, (lesson_id, ref)
        assert reviews.QURAN_AR in record.sources and reviews.HADITH in record.sources
        assert "Extracted verbatim from the prototype" not in (record.notes or "")
        assert "docs/09-content-spec.md" in (record.notes or "")


def test_exactly_49_pending_records_none_stale() -> None:
    records = sorted((REPO / "content" / "reviews").glob("*.yaml"))
    assert len(records) == 49
    result = checks.ct9_reviews(load_content(REPO))
    assert result.ok and "49/49 current; 49 pending" in result.summary


def test_review_records_are_created_only_through_the_mechanism(tmp_path: Path) -> None:
    root = tmp_path / "repo"
    shutil.copytree(REPO / "content", root / "content", ignore=shutil.ignore_patterns("build"))
    (root / "docs").mkdir()
    shutil.copyfile(REPO / "docs" / "09-content-spec.md", root / "docs" / "09-content-spec.md")
    before = (root / "content" / "reviews" / "1.1.yaml").read_text(encoding="utf-8")
    (root / "content" / "reviews" / "1.1.yaml").unlink()
    assert reviews.create_missing(root) == ["1.1"]
    assert (root / "content" / "reviews" / "1.1.yaml").read_text(encoding="utf-8") == before


def test_new_lessons_pass_the_style_checks_without_notes() -> None:
    result = checks.ct8_style(load_content(REPO))
    assert result.ok
    assert not [n for n in result.notes if n.startswith(("1.1 ", "1.2 "))]
    assert quran.QURAN_PLACEHOLDER not in "\n".join(result.problems)


def test_import_removes_the_imported_lessons_from_stages_pending_and_is_idempotent(tmp_path: Path) -> None:
    """G1-29: lessons 1.1 and 1.2 are no longer 'pending' in stages.yaml once the script has written them."""
    root = tmp_path / "repo"
    shutil.copytree(REPO / "content", root / "content", ignore=shutil.ignore_patterns("build"))
    (root / "docs").mkdir()
    shutil.copyfile(REPO / "docs" / "09-content-spec.md", root / "docs" / "09-content-spec.md")
    stages = root / "content" / "stages.yaml"
    committed = stages.read_text(encoding="utf-8")
    both = (
        "pending:\n"
        "- id: '1.1'\n  title: Advice for the journey\n  reason: No prototype frame; text is in docs/09 §4 (G1-29)\n"
        "- id: '1.2'\n  title: The human story\n  reason: No prototype frame; text is in docs/09 §4 (G1-29)\n"
    )
    other = "- id: '9.9'\n  title: Not imported\n  reason: Still waiting\n"
    stages.write_text(committed.replace("pending: []\n", both + other), encoding="utf-8")
    spec_import.write_files(root)
    assert stages.read_text(encoding="utf-8") == committed.replace("pending: []\n", "pending:\n" + other)
    stages.write_text(committed.replace("pending: []\n", both), encoding="utf-8")
    spec_import.write_files(root)
    assert stages.read_text(encoding="utf-8") == committed
    spec_import.write_files(root)
    assert stages.read_text(encoding="utf-8") == committed
