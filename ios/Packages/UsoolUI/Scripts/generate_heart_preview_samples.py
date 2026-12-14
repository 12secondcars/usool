# /// script
# requires-python = ">=3.11"
# dependencies = ["pyyaml>=6.0,<7"]
# ///
"""Writes Sources/UsoolUI/Previews/HeartG2PreviewSamples.swift.

Run with the tools project's locked dependencies (PyYAML is among them), from the repository root:

    cd tools && uv run python ../ios/Packages/UsoolUI/Scripts/generate_heart_preview_samples.py

A second run changes nothing.

Every string in the output is copied from content/heart.yaml by this script. Nothing is typed, trimmed, normalised or
reformatted: the YAML is read as UTF-8 and the strings are written out as they were read (no `unicodedata`, no
`strip`, no `casefold`). Arabic is sacred data (CLAUDE.md rule 1): this script is the only way it gets into Swift.

Reads, and only reads:
  content/heart.yaml   `states[]` (when, title, text, ar, translit, en): the four states of the heart
                       `vices.items[]` (name, gloss?, text, remedy): the seven vices
                       `virtues.items[]` (name, gloss?, text): the seven virtues

Samples are chosen by position, never by taste, and each entry is taken whole (no field of one entry is ever paired
with a field of another):
  the first two entries of each list, the entry with the longest description (`text`) of each list, and, for the
  vices and virtues, the entry with the longest name (the first wins a tie everywhere; lengths are in codepoints).

A vice's `remedy` is stored in the content as `**Remedy:** the text`. The script splits it at the first `** ` into
the heading (`Remedy:`, the part between the markers) and the text (everything after that one space); no scalar is
changed, and the sample test joins them back to compare with the source.
"""

from __future__ import annotations

import sys
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parents[4]
HEART = ROOT / "content/heart.yaml"
OUT = ROOT / "ios/Packages/UsoolUI/Sources/UsoolUI/Previews/HeartG2PreviewSamples.swift"


def swift(text: str) -> str:
    """A Swift string literal. Only the backslash and the double quote are escaped; every other scalar is kept."""
    return '"' + text.replace("\\", "\\\\").replace('"', '\\"') + '"'


def swift_long(text: str) -> str:
    """Like `swift`, but a string over 100 codepoints is written as `"..." +` pieces, each ending after a space.

    Only the place where the source is cut changes: the pieces joined are the string, scalar for scalar.
    """
    if len(text) <= 100 or text.count(" ") == 0:
        return swift(text)
    pieces: list[str] = []
    current = ""
    for word in text.split(" "):
        piece = word if not current and not pieces else " " + word
        if len(current) + len(piece) > 100 and current:
            pieces.append(current)
            piece = " " + word
            current = ""
        current += piece
    pieces.append(current)
    return " +\n            ".join(swift(piece) for piece in pieces)


def optional(text: str | None) -> str:
    return "nil" if text is None else swift(text)


def longest(entries: list[dict], key: str) -> dict:
    best = entries[0]
    for entry in entries[1:]:
        if len(entry[key]) > len(best[key]):  # strictly longer: the first wins a tie
            best = entry
    return best


def split_remedy(remedy: str) -> tuple[str, str]:
    if not remedy.startswith("**"):
        sys.exit(f"a remedy does not start with ** : {remedy!r}")
    end = remedy.index("** ", 2)
    return remedy[2:end], remedy[end + 3 :]


def state_literal(state: dict, role: str, report: list[str]) -> str:
    for field in ("when", "title", "text", "ar", "translit", "en"):
        report.append(f"{role}: content/heart.yaml states[when={state['when']!r}].{field}: {len(state[field])} codepoints")
    return (
        "PreviewHeartState(\n"
        f'        when: {swift(state["when"])}, response: {swift(state["title"])},\n'
        f'        explanation: {swift_long(state["text"])},\n'
        f'        arabic: {swift(state["ar"])}, transliteration: {swift(state["translit"])},\n'
        f'        english: {swift(state["en"])}\n    )'
    )


def vice_literal(vice: dict, role: str, report: list[str], index: int) -> str:
    heading, remedy = split_remedy(vice["remedy"])
    where = f"content/heart.yaml vices.items[{index}]"
    for field in ("name", "gloss", "text", "remedy"):
        if field in vice:
            report.append(f"{role}: {where}.{field}: {len(vice[field])} codepoints")
    return (
        "PreviewVice(\n"
        f'        name: {swift(vice["name"])}, gloss: {optional(vice.get("gloss"))},\n'
        f'        description: {swift_long(vice["text"])},\n'
        f"        remedyHeading: {swift(heading)}, remedy: {swift(remedy)}\n    )"
    )


