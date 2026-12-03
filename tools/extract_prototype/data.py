"""Extract the non-lesson content: stages (Path), words, names, tour, heart, schools compared, the 1.3
check-in, and the Toronto snapshot used as a test fixture. Text is copied verbatim from markup or script data.
"""

from __future__ import annotations

import re
import unicodedata
from typing import Any

from build_content.framemap import PENDING_LESSONS, route

from .dom import Frame, Node, body
from .jslit import Ref, const, script
from .lessons import SCHOOL_NAMES, content_column, first_line, inline, lines_of, text_elements
from .plaintext import lines as frame_lines
from .plaintext import node_lines

DIMENSIONS = {"Iman": "iman", "Islam": "islam", "Ihsan": "ihsan"}
_APOSTROPHES = "ʿʾʼ'’`"


def word_id(translit: str) -> str:
    """Stable id from a transliteration: lower case ASCII letters and digits joined by hyphens."""
    stripped = "".join(c for c in translit if c not in _APOSTROPHES)
    ascii_only = unicodedata.normalize("NFKD", stripped).encode("ascii", "ignore").decode()
    return re.sub(r"[^a-z0-9]+", "-", ascii_only.lower()).strip("-")


# --- Path -> stages ---------------------------------------------------------------------------------------


def path_stages(path: Frame) -> list[dict[str, Any]]:
    src = script(path)
    stages = const(src, "stages")
    about = const(src, "ABOUT")
    out = []
    for stage in stages:
        dim = stage["dim"].split(" · ")[0]
        out.append(
            {
                "num": stage["num"],
                "dimLabel": stage["dim"],
                "title": stage["title"],
                "about": about[str(stage["num"])],
                "dimension": DIMENSIONS.get(dim),
                "lessons": [
                    {"title": lesson["t"], "essential": bool(lesson.get("e")), "href": lesson.get("h")}
                    for lesson in stage["lessons"]
                ],
            }
        )
    return out


def path_intro(path: Frame) -> list[str]:
    return [line for line in frame_lines(path)[1:4] if "{{" not in line]


def pending_lessons() -> list[dict[str, str]]:
    return [
        {"id": lesson_id, "title": title, "reason": "No prototype frame; text is in docs/09 §4 (G1-29)"}
        for lesson_id, title in PENDING_LESSONS.items()
    ]


# --- words and names --------------------------------------------------------------------------------------


def words(frame: Frame) -> list[dict[str, Any]]:
    out: list[dict[str, Any]] = []
    for section in (n for n in content_column(frame).iter() if n.tag == "section"):
        label = lines_of(section)[1]  # "Iman · 16 words"
        dimension = DIMENSIONS[label.split(" · ")[0]]
        for li in (n for n in section.iter() if n.tag == "li"):
            head, definition = text_elements(li)
            name_span, ar_span = text_elements(head)
            translit = "".join(c for c in name_span.children if isinstance(c, str)).strip()
            gloss = inline(text_elements(name_span)[0]).removeprefix("· ")
            out.append(
                {
                    "id": word_id(translit),
                    "translit": translit,
                    "en": gloss,
                    "ar": "\n".join(lines_of(ar_span)),
                    "definition": inline(definition),
                    "set": dimension,
                }
            )
    return out


def names(frames: list[Frame]) -> dict[str, Any]:
    out: list[dict[str, Any]] = []
    source = ""
    for frame in frames:
        column = content_column(frame)
        for li in (n for n in column.iter() if n.tag == "li"):
            parts = lines_of(li)
            ar = next(n for n in li.iter() if n.attrs.get("lang") == "ar")
            n, translit, _, en, meaning = parts
            out.append({"n": int(n), "translit": translit, "ar": "\n".join(lines_of(ar)), "en": en, "meaning": meaning})
        source = lines_of(column.elements()[-1])[0]
    return {"source": source, "names": out}


# --- tour -------------------------------------------------------------------------------------------------

