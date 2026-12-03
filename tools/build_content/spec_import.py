"""Copy lessons 1.1 and 1.2 (Content Spec §4) and the 12 Essential check-ins (§5) into the content file format.

    cd tools && uv run python -m build_content import-spec

This script only slices ``docs/09-content-spec.md`` and moves its text, byte for byte, into
``content/lessons/<id>.md`` and ``content/checkins/<id>.yaml``. It never rewords, reorders or "fixes" anything:
the markup around the text (``**Heading**``, ``:::quran``, ``✓``) is what it reads, and the editorial markers
that are not content (``(prototype)`` after a check-in explanation, the closing note about renderings) are the
only things it drops. A doc that doesn't have the expected shape is refused with a ``SpecError``.

Quran Arabic is never read or typed here: a quran block gets its ``ref`` and English, and the build fills the
Arabic from the pinned snapshot (``quran.fill_quran_blocks``).
"""

from __future__ import annotations

import re
from pathlib import Path
from typing import Any

import yaml

from .lessonfile import dump_yaml, dumps, loads
from .schema import SLUG_RE

DOC = Path("docs") / "09-content-spec.md"
LESSON_SECTIONS = ("4.1", "4.2")
_CHECKIN_NOTE = "The prototype's three questions are redistributed"
_NOTE_PREFIX = "**English renderings"
_HEADING_LINE = re.compile(r"^\*\*([^*]+)\*\*$")
_LABELLED = re.compile(r"^\*\*(Kicker|Intro|Words from this lesson|Reflect|Button):\*\* (.+)$")
_QUESTION = re.compile(r"^(\d)\. \*\*(.+?)\.\*\* (.+)$")
_TICKED = re.compile(r"^\*\*(.+) ✓\*\*$")


class SpecError(ValueError):
    pass


def _section(doc: str, heading: str) -> list[str]:
    """The lines of the ``### <heading>...`` section, heading line first, up to the next heading or rule."""
    lines = doc.splitlines()
    start = next((i for i, line in enumerate(lines) if line.startswith(f"### {heading}")), None)
    if start is None:
        raise SpecError(f"section {heading} not found in {DOC}")
    end = start + 1
    while end < len(lines) and not lines[end].startswith(("### ", "## ", "---")):
        end += 1
    return lines[start:end]


# --- lessons ---------------------------------------------------------------------------------------------


def _titles(root: Path) -> dict[str, str]:
    titles: dict[str, str] = {}
    for path in (root / "content" / "lessons").glob("*.md"):
        front = loads(path.read_text(encoding="utf-8"))
        titles[str(front["id"])] = str(front["title"])
    return titles


def _word_ids(root: Path) -> set[str]:
    data = yaml.safe_load((root / "content" / "words.yaml").read_text(encoding="utf-8"))
    return {str(w["id"]) for w in data["words"]}


def _stage(root: Path, stage_id: str) -> dict[str, Any]:
    data = yaml.safe_load((root / "content" / "stages.yaml").read_text(encoding="utf-8"))
    stage: dict[str, Any] = next(s for s in data["stages"] if s["id"] == stage_id)
    return stage


def _chips(line: str, word_ids: set[str]) -> list[dict[str, Any]]:
    """'Fard · required · Shahadah · testimony' is two chips: each label is a term and its gloss."""
    parts = line.split(" · ")
    if len(parts) % 2:
        raise SpecError(f"words line has an odd number of parts: {line!r}")
    chips = []
    for term, gloss in zip(parts[::2], parts[1::2], strict=True):
        word_id = term.lower()
        chips.append({"wordId": word_id if word_id in word_ids else None, "label": f"{term} · {gloss}"})
    return chips


