"""Create pending ReviewRecords (G0-34, Content Spec §6.3).

A record is only ever created, never refreshed: once a lesson has a record, a change to the lesson makes the
record stale and CT-9 fails until code-reviewer and Josh re-review it. Nothing here marks anything approved.
"""

from __future__ import annotations

import re
from pathlib import Path
from typing import Any

from .lessonfile import dump_yaml
from .loader import load_content
from .render import plain
from .schema import LessonFields, ReviewRecord

# Content Spec §6.1, the rows that can apply to a lesson.
QURAN_AR = "Quran Arabic: Uthmani text, Noble Qur'an Encyclopedia (quranenc.com); pinned snapshot pending (G0-29)"
QURAN_EN = "Quran English: our own renderings, source-checked by code-reviewer and approved by Josh"
HADITH = "Hadith references: collection and number (sunnah.com numbering)"
MALIKI = (
    "Maliki rulings: Aisha Bewley's translation of the Maliki Risala; Mukhtasar Ibn ʿAbd al-Hakam (ʿId takbir); "
    "SeekersGuidance Maliki answers"
)
SCHOOLS = (
    "Four-school differences: SeekersGuidance, IslamQA.org school sections, Egypt's Dar al-Iftaʾ, "
    "Jordan's Iftaa Department, IslamWeb, and the classical manuals they cite"
)
IMAMS = "Imams' dates and regions: Encyclopaedia Britannica, Wikipedia (cross-checked)"
DUA = "Duʿaʾ text: islamicapi.com dua entries, each checked against its cited hadith"
NAMES = "99 Names: islamicapi.com asma-ul-husna, source-checked by code-reviewer and approved by Josh"

_HADITH_REF = re.compile(
    r"\b(?:Sahih al-Bukhari|Sahih Muslim|Bukhari|Muslim|Abu Dawud|Tirmidhi|al-Tirmidhi|Nasaʾi|Ibn Majah|"
    r"Muwatta(?: Malik)?|Musnad Ahmad)\s+\d[\d:]*"
)
_QURAN_REF = re.compile(r"\bQuran \d+(?::\d+(?:[–-]\d+)?)?|\(\d+:\d+(?:[–-]\d+)?\)")


def _all_text(lesson: LessonFields) -> str:
    return plain(lesson.model_dump_json())


def sources_for(lesson: LessonFields) -> tuple[list[str], list[str]]:
    """(the §6.1 sources that apply, the references the lesson's own text cites)."""
    text = _all_text(lesson)
    types = {block.type for block in lesson.blocks}
    step_phrases = any(step.phrase for block in lesson.blocks if block.type == "steps" for step in block.steps)
    sources: list[str] = []
    quran_refs = sorted(set(_QURAN_REF.findall(text)))
    hadith_refs = sorted(set(_HADITH_REF.findall(text)))
    if "quran" in types or quran_refs:
        sources += [QURAN_AR, QURAN_EN]
    if hadith_refs or "hadith" in text.lower() or re.search(r"[Tt]he Prophet ﷺ (?:said|taught)", text):
        sources.append(HADITH)
    if lesson.follows_school == "maliki" or "Maliki" in text:
        sources.append(MALIKI)
    if "schoolDiff" in types:
        sources.append(SCHOOLS)
    if "imams" in types:
        sources.append(IMAMS)
    if "phrase" in types or step_phrases:
        sources.append(DUA)
    if lesson.id == "2.4":
        sources.append(NAMES)
    return sources, quran_refs + hadith_refs


def spec_references(root: Path, lesson_id: str) -> str | None:
    """The references Content Spec §6.4 says to verify for a lesson written in the spec (1.1, 1.2), copied from
    the doc's table row, or None when the lesson has no row."""
    doc = root / "docs" / "09-content-spec.md"
    if not doc.exists():
        return None
    text = doc.read_text(encoding="utf-8")
    start = text.find("### 6.4 ")
    row = re.search(rf"^\| {re.escape(lesson_id)} \| (.+) \|$", text[start:], re.M) if start >= 0 else None
    return row.group(1) if row else None


def pending_record(lesson: LessonFields, content_hash: str, spec_refs: str | None = None) -> dict[str, Any]:
    sources, refs = sources_for(lesson)
    if spec_refs:
        sources.append(f"Content Spec §6.4 references to verify: {spec_refs}")
    record: dict[str, Any] = {
        "lessonId": lesson.id,
        "contentHash": content_hash,
        "status": "pending",
        "reviewedBy": [],
        "reviewedAt": None,
        "sourceCheckedBy": None,
        "sources": sources,
    }
    if any(block.type == "schoolDiff" for block in lesson.blocks):
        record["schoolsCovered"] = ["hanafi", "maliki", "shafii", "hanbali"]
    if spec_refs:
        note = (
            "Copied verbatim from docs/09-content-spec.md §4 by tools/build_content/spec_import.py (G1-29); "
            f"the §6.4 source check of lesson {lesson.id} is still to do; awaiting Josh."
        )
    else:
        note = "Extracted verbatim from the prototype (source-checked 29 Nov 2026, Content Spec §6.2); awaiting Josh."
    if refs:
        note += " References cited in the text: " + "; ".join(refs) + "."
    if not sources:
        note += " No Content Spec §6.1 source row matched automatically; code-reviewer lists the sources at review."
    record["notes"] = note
    ReviewRecord.model_validate(record)
    return record


def create_missing(root: Path) -> list[str]:
    content = load_content(root)
    out = root / "content" / "reviews"
    out.mkdir(parents=True, exist_ok=True)
    created = []
    for lesson_id, lesson in content.lessons.items():
        path = out / f"{lesson_id}.yaml"
        if path.exists():
            continue
        record = pending_record(lesson, content.lesson_hashes[lesson_id], spec_references(root, lesson_id))
        path.write_text(dump_yaml(record), encoding="utf-8")
        created.append(lesson_id)
    return created
