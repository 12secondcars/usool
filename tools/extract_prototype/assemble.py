"""Turn extracted frames into content files' data: lessons, stages, the parity allowlist and the report."""

from __future__ import annotations

from dataclasses import dataclass, field
from pathlib import Path
from typing import Any

from build_content.framemap import FRAME_LESSONS, LESSON_FRAMES, TEMPLATES

from .data import path_stages, pending_lessons, word_id, words
from .dom import Frame, load
from .lessons import Extraction, content_column, default_minutes, extract, follows_school, inline, lines_of
from .plaintext import lines as frame_lines
from .plaintext import node_lines

PRAYER_TAB_KEEP = "Before every prayer"


@dataclass
class Assembled:
    lessons: dict[str, dict[str, Any]] = field(default_factory=dict)
    stages: dict[str, Any] = field(default_factory=dict)
    imams: list[dict[str, Any]] = field(default_factory=list)
    allowlist: list[dict[str, Any]] = field(default_factory=list)
    notes: list[str] = field(default_factory=list)


def _frame(prototype: Path, name: str) -> Frame:
    return load(prototype / f"{name}.dc.html")


def chip_index(word_list: list[dict[str, Any]]) -> dict[str, str]:
    return {word_id(w["translit"]): w["id"] for w in word_list}


def _chip_word(label: str, index: dict[str, str]) -> str | None:
    return index.get(word_id(label.split(" · ")[0]))


def _prayer_tab(ex: Extraction, frame: Frame) -> None:
    """Lesson 3.7's frame is the Prayer tab. Only its 'Before every prayer' list is lesson text; the rest is
    live data (times, qiblah, fasting, avoid times) or app UI, kept in the Toronto fixture instead."""
    for n, el in enumerate(content_column(frame).elements()):
        lines = node_lines(el, ex.scope)
        if not lines:
            continue
        if n == 0:
            ex.replaced.append(
                (
                    lines,
                    [],
                    "The Prayer tab's live header (place, date, Hijri date) and its How to pray "
                    "button give way to the lesson header",
                )
            )
        elif lines[0] == PRAYER_TAB_KEEP:
            items = [inline(li) for li in el.iter() if li.tag == "li"]
            ex.blocks.append({"type": "checklist", "title": lines[0], "items": items})
        else:
            ex.relocated.append(
                (lines, "Prayer tab live data or UI (kept in content/fixtures/toronto-2026-11-29.yaml)")
            )


def assemble(prototype: Path) -> Assembled:  # noqa: C901
    result = Assembled()
    stages = path_stages(_frame(prototype, "Path"))
    word_list = words(_frame(prototype, "Words"))
    index = chip_index(word_list)
    kickers: dict[int, str] = {}
    for lesson_id, frame_name in LESSON_FRAMES.items():
        frame = _frame(prototype, frame_name)
        if lesson_id == "3.7":
            ex = Extraction(lesson_id=lesson_id, frame=frame_name, scope=extract(frame, lesson_id).scope)
            _prayer_tab(ex, frame)
            ex.note(
                None,
                "the frame is the Prayer tab; its five prayer descriptions (script data P) contain live "
                "times, so they stay in the Toronto fixture until they are templated (TODO(content))",
            )
        else:
            ex = extract(frame, lesson_id)
        stage_num, order = (int(x) for x in lesson_id.split("."))
        path_lesson = stages[stage_num - 1]["lessons"][order - 1]
        header = ex.header
        title = header.title if header else path_lesson["title"]
        if header:
            kickers.setdefault(stage_num, header.stage_label)
            if header.essential != path_lesson["essential"] and header.minutes is not None:
                ex.note(None, f"Essential differs: frame says {header.essential}, Path says {path_lesson['essential']}")
        lesson: dict[str, Any] = {
            "id": lesson_id,
            "stageId": str(stage_num),
            "order": order,
            "slug": word_id(path_lesson["title"]),
            "title": title,
        }
        if path_lesson["title"] != title:
            lesson["pathTitle"] = path_lesson["title"]
        minutes = header.minutes if header and header.minutes else default_minutes(lesson_id)
        if minutes is None:
            ex.note(None, "no read time in the frame or the Content Spec")
            minutes = 1
        lesson["minutes"] = minutes
        lesson["essential"] = path_lesson["essential"]
        lesson["template"] = TEMPLATES.get(lesson_id, "article")
        lesson["followsSchool"] = follows_school("\n".join(frame_lines(frame)))
        if ex.intro:
            lesson["intro"] = ex.intro
        if ex.chips:
            chips = []
            for label in ex.chips:
                wid = _chip_word(label, index)
                if wid is None:
                    ex.note(None, f"word chip {label!r} has no entry in Words (wordId left null); TODO(content)")
                chips.append({"wordId": wid, "label": label})
            lesson["wordIds"] = [c["wordId"] for c in chips if c["wordId"]]
            lesson["wordChips"] = chips
        if ex.reflect:
            lesson["reflect"] = ex.reflect
        if ex.check_in:
            lesson["checkInId"] = lesson_id
        elif ex.next_label:
            target = (ex.next_href or "").removesuffix(".dc.html")
            lesson["next"] = {"label": ex.next_label}
            if target in FRAME_LESSONS:
                lesson["next"]["lessonId"] = FRAME_LESSONS[target]
        else:
            ex.note(None, "no Next button in the frame")
        lesson["blocks"] = [dict(b, id=f"b{i}") for i, b in enumerate(ex.blocks, start=1)]
        if ex.key_points:
            lesson["keyPoints"] = ex.key_points
        result.lessons[lesson_id] = lesson
        if ex.imams:
            result.imams = [{**vars(i), "schoolName": i.school_name} for i in ex.imams]
            for imam in result.imams:
                del imam["school_name"]
        if header is None:
            kickers.setdefault(stage_num, stages[stage_num - 1]["title"])
        _allowlist(result, ex, lesson, stages, kickers)
        result.notes.extend(ex.notes)
    result.stages = {
        "stages": [
            {
                "id": str(s["num"]),
                "num": s["num"],
                "dimLabel": s["dimLabel"],
                "title": s["title"],
                "kicker": kickers.get(s["num"], s["title"]),
                "about": s["about"],
                "dimension": s["dimension"],
                "lessonIds": [f"{s['num']}.{i}" for i in range(1, len(s["lessons"]) + 1)],
            }
            for s in stages
        ],
        "pending": pending_lessons(),
    }
    return result