def _lesson(root: Path, section: list[str], titles: dict[str, str], word_ids: set[str]) -> dict[str, Any]:
    heading = re.match(r"^### 4\.\d Lesson (\d\.\d) · (.+) · (\d+) min read$", section[0])
    if not heading:
        raise SpecError(f"unexpected lesson heading: {section[0]!r}")
    lesson_id, title, minutes = heading.group(1), heading.group(2), int(heading.group(3))
    stage_id, order = lesson_id.split(".")
    lesson: dict[str, Any] = {
        "id": lesson_id,
        "stageId": stage_id,
        "order": int(order),
        "slug": SLUG_RE.sub("-", title.lower()).strip("-"),
        "title": title,
        "minutes": minutes,
        "essential": False,
        "template": "article",
        "followsSchool": "all",
    }
    blocks: list[dict[str, Any]] = []
    lines = section[1:]
    i = 0
    while i < len(lines):
        line = lines[i]
        i += 1
        if not line.strip() or line.startswith(_NOTE_PREFIX):
            continue
        labelled = _LABELLED.match(line)
        if labelled:
            _labelled(lesson, titles, word_ids, root, labelled.group(1), labelled.group(2))
        elif line.startswith(":::quran"):
            ref = re.match(r'^:::quran ref="(\d{1,3}:\d{1,3}(?:[–-]\d{1,3})?)"$', line)
            if not ref or not lines[i].startswith("en: ") or lines[i + 1] != ":::":
                raise SpecError(f"lesson {lesson_id}: malformed quran block near {line!r}")
            blocks.append({"type": "quran", "id": "", "ref": f"Quran {ref.group(1)}", "en": lines[i][4:]})
            i += 2
        elif line == ":::keypoints":
            points = []
            while lines[i] != ":::":
                if not lines[i].startswith("- "):
                    raise SpecError(f"lesson {lesson_id}: key point without '- ': {lines[i]!r}")
                points.append(lines[i][2:])
                i += 1
            i += 1
            lesson["keyPoints"] = points
        elif line.startswith(":::"):
            raise SpecError(f"lesson {lesson_id}: unsupported directive {line!r}")
        elif _HEADING_LINE.match(line):
            blocks.append({"type": "heading", "id": "", "level": 2, "text": line[2:-2]})
        else:
            blocks.append({"type": "paragraph", "id": "", "text": line})
    lesson["blocks"] = blocks
    stage = _stage(root, stage_id)
    kicker = f"Stage {stage['num']} · {stage['kicker']} · Lesson {order} of {len(stage['lessonIds'])}"
    if lesson.pop("kicker") != kicker:
        raise SpecError(f"lesson {lesson_id}: the doc's kicker is not the one the stage data gives ({kicker!r})")
    for needed in ("intro", "wordIds", "reflect", "next", "keyPoints"):
        if needed not in lesson:
            raise SpecError(f"lesson {lesson_id}: no {needed} in the doc section")
    titles[lesson_id] = title
    return lesson


def _labelled(
    lesson: dict[str, Any], titles: dict[str, str], word_ids: set[str], root: Path, label: str, value: str
) -> None:
    if label == "Kicker":
        lesson["kicker"] = value
    elif label == "Intro":
        lesson["intro"] = value
    elif label == "Reflect":
        lesson["reflect"] = value
    elif label == "Words from this lesson":
        chips = _chips(value, word_ids)
        lesson["wordChips"] = chips
        lesson["wordIds"] = [c["wordId"] for c in chips if c["wordId"]]
    else:  # Button: "Next: <title of the next lesson>"
        wanted = value.removeprefix("Next: ")
        target = [lesson_id for lesson_id, title in {**_titles(root), **titles}.items() if title == wanted]
        if not value.startswith("Next: ") or len(target) != 1:
            raise SpecError(f"lesson {lesson['id']}: can't find the lesson named by the button {value!r}")
        lesson["next"] = {"lessonId": target[0], "label": value}


# --- check-ins -------------------------------------------------------------------------------------------


def _question(match: re.Match[str], lesson_id: str) -> dict[str, Any]:
    topic, rest = match.group(2), match.group(3)
    parts = rest.split(" · ")
    if len(parts) < 4 or not parts[-1].startswith("*Why:* "):
        raise SpecError(f"check-in {lesson_id} question {match.group(1)}: expected prompt, options and *Why:*")
    why = parts[-1].removeprefix("*Why:* ").removesuffix(" (prototype)")
    options: list[str] = []
    answers: list[int] = []
    for option in parts[1:-1]:
        ticked = _TICKED.match(option)
        if ticked:
            answers.append(len(options))
            options.append(ticked.group(1))
        else:
            options.append(option)
    if len(answers) != 1:
        raise SpecError(f"check-in {lesson_id} question {match.group(1)}: needs exactly one correct answer (✓)")
    return {"topic": topic, "prompt": parts[0], "options": options, "answer": answers[0], "why": why}


