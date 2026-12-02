"""CT-11: a lesson's rendered text equals its prototype frame's text, apart from allowlisted changes.

The prototype side is ``prototype/txt/<Frame>.txt`` minus the frame chrome every lesson screen draws from
navigation data, not content: the page title line, the "n / m" progress label, the "Previous: ..." link and the
tab bar. Both sides are whitespace-normalised (line breaks count as spaces); every other character,
Arabic included, must match in order.
"""

from __future__ import annotations

import re
from collections.abc import Sequence
from dataclasses import dataclass

from .render import squash
from .schema import AllowlistEntry

_COUNTER = re.compile(r"^\d+ / \d+$")
TAB_BAR = ["Today", "Path", "Prayer", "Words", "Heart"]


@dataclass
class ParityResult:
    lesson_id: str
    ok: bool
    message: str = ""


def lesson_lines(txt_lines: Sequence[str]) -> list[str]:
    """The lesson's own text from a frame's txt lines (chrome removed)."""
    lines = list(txt_lines[1:])
    for i, line in enumerate(lines[:3]):
        if _COUNTER.match(line):
            del lines[i]
            break
    if lines[-len(TAB_BAR) :] == TAB_BAR:
        del lines[-len(TAB_BAR) :]
    if lines and lines[-1].startswith("Previous: "):
        lines.pop()
    return lines


def _find(haystack: list[str], needle: Sequence[str]) -> int:
    for i in range(len(haystack) - len(needle) + 1):
        if haystack[i : i + len(needle)] == list(needle):
            return i
    return -1


def apply_allowlist(
    proto: list[str], content: list[str], entries: Sequence[AllowlistEntry]
) -> tuple[list[str], list[str], list[str]]:
    """Apply allowlisted differences; returns (prototype, content, problems)."""
    proto, content = list(proto), list(content)
    problems: list[str] = []
    for entry in entries:
        at = _find(proto, entry.prototype)
        if at < 0:
            problems.append(f"allowlist entry not found in the prototype text: {entry.prototype[0]!r}")
            continue
        if entry.kind == "replaced":
            proto[at : at + len(entry.prototype)] = entry.content
            continue
        del proto[at : at + len(entry.prototype)]
        if entry.kind == "relocated" and entry.content:
            where = _find(content, entry.content)
            if where < 0:
                problems.append(f"relocated text not found in the lesson: {entry.content[0]!r}")
            else:
                del content[where : where + len(entry.content)]
    return proto, content, problems


def compare(lesson_id: str, proto: Sequence[str], content: Sequence[str]) -> ParityResult:
    a, b = squash(proto), squash(content)
    if a == b:
        return ParityResult(lesson_id, True)
    i = next((k for k in range(min(len(a), len(b))) if a[k] != b[k]), min(len(a), len(b)))
    near = slice(max(0, i - 30), i + 30)
    return ParityResult(lesson_id, False, f"differs at character {i}: prototype …{a[near]!r} vs lesson …{b[near]!r}")


def check_lesson(
    lesson_id: str, txt_lines: Sequence[str], rendered: Sequence[str], entries: Sequence[AllowlistEntry]
) -> ParityResult:
    proto, content, problems = apply_allowlist(lesson_lines(txt_lines), list(rendered), entries)
    if problems:
        return ParityResult(lesson_id, False, "; ".join(problems))
    return compare(lesson_id, proto, content)
