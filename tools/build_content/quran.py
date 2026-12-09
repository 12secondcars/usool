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

# Between two whole verses of one block, as the prototype shows them: the end-of-ayah sign (U+06DD) with a space on
# each side. Written as an escape so no Arabic is ever typed. It is applied only between whole verses.
VERSE_SEPARATOR = " \u06dd "

_SPAN = re.compile(r"^words (\d{1,3})-(\d{1,3})$")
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


@dataclass(frozen=True)
class Span:
    """A contiguous run of words of one aya, 1-based and inclusive: ``words 3-5``."""

    first: int
    last: int

    def __str__(self) -> str:
        return f"words {self.first}-{self.last}"


def parse_span(text: str) -> Span:
    match = _SPAN.match(str(text).strip())
    if not match or not 1 <= int(match.group(1)) <= int(match.group(2)):
        raise ValueError(f"not a span (expected 'words 3-5'): {text!r}")
    return Span(int(match.group(1)), int(match.group(2)))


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

    def segments(self, ref: QuranRef, span: Span | None = None) -> list[str]:
        """The whole verses a reference names, each exactly the snapshot aya; with a span, the one run of words
        of the single aya it names (copied from the aya, so its bytes are the snapshot's). KeyError when the
        snapshot lacks a verse; ValueError when the span does not fit."""
        surah = self.surahs[str(ref.surah)]
        if ref.first is None or ref.last is None:
            numbers = sorted(int(n) for n in surah)
        else:
            numbers = list(range(ref.first, ref.last + 1))
        verses = [surah[str(n)] for n in numbers]
        if span is None:
            return verses
        if len(verses) != 1 or ref.first is None:
            raise ValueError(f"span {span} needs a reference to exactly one verse, not {len(verses)}")
        words = verses[0].split(" ")
        if span.last > len(words):
            raise ValueError(f"span {span} is past the end of the verse ({len(words)} words)")
        return [" ".join(words[span.first - 1 : span.last])]

    def text(self, ref: QuranRef, span: Span | None = None) -> str:
        """What a block shows: the segments, whole verses joined by ``VERSE_SEPARATOR``."""
        return VERSE_SEPARATOR.join(self.segments(ref, span))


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


def fill_quran_blocks(
    lesson: dict[str, Any], snapshot: QuranSnapshot | None, spans: dict[str, Span] | None = None
) -> list[str]:
    """Give every ``quran`` block without ``ar`` its Arabic from the snapshot, or the placeholder.

    Works on the parsed lesson dict before validation. A block may carry ``span: words 3-5`` (a part-verse
    quote, copied from the snapshot aya); the key is consumed here and recorded in ``spans`` for CT-4. Returns the
    ids of the blocks it could not fill from a snapshot. Typed Arabic is left exactly as it is (CT-4 compares it).
    """
    unresolved: list[str] = []
    for block in lesson.get("blocks", []):
        if block.get("type") != "quran":
            continue
        raw_span = block.pop("span", None)
        span: Span | None = None
        try:
            if raw_span is not None:
                span = parse_span(raw_span)
                if spans is not None:
                    spans[block["id"]] = span
            if block.get("ar"):
                continue
            if snapshot is None:
                raise KeyError(block["ref"])
            block["ar"] = snapshot.text(parse_ref(block["ref"]), span)
        except (KeyError, ValueError):
            block["ar"] = QURAN_PLACEHOLDER
            unresolved.append(block["id"])
    return unresolved


def compare_block(actual: str, segments: list[str]) -> str | None:
    """None when the block's Arabic is exactly the segments joined by ``VERSE_SEPARATOR``: every verse equal to
    the snapshot aya byte for byte. Otherwise a message naming the first wrong verse and character."""
    pos = 0
    total = len(segments)
    for n, segment in enumerate(segments, start=1):
        got = actual[pos : pos + len(segment)]
        if got != segment:
            i = next(
                (k for k in range(min(len(got), len(segment))) if got[k] != segment[k]), min(len(got), len(segment))
            )
            near = slice(max(0, i - 10), i + 10)
            return (
                f"verse {n} of {total} differs from the snapshot at character {i}: "
                f"lesson …{got[near]!r} vs snapshot …{segment[near]!r}"
            )
        pos += len(segment)
        if n < total:
            if actual[pos : pos + len(VERSE_SEPARATOR)] != VERSE_SEPARATOR:
                return f"verse {n} of {total} is not followed by the verse separator"
            pos += len(VERSE_SEPARATOR)
    if pos != len(actual):
        return f"{len(actual) - pos} extra character(s) after verse {total} of {total}"
    return None