def _checkin(section: list[str]) -> dict[str, Any]:
    heading = re.match(r"^### 5\.\d+ · (\d\.\d) .+$", section[0])
    if not heading:
        raise SpecError(f"unexpected check-in heading: {section[0]!r}")
    lesson_id = heading.group(1)
    questions: list[dict[str, Any]] = []
    pass_message = None
    for line in section[1:]:
        question = _QUESTION.match(line)
        if question:
            questions.append(_question(question, lesson_id))
        elif line.startswith("**Pass message:** "):
            pass_message = line.removeprefix("**Pass message:** ")
        elif line.strip() and not line.startswith(_CHECKIN_NOTE):
            raise SpecError(f"check-in {lesson_id}: unexpected line {line!r}")
    if pass_message is None:
        raise SpecError(f"check-in {lesson_id}: no pass message")
    if len(questions) != 3:
        raise SpecError(f"check-in {lesson_id}: {len(questions)} questions, expected 3")
    return {"id": lesson_id, "lessonId": lesson_id, "questions": questions, "passMessage": pass_message}


# --- output ----------------------------------------------------------------------------------------------


def build_files(root: Path) -> dict[Path, str]:
    """{absolute path: file text} for lessons 1.1, 1.2 and the 12 check-ins. Writes nothing."""
    doc = (root / DOC).read_text(encoding="utf-8")
    words = _word_ids(root)
    out: dict[Path, str] = {}
    titles: dict[str, str] = {}  # the doc's own lessons, so 1.1's button can name 1.2
    for heading in LESSON_SECTIONS:
        match = re.match(r"^### 4\.\d Lesson (\d\.\d) · (.+) · \d+ min read$", _section(doc, heading)[0])
        if match:
            titles[match.group(1)] = match.group(2)
    for heading in LESSON_SECTIONS:
        lesson = _lesson(root, _section(doc, heading), titles, words)
        out[root / "content" / "lessons" / f"{lesson['id']}.md"] = dumps(lesson)
    check_in_headings = re.findall(r"^### (5\.\d+) · ", doc, flags=re.M)
    for heading in check_in_headings:
        check_in = _checkin(_section(doc, f"{heading} · "))
        note = f"# Copied from docs/09-content-spec.md §{heading} by tools/build_content/spec_import.py (G1-30).\n"
        note += "# Changes to meaning go through the content gate (CLAUDE.md rule 1).\n"
        out[root / "content" / "checkins" / f"{check_in['id']}.yaml"] = note + dump_yaml(check_in)
    if len(check_in_headings) != 12:
        raise SpecError(f"{len(check_in_headings)} check-in sections in {DOC}, expected 12")
    return out


def _drop_pending(root: Path, imported: set[str]) -> None:
    """Remove the imported lessons from ``pending`` in stages.yaml (they are no longer waiting for text).
    Only the tail of the file after ``pending:`` is rewritten; idempotent."""
    path = root / "content" / "stages.yaml"
    if not path.exists():
        return
    text = path.read_text(encoding="utf-8")
    head, marker, _ = text.partition("\npending:")
    if not marker:
        return
    pending = yaml.safe_load(text)["pending"]
    kept = [entry for entry in pending if entry["id"] not in imported]
    if len(kept) == len(pending):
        return
    tail = "pending: []\n" if not kept else "pending:\n" + dump_yaml(kept)
    path.write_text(head + "\n" + tail, encoding="utf-8")


def write_files(root: Path) -> list[Path]:
    """Write the files; returns their paths relative to ``root``."""
    written = []
    for path, text in build_files(root).items():
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8")
        written.append(path.relative_to(root))
    _drop_pending(root, {p.stem for p in written if p.parent.name == "lessons"})
    return written
