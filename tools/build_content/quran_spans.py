"""Find where a part-verse quote sits in a snapshot aya (G0-31), mechanically.

The prototype typed Arabic in its own Uthmani encoding, so a quote cannot be searched for byte for byte. Both sides
are reduced to a comparison form (vowel and recitation marks removed, tatweel removed, alef variants folded) only to
find the words; the result is a word span of the snapshot aya, and the bytes shown to users are then copied from the
aya (``span_text``), never from the quote. Several matches, or none, are reported, never guessed.
"""

from __future__ import annotations

import re
import unicodedata

from .quran import Span

TATWEEL = "ـ"
# Alef with wasla, madda, hamza above and below, folded to a plain alef; alef maksura to yeh. Escapes, not typed text.
_FOLD = {"ٱ": "ا", "آ": "ا", "أ": "ا", "إ": "ا", "ى": "ي"}


class SpanError(ValueError):
    pass


def comparison_form(text: str) -> str:
    """For comparison only: never shown to anyone and never written to a file."""
    kept = "".join(
        _FOLD.get(ch, ch) for ch in text if ch != TATWEEL and not unicodedata.category(ch).startswith(("M", "Cf"))
    )
    return re.sub(r"\s+", " ", kept).strip()


def locate(fragment: str, aya: str) -> list[Span]:
    """Every run of whole words of ``aya`` whose comparison form equals the fragment's."""
    want = [w for w in (comparison_form(word) for word in fragment.split()) if w]
    if not want:
        return []
    # Word positions are those of ``aya.split(" ")``, which is what ``QuranSnapshot.segments`` counts.
    have = [comparison_form(word) for word in aya.split(" ")]
    found = []
    for start in range(len(have) - len(want) + 1):
        if have[start : start + len(want)] == want:
            found.append(Span(start + 1, start + len(want)))
    return found


def locate_unique(fragment: str, aya: str) -> Span:
    found = locate(fragment, aya)
    if not found:
        raise SpanError("not found: the fragment is not a run of whole words of the snapshot aya")
    if len(found) > 1:
        raise SpanError("ambiguous: the fragment matches " + ", ".join(str(span) for span in found))
    return found[0]


def span_text(aya: str, span: Span) -> str:
    return " ".join(aya.split(" ")[span.first - 1 : span.last])