TOUR_PATH_BODY = "Seven stages and {lessonCount} lessons, in the order of Being Muslim: A Practical Guide."
TOUR_SETTINGS_TIP = "Settings has prayer reminders, your school of law and privacy options."
TOUR_DROPPED = {
    "Message or meet up with your mentor": "H-15b",
    "Ask a teacher about what is allowed. Answers follow your school of law": "H-15",
    "Not sure about something? Ask a teacher from your circle": "H-15",
}


def _tour_value(value: Any) -> Any:
    if isinstance(value, Ref):
        return "{profile." + value.path.removeprefix("P.") + "}"
    if isinstance(value, list):
        return [_tour_value(v) for v in value]
    return value


def tour(frame: Frame) -> tuple[dict[str, Any], list[str]]:
    """Profiles and stops, with the Content Spec §7.3 changes applied; returns (data, change log)."""
    src = script(frame)
    profiles = const(src, "PROFILES")
    stops = const(src, "S")
    changes: list[str] = []
    out_profiles = []
    for pid, fields in profiles.items():
        profile = {"id": pid, **fields}
        profile["starts"] = [{"route": route(href), "title": title} for href, title in fields["starts"]]
        out_profiles.append(profile)
    out_stops = []
    for stop in stops:
        data = {k: _tour_value(v) for k, v in stop.items()}
        if data["key"] == "path":
            changes.append(f"path stop body: {data['body']!r} -> {TOUR_PATH_BODY!r} (09 §7.3)")
            data["body"] = TOUR_PATH_BODY
        kept = []
        for tip in data["tips"]:
            if tip in TOUR_DROPPED:
                changes.append(f"{data['key']} stop: dropped tip {tip!r} ({TOUR_DROPPED[tip]})")
            else:
                kept.append(tip)
        if data["key"] == "finish":
            kept.append(TOUR_SETTINGS_TIP)
            changes.append(f"finish stop: added tip {TOUR_SETTINGS_TIP!r} (09 §7.3, verbatim)")
        data["tips"] = kept
        out_stops.append(data)
    return {"profiles": out_profiles, "stops": out_stops}, changes


# --- heart ------------------------------------------------------------------------------------------------


def heart(frame: Frame) -> dict[str, Any]:
    els = [e for e in content_column(frame).elements() if node_lines(e)]
    intro = lines_of(els[0])
    out: dict[str, Any] = {"kicker": intro[0], "title": intro[1], "intro": intro[2]}
    sections: list[dict[str, Any]] = []
    states: list[dict[str, Any]] = []
    link: dict[str, Any] | None = None
    for el in els[1:]:
        kids = text_elements(el)
        if el.tag == "div" and len(kids) == 2 and kids[1].tag == "h2":
            sections.append({"kicker": inline(kids[0]), "title": inline(kids[1]), "intro": "", "items": []})
        elif el.tag == "p":
            sections[-1]["intro"] = inline(el)
        elif el.tag == "section":
            parts = lines_of(el)
            states.append(
                {
                    "when": parts[0],
                    "title": parts[1],
                    "text": parts[2],
                    "ar": parts[3],
                    "translit": parts[4],
                    "en": parts[5],
                }
            )
        elif el.tag == "ul":
            for li in (n for n in el.elements() if n.tag == "li"):
                sections[-1]["items"].append(_heart_item(li))
        elif el.tag == "a":
            link = {"type": "link", "id": "heart-link", "label": inline(el), "to": route(el.attrs.get("href", ""))}
    first = sections.pop(0)
    out.update(
        {
            "statesKicker": first["kicker"],
            "statesTitle": first["title"],
            "statesIntro": first["intro"],
            "states": states,
        }
    )
    out["vices"], out["virtues"], out["character"] = sections
    out["link"] = link
    return out


def _heart_item(li: Node) -> dict[str, Any]:
    kids = text_elements(li)
    name_node = kids[0]
    gloss_nodes = text_elements(name_node)
    item: dict[str, Any] = {"name": "".join(c for c in name_node.children if isinstance(c, str)).strip()}
    if gloss_nodes:
        item["gloss"] = inline(gloss_nodes[0]).removeprefix("· ")
    item["text"] = inline(kids[1])
    if len(kids) > 2:
        item["remedy"] = inline(kids[2])
    return item