def virtue_literal(virtue: dict, role: str, report: list[str], index: int) -> str:
    where = f"content/heart.yaml virtues.items[{index}]"
    for field in ("name", "gloss", "text"):
        if field in virtue:
            report.append(f"{role}: {where}.{field}: {len(virtue[field])} codepoints")
    return (
        "PreviewVirtue(\n"
        f'        name: {swift(virtue["name"])}, gloss: {optional(virtue.get("gloss"))},\n'
        f'        description: {swift_long(virtue["text"])}\n    )'
    )


def main() -> None:
    heart = yaml.safe_load(HEART.read_text(encoding="utf-8"))
    states = heart["states"]
    vices = heart["vices"]["items"]
    virtues = heart["virtues"]["items"]
    if (len(states), len(vices), len(virtues)) != (4, 7, 7):
        sys.exit("content/heart.yaml no longer has 4 states, 7 vices and 7 virtues (docs/09 section 2)")

    report: list[str] = []
    picked_states = {
        "firstState": states[0],
        "secondState": states[1],
        "longestState": longest(states, "text"),
    }
    picked_vices = {
        "firstVice": vices[0],
        "secondVice": vices[1],
        "longestVice": longest(vices, "text"),
        "longestNameVice": longest(vices, "name"),
    }
    picked_virtues = {
        "firstVirtue": virtues[0],
        "secondVirtue": virtues[1],
        "longestVirtue": longest(virtues, "text"),
        "longestNameVirtue": longest(virtues, "name"),
    }
    state_lines = "".join(
        f"    /// content/heart.yaml, `states[when: {state['when']}]` ({role})\n"
        f"    static let {role} = {state_literal(state, role, report)}\n"
        for role, state in picked_states.items()
    )
    vice_lines = "".join(
        f"    /// content/heart.yaml, `vices.items[{vices.index(vice)}]` ({role})\n"
        f"    static let {role} = {vice_literal(vice, role, report, vices.index(vice))}\n"
        for role, vice in picked_vices.items()
    )
    virtue_lines = "".join(
        f"    /// content/heart.yaml, `virtues.items[{virtues.index(virtue)}]` ({role})\n"
        f"    static let {role} = {virtue_literal(virtue, role, report, virtues.index(virtue))}\n"
        for role, virtue in picked_virtues.items()
    )
    comment_report = "".join(f"//   {line}\n" for line in report)

    text = f"""#if DEBUG
// GENERATED by ios/Packages/UsoolUI/Scripts/generate_heart_preview_samples.py. Do not edit; run the script.
// Source: content/heart.yaml (`states[]`: when, title, text, ar, translit, en; `vices.items[]`: name, gloss, text,
// remedy; `virtues.items[]`: name, gloss, text). Nothing here is typed, trimmed or normalised: every string is copied
// as read, and `HeartSamplesTests` compares each one with its source scalar for scalar.
// Entries are chosen by position (the first two of each list, the longest description of each list, the longest
// name of the vices and of the virtues) and taken whole. A state has no source line in the content, so none is shown.
// A remedy is `**Remedy:** text` in the content; here the heading (`Remedy:`) and the text are the two parts of it.
// No frame text without a key is used: every word on these samples is from content/heart.yaml.
//
// Codepoints per copied field:
{comment_report}
/// One of the four states of the heart (content/heart.yaml `states[]`), whole. The content's `title` is the response.
struct PreviewHeartState: Equatable {{
    let when: String
    let response: String
    let explanation: String
    let arabic: String
    let transliteration: String
    let english: String
}}

/// One vice (content/heart.yaml `vices.items[]`), whole. `gloss` is the Arabic term in Latin letters, when it has one.
struct PreviewVice: Equatable {{
    let name: String
    let gloss: String?
    let description: String
    let remedyHeading: String
    let remedy: String
}}

/// One virtue (content/heart.yaml `virtues.items[]`), whole.
struct PreviewVirtue: Equatable {{
    let name: String
    let gloss: String?
    let description: String
}}

/// Heart samples for previews, the catalog and snapshot tests.
extension PreviewSamples {{
{state_lines}{vice_lines}{virtue_lines}}}
#endif
"""
    OUT.write_text(text, encoding="utf-8")
    print(f"wrote {OUT.relative_to(ROOT)}")
    for line in report:
        print(line)


if __name__ == "__main__":
    main()
