"""Render a lesson to plain text in the order the lesson screen shows it (PRD §6.5), for CT-11 parity.

Labels the app draws around content (``Key points``, ``Words from this lesson``, ``Reflect``, the four-school
chips, the header kicker and read time) are rendered from the data the same way the prototype shows them.
"""

from __future__ import annotations

import re
from collections.abc import Iterable, Sequence
from typing import Any

from .schema import Imam, LessonFields, Phrase, Stage

SCHOOL_LABELS = {"hanafi": "Hanafi", "maliki": "Maliki", "shafii": "Shafiʿi", "hanbali": "Hanbali"}
TAG_LABELS = {"essential": "Essential", "recommended": "Recommended"}
_BOLD = re.compile(r"\*\*(.+?)\*\*", re.S)
_ITALIC = re.compile(r"\*(.+?)\*", re.S)


def plain(text: str) -> str:
    """Drop the inline **bold** / *italic* markers."""
    return _ITALIC.sub(r"\1", _BOLD.sub(r"\1", text))


def _lines(*values: str | None) -> list[str]:
    out: list[str] = []
    for value in values:
        if value:
            out.extend(plain(value).split("\n"))
    return out


def _phrase(p: Phrase | dict[str, Any]) -> list[str]:
    data = p if isinstance(p, dict) else p.model_dump()
    return _lines(data.get("title"), data["ar"], data.get("translit"), data["en"], data.get("source"))


def render_block(block: Any, imams: Sequence[Imam]) -> list[str]:  # noqa: C901 (one case per block type)
    kind = block.type
    if kind == "heading":
        return _lines(block.kicker, block.text)
    if kind == "paragraph":
        return _lines(block.text)
    if kind in ("list", "recipients"):
        return _lines(block.title, *block.items)
    if kind == "phrase":
        return _phrase(block.model_dump())
    if kind == "quran":
        return _lines(block.title, block.subtitle, block.intro, block.ar, block.translit, block.en)
    if kind == "quote":
        return _lines(block.text, block.ref)
    if kind == "steps":
        out = _lines(block.title)
        for step in block.steps:
            if step.label:
                out += _lines(step.label, step.title, step.body)
            else:
                out += _lines(str(step.n), step.title, step.count, TAG_LABELS.get(step.tag or ""), step.body)
            for phrase in [step.phrase, *(step.phrases or [])]:
                if phrase:
                    out += _phrase(phrase)
            out += _lines(step.note, *(step.notes or []))
        return out
    if kind == "checklist":
        return _lines(block.title, *block.items)
    if kind == "table":
        cells = [cell for row in block.rows for cell in row]
        return _lines(block.title, *block.columns, *cells, block.note)
    if kind == "schoolDiff":
        out = _lines("The four schools", block.title) if block.title else []
        out += _lines(block.topic)
        for row in block.rows:
            out += [SCHOOL_LABELS[s] for s in row.schools] + _lines(row.text)
        return out
    if kind == "callout":
        return _lines(block.title, block.text)
    if kind == "imams":
        out = []
        for imam in imams:
            out += _lines(imam.school_name, imam.ar, imam.name, imam.dates, imam.text)
        return out
    if kind == "link":
        return _lines(block.label)
    if kind == "terms":
        out = _lines(block.title)
        for item in block.items:
            out += _lines(item.ar, item.term, f"· {item.gloss}" if item.gloss else None, item.text)
        return out
    return []  # nisab, zakatCalculator: widgets whose text is UI and live data


def header(lesson: LessonFields, stage: Stage) -> list[str]:
    kicker = f"Stage {stage.num} · {stage.kicker} · Lesson {lesson.order} of {len(stage.lesson_ids)}"
    return [kicker, lesson.title, f"{lesson.minutes} min read" + (" · Essential" if lesson.essential else "")]


def render_lesson(lesson: LessonFields, stage: Stage, imams: Sequence[Imam] = ()) -> list[str]:
    out = header(lesson, stage) + _lines(lesson.intro)
    for block in lesson.blocks:
        out += render_block(block, imams)
    if lesson.key_points:
        out += ["Key points", *_lines(*lesson.key_points)]
    if lesson.word_chips:
        out += ["Words from this lesson", *(chip.label for chip in lesson.word_chips)]
    if lesson.reflect:
        out += ["Reflect", *_lines(lesson.reflect)]
    if lesson.check_in_id:
        out.append("Check your understanding")
    elif lesson.next:
        out += _lines(lesson.next.label)
    return out


def squash(lines: Iterable[str]) -> str:
    """Whitespace-normalised form used by the parity comparison: every run of whitespace (line breaks
    included) becomes one space."""
    return re.sub(r"[ \t\n\r\f\v]+", " ", " ".join(lines)).strip()