# --- schools compared, imams, quiz ------------------------------------------------------------------------


def schools_compared(frames: list[Frame]) -> dict[str, Any]:
    parts = []
    for number, frame in enumerate(frames, start=1):
        data = const(script(frame), "DATA")
        column = content_column(frame)
        h1 = next(n for n in column.iter() if n.tag == "h1")
        head = h1.parent
        assert head is not None
        head_lines = lines_of(head)
        intro = next(n for n in head.iter() if n.tag == "p")
        footer = [n for n in column.iter() if n.tag == "p"][-1]
        link = [n for n in column.iter() if n.tag == "a" and node_lines(n)][-1]
        groups = []
        for group in data:
            issues = [
                {
                    "topic": issue["t"],
                    "rows": [
                        {"schools": [SCHOOL_NAMES[n] for n in row["n"]], "text": row["x"]} for row in issue["rows"]
                    ],
                }
                for issue in group["issues"]
            ]
            groups.append({"title": group["title"], "issues": issues})
        parts.append(
            {
                "part": number,
                "kicker": head_lines[head_lines.index(inline(h1)) - 1],
                "title": inline(h1),
                "intro": inline(intro),
                "groups": groups,
                "footer": inline(footer),
                "link": {
                    "type": "link",
                    "id": f"compare-{number}-link",
                    "label": inline(link),
                    "to": route(link.attrs["href"]),
                },
            }
        )
    return {"parts": parts}


def quiz(frame: Frame) -> dict[str, Any]:
    questions = const(script(frame), "Q")
    lines = frame_lines(frame)
    pass_message = next(line for line in lines if line.startswith("Alhamdulillah."))
    cta = next(n for n in body(frame).iter() if n.tag == "a" and n.attrs.get("href") == "Wudu.dc.html")
    return {
        "id": "1.3",
        "lessonId": "1.3",
        "questions": [
            {"topic": q["topic"], "prompt": q["prompt"], "options": q["opts"], "answer": q["a"], "why": q["why"]}
            for q in questions
        ],
        "passMessage": pass_message,
        "next": {"lessonId": "3.3", "label": inline(cta)},
    }


# --- Toronto snapshot (test fixture only) -----------------------------------------------------------------


def toronto_fixture(home: Frame, times: Frame, zakat: Frame) -> dict[str, Any]:
    times_src = script(times)
    home_src = script(home)
    zakat_src = script(zakat)
    comment = re.search(r"// (Snapshot from islamicapi\.com /prayer-time[^\n]*)", times_src)
    nisab_comment = re.search(r"// (Snapshot from islamicapi\.com /zakat-nisab[^\n]*)", zakat_src)
    gold = re.search(r"GOLD = ([0-9.]+), SILVER = ([0-9.]+), RATE = ([0-9.]+)", zakat_src)
    assert comment and nisab_comment and gold
    avoid = re.search(r"avoid: (\[.*?\]),\n", times_src, re.S)
    assert avoid
    from .jslit import literal

    return {
        "note": "Test fixture only, never app content: the prototype's Today and Prayer snapshot (QA fixtures).",
        "prayerTimes": {
            "source": comment.group(1),
            "prayers": const(times_src, "P"),
            "avoid": literal(avoid.group(1)),
            "frameText": [line for line in frame_lines(times)[1:] if "{{" not in line],
        },
        "today": {
            "names": const(home_src, "names"),
            "times": const(home_src, "times"),
            "done": const(home_src, "done"),
            "dims": const(home_src, "dims"),
            "frameText": [line for line in frame_lines(home)[1:] if "{{" not in line],
        },
        "nisab": {
            "source": nisab_comment.group(1),
            "gold": float(gold.group(1)),
            "silver": float(gold.group(2)),
            "rate": float(gold.group(3)),
            "frameText": [line for line in frame_lines(zakat)[1:] if "{{" not in line],
        },
    }


def first_lines(frame: Frame) -> list[str]:
    return [first_line(e) for e in content_column(frame).elements()]
