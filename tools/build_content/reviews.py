"""Create pending ReviewRecords (G0-34, Content Spec §6.3).

Once a lesson has a record, a change to the lesson or its check-in makes the record stale and CT-9 fails until
code-reviewer and Josh re-review it. Only a pending record can be re-stamped or refreshed (``restamp``,
``refresh_pending``); an approved one never is. Nothing here marks anything approved.
"""

from __future__ import annotations

import re
from pathlib import Path
from typing import Any

import yaml

from .lessonfile import dump_yaml
from .loader import load_content
from .render import plain
from .schema import LessonFields, ReviewRecord

# Content Spec §6.1, the rows that can apply to a lesson.
QURAN_AR = (
    "Quran Arabic: Uthmani text, Noble Qur'an Encyclopedia (quranenc.com); the snapshot is pinned in "
    "content/sources/quran-uthmani.json (its hash is in content/sources/SOURCES.md); only the download, not the "
    "content, was approved, on 2 Dec 2026 (H-16)"
)
QURAN_EN = (
    "Quran English: our own renderings, checked through the content gate (Content Spec §6.3); "
    "this record's status says where that stands"
)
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
NAMES = (
    "99 Names: islamicapi.com asma-ul-husna, checked through the content gate (Content Spec §6.3); "
    "this record's status says where that stands"
)
# Source lines are matched by their start, so a line from an earlier wording is replaced, not duplicated.
_LINE_STARTS = (("Quran Arabic: Uthmani text", QURAN_AR), ("Quran English:", QURAN_EN), ("99 Names:", NAMES))
CHECK_IN_NOTE = "The record's hash covers the lesson file and its check-in file (loader.review_hash)."
_REFS_SENTENCE = re.compile(r" References cited in the text: .*?\.(?=\s|$)")

_HADITH_REF = re.compile(
    r"\b(?:Sahih al-Bukhari|Sahih Muslim|Bukhari|Muslim|Abu Dawud|Tirmidhi|al-Tirmidhi|Nasaʾi|Ibn Majah|"
    r"Muwatta(?: Malik)?|Musnad Ahmad)\s+\d[\d:]*"
)
_VERSES = r"\d+:\d+(?:[–-]\d+)?"
# "Quran 2:30–31, 2:37" and "Quran 16:36; 33:40" cite several verses after one "Quran".
_QURAN_REF = re.compile(rf"\bQuran (?:{_VERSES}(?:[,;] {_VERSES})*|\d+)|\(\d+:\d+(?:[–-]\d+)?\)")


def quran_refs(text: str) -> list[str]:
    """Every Quran reference the text cites, one per verse range ("Quran 2:30–31", "Quran 2:37"), sorted."""
    found: set[str] = set()
    for match in _QURAN_REF.findall(text):
        if match.startswith("Quran "):
            found.update(f"Quran {part}" for part in re.split(r"[,;] ", match.removeprefix("Quran ")))
        else:
            found.add(match)
    return sorted(found)


def _all_text(lesson: LessonFields) -> str:
    return plain(lesson.model_dump_json())


def sources_for(lesson: LessonFields) -> tuple[list[str], list[str]]:
    """(the §6.1 sources that apply, the references the lesson's own text cites)."""
    text = _all_text(lesson)
    types = {block.type for block in lesson.blocks}
    step_phrases = any(step.phrase for block in lesson.blocks if block.type == "steps" for step in block.steps)
    sources: list[str] = []
    cited = quran_refs(text)
    hadith_refs = sorted(set(_HADITH_REF.findall(text)))
    if "quran" in types or cited:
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
    return sources, cited + hadith_refs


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


def current_hash(root: Path, lesson_id: str) -> str:
    """The ReviewRecord hash of a lesson as it is on disk now, exactly as ``loader.load_content`` computes it (the
    lesson file, plus its check-in file when the lesson links a valid one)."""
    content = load_content(root)
    if lesson_id not in content.lesson_hashes:
        raise ValueError(f"lesson {lesson_id} does not load: {'; '.join(content.errors[:3])}")
    return content.lesson_hashes[lesson_id]


def refresh_pending(root: Path, only: list[str] | None = None) -> list[str]:
    """Bring pending records up to date with the tool's current wording: the generic source lines, the reference
    sentence in the notes, the check-in coverage note and the hash. Status, reviewers and dates are never touched.
    Without ``only`` approved records are skipped; naming an approved record in ``only`` is an error (it needs a new
    review). Returns the ids it changed."""
    content = load_content(root)
    changed = []
    for lesson_id, lesson in content.lessons.items():
        if only is not None and lesson_id not in only:
            continue
        path = root / "content" / "reviews" / f"{lesson_id}.yaml"
        if not path.exists():
            continue
        data = yaml.safe_load(path.read_text(encoding="utf-8"))
        record = ReviewRecord.model_validate(data)
        if record.status != "pending":
            if only is not None:
                raise ValueError(f"ReviewRecord {lesson_id} is {record.status}, not pending: it needs a new review")
            continue
        before = dict(data)
        data["sources"] = [_refresh_line(line) for line in data["sources"]]
        _, refs = sources_for(lesson)
        notes = data.get("notes") or ""
        sentence = f" References cited in the text: {'; '.join(refs)}." if refs else ""
        found = _REFS_SENTENCE.search(notes)
        if found:
            notes = notes[: found.start()] + sentence + notes[found.end() :]
        elif sentence:
            notes += sentence
        if lesson_id in content.covered_check_ins and CHECK_IN_NOTE not in notes:
            notes = f"{notes} {CHECK_IN_NOTE}".strip()
        data["notes"] = notes
        data["contentHash"] = content.lesson_hashes[lesson_id]
        if data != before:
            ReviewRecord.model_validate(data)
            path.write_text(dump_yaml(data), encoding="utf-8")
            changed.append(lesson_id)
    return changed


def _refresh_line(line: str) -> str:
    for start, wording in _LINE_STARTS:
        if line.startswith(start):
            return wording
    return line


def restamp(root: Path, lesson_id: str, source_line: str | None, note: str) -> None:
    """Point a pending record at the lesson file as it is now, and say what changed (a source line and a note).

    Only a pending record is touched; status, reviewers and dates are never changed. A record that is not pending
    must go back through review, so this refuses it."""
    path = root / "content" / "reviews" / f"{lesson_id}.yaml"
    data = yaml.safe_load(path.read_text(encoding="utf-8"))
    record = ReviewRecord.model_validate(data)
    if record.status != "pending":
        raise ValueError(f"ReviewRecord {lesson_id} is {record.status}, not pending: it needs a new review")
    data["contentHash"] = current_hash(root, lesson_id)
    if source_line and source_line not in data["sources"]:
        data["sources"].append(source_line)
    notes = data.get("notes") or ""
    if note not in notes:
        data["notes"] = f"{notes} {note}".strip()
    ReviewRecord.model_validate(data)
    path.write_text(dump_yaml(data), encoding="utf-8")
