"""The pinned Quran snapshot (G0-29) and what CT-4 does with it.

Quran Arabic is never typed by an author or an agent. A ``quran`` block in a lesson file carries its reference;
when the block has no ``ar`` the build fills it from ``content/sources/quran-uthmani.json`` (Uthmani text from
quranenc.com, pinned by SHA-256 in ``content/sources/SOURCES.md``). Until that snapshot exists the build puts
``QURAN_PLACEHOLDER`` in the field so the pack still validates, and CT-4 reports BLOCKED. Nothing here rewrites a
file under ``content/``.
"""

from __future__ import annotations

import hashlib
import json
import re
from dataclasses import dataclass
from pathlib import Path
from typing import Any

from pydantic import ValidationError

from .schema import Model

QURAN_PLACEHOLDER = "TODO(content): Arabic is filled from the pinned Quran snapshot (H-16)"
SNAPSHOT_FILE = Path("content") / "sources" / "quran-uthmani.json"
SOURCES_FILE = Path("content") / "sources" / "SOURCES.md"
SECTION_START = "<!-- quran-uthmani:start -->"
SECTION_END = "<!-- quran-uthmani:end -->"

_REF = re.compile(r"^(?:Quran )?(\d{1,3})(?::(\d{1,3})(?:[–-](\d{1,3}))?)?$")
_HASH_LINE = re.compile(r"^- sha256: ([0-9a-f]{64})$", re.M)
# "Quran 2:30–31, 2:37" and "Quran 16:36; 33:40" are one citation with several verses.
_CITATION = re.compile(r"Quran \d{1,3}(?::\d{1,3}(?:[–-]\d{1,3})?(?:[,;] \d{1,3}:\d{1,3}(?:[–-]\d{1,3})?)*)?")
_ONE_VERSE_RANGE = re.compile(r"\d{1,3}(?::\d{1,3}(?:[–-]\d{1,3})?)?")
_PAREN = re.compile(r"\((\d{1,3}:\d{1,3}(?:[–-]\d{1,3})?)\)")


@dataclass(frozen=True)
class QuranRef:
    surah: int
    first: int | None  # None: the whole surah
    last: int | None


def parse_ref(ref: str) -> QuranRef:
    match = _REF.match(ref.strip())
    if not match:
        raise ValueError(f"not a Quran reference: {ref!r}")
    surah = int(match.group(1))
    first = int(match.group(2)) if match.group(2) else None
    last = int(match.group(3)) if match.group(3) else first
    if not 1 <= surah <= 114 or (first is not None and first < 1) or (first and last and last < first):
        raise ValueError(f"not a Quran reference: {ref!r}")
    return QuranRef(surah, first, last)


def refs_in_text(text: str) -> list[QuranRef]:
    """Every Quran reference cited in lesson text, in order of appearance."""
    found: list[QuranRef] = []
    for citation in _CITATION.findall(text):
        _, _, tail = citation.partition(" ")
        for item in _ONE_VERSE_RANGE.findall(tail):
            found.append(parse_ref(item))
    found.extend(parse_ref(item) for item in _PAREN.findall(text))
    return found


def sha256_of(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


class QuranSnapshot(Model):
    source: str
    translation_key: str
    surahs: dict[str, dict[str, str]]

    def surah_numbers(self) -> list[int]:
        return sorted(int(n) for n in self.surahs)

    def text(self, ref: QuranRef) -> str:
        """The verses a reference names, joined by single spaces. KeyError when the snapshot lacks one."""
        surah = self.surahs[str(ref.surah)]
        if ref.first is None or ref.last is None:
            numbers = sorted(int(n) for n in surah)
        else:
            numbers = list(range(ref.first, ref.last + 1))
        return " ".join(surah[str(n)] for n in numbers)


def recorded_hash(root: Path) -> str | None:
    path = root / SOURCES_FILE
    if not path.exists():
        return None
    text = path.read_text(encoding="utf-8")
    start, end = text.find(SECTION_START), text.find(SECTION_END)
    if start < 0 or end < start:
        return None
    match = _HASH_LINE.search(text[start:end])
    return match.group(1) if match else None


def load_snapshot(root: Path) -> tuple[QuranSnapshot | None, str | None]:
    """(snapshot, problem). No file is not a problem: (None, None). A file whose hash isn't the recorded one,
    or that isn't valid, gives (None, reason): it is never used."""
    path = root / SNAPSHOT_FILE
    if not path.exists():
        return None, None
    data = path.read_bytes()
    recorded = recorded_hash(root)
    if recorded is None:
        return None, f"{SNAPSHOT_FILE} exists but {SOURCES_FILE} records no SHA-256 for it"
    if sha256_of(data) != recorded:
        return None, f"{SNAPSHOT_FILE} does not match the SHA-256 in {SOURCES_FILE} ({sha256_of(data)[:12]}…)"
    try:
        return QuranSnapshot.model_validate(json.loads(data)), None
    except (ValidationError, ValueError) as error:
        return None, f"{SNAPSHOT_FILE} is not a valid snapshot: {str(error).splitlines()[0]}"


def fill_quran_blocks(lesson: dict[str, Any], snapshot: QuranSnapshot | None) -> list[str]:
    """Give every ``quran`` block without ``ar`` its Arabic from the snapshot, or the placeholder.

    Works on the parsed lesson dict before validation. Returns the ids of the blocks it could not fill from a
    snapshot. Typed Arabic is left exactly as it is (CT-4 compares it).
    """
    unresolved: list[str] = []
    for block in lesson.get("blocks", []):
        if block.get("type") != "quran" or block.get("ar"):
            continue
        try:
            if snapshot is None:
                raise KeyError(block["ref"])
            block["ar"] = snapshot.text(parse_ref(block["ref"]))
        except (KeyError, ValueError):
            block["ar"] = QURAN_PLACEHOLDER
            unresolved.append(block["id"])
    return unresolved


def _squash(text: str) -> str:
    return re.sub(r"\s+", " ", text).strip()


def compare(actual: str, expected: str) -> str | None:
    """None when the block's Arabic is the snapshot text, or a run of it (a lesson may quote part of a verse).
    Otherwise a message with the first differing character position."""
    a, b = _squash(actual), _squash(expected)
    if a and a in b:
        return None
    i = next((k for k in range(min(len(a), len(b))) if a[k] != b[k]), min(len(a), len(b)))
    near = slice(max(0, i - 10), i + 10)
    return f"differs from the snapshot at character {i}: lesson …{a[near]!r} vs snapshot …{b[near]!r}"