def _allowlist(
    result: Assembled, ex: Extraction, lesson: dict[str, Any], stages: list[dict[str, Any]], kickers: dict[int, str]
) -> None:
    review = f"content/reviews/{ex.lesson_id}.yaml"
    header = ex.header
    stage_num, order = lesson_and_stage(ex.lesson_id)
    count = len(stages[stage_num - 1]["lessons"])
    rendered = [
        f"Stage {stage_num} · {kickers[stage_num]} · Lesson {order} of {count}",
        lesson["title"],
        f"{lesson['minutes']} min read" + (" · Essential" if lesson["essential"] else ""),
    ]
    if header and (header.count is None or header.minutes is None):
        frame_kicker = f"Stage {header.stage} · {header.stage_label} · Lesson {header.order}"
        if header.count is not None:
            frame_kicker += f" of {header.count}"
        reasons = []
        if header.count is None:
            reasons.append("the kicker says which lesson of how many, from the stage data")
            if ex.lesson_id == "1.3":
                reasons.append("PRD §9 deviation 6: lesson 1.3 is lesson 3 of 4")
        if header.minutes is None:
            reasons.append("the frame shows no read time; the header shows the Content Spec §1.1 value")
        result.allowlist.append(
            {
                "lessonId": ex.lesson_id,
                "kind": "replaced",
                "prototype": [frame_kicker, header.title],
                "content": rendered if header.minutes is None else rendered[:2],
                "reason": "Lesson header (PRD §6.5): " + "; ".join(reasons),
                "reviewRecord": review,
            }
        )
    for proto, _content, reason in ex.replaced:
        result.allowlist.append(
            {
                "lessonId": ex.lesson_id,
                "kind": "replaced",
                "prototype": proto,
                "content": rendered,
                "reason": reason,
                "reviewRecord": review,
            }  # fmt: skip
        )
    for lines, reason in ex.moved:
        result.allowlist.append(
            {
                "lessonId": ex.lesson_id,
                "kind": "relocated",
                "prototype": lines,
                "content": lines,
                "reason": reason,
                "reviewRecord": review,
            }  # fmt: skip
        )
    for lines, reason, decision in ex.removed:
        result.allowlist.append(
            {
                "lessonId": ex.lesson_id,
                "kind": "removed",
                "prototype": lines,
                "reason": reason,
                "decision": decision,
                "reviewRecord": review,
            }  # fmt: skip
        )
    for lines, reason in ex.relocated:
        result.allowlist.append(
            {
                "lessonId": ex.lesson_id,
                "kind": "relocated",
                "prototype": lines,
                "reason": reason,
                "reviewRecord": review,
            }
        )


def lesson_and_stage(lesson_id: str) -> tuple[int, int]:
    stage, order = lesson_id.split(".")
    return int(stage), int(order)


__all__ = ["Assembled", "assemble", "lines_of"]
