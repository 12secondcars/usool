# /// script
# requires-python = ">=3.11"
# dependencies = ["pyyaml>=6.0,<7"]
# ///
"""Writes Sources/UsoolUI/Previews/WordsG2PreviewSamples.swift.

Run with the tools project's locked dependencies (PyYAML is among them), from the repository root:

    cd tools && uv run python ../ios/Packages/UsoolUI/Scripts/generate_words_preview_samples.py

A second run changes nothing.

Every string in the output is copied from a source file by this script. Nothing is typed, trimmed, normalised or
reformatted: the YAML is read as UTF-8 and the strings are written out as they were read (no `unicodedata`, no
`strip`, no `casefold`). Arabic is sacred data (CLAUDE.md rule 1): this script is the only way it gets into Swift.

Reads, and only reads:
  content/words.yaml    `words[]` (id, translit, en, ar, definition, set): the word entries
  content/names.yaml    `names[]` (n, translit, ar, en, meaning): the 99 Names
  content/stages.yaml   the stage whose `dimension` is `iman`: `kicker` (the set name) and `dimLabel` (its first part
                        is the dimension name)
  content/lessons/2.4.md  front matter `title` ("The 99 Names of God")
  prototype/txt/Words.txt the frame text that has no key anywhere else, checked byte for byte

Samples are chosen by position, never by taste, and each entry is taken whole:
  words: the first two words of the first set in the file, the word with the longest transliteration and the word
         with the longest definition (in codepoints, over all sets; the first wins a tie)
  names: the first three, the last, the one with the longest meaning and the one with the longest transliteration
         (the first wins a tie)

A second file, Sources/UsoolUI/Previews/WordsG2AllNamesSamples.swift, holds `allNames`: every entry of
content/names.yaml in the file's order, each whole, two lines per entry (the list of 99 the laziness test of
`BorderedList` builds). It is a separate file only to stay under the file length limit.
"""

from __future__ import annotations

import re
import sys
from pathlib import Path
from typing import Any

import yaml

ROOT = Path(__file__).resolve().parents[4]
WORDS = ROOT / "content/words.yaml"
NAMES = ROOT / "content/names.yaml"
STAGES = ROOT / "content/stages.yaml"
LESSON = ROOT / "content/lessons/2.4.md"
FRAME = ROOT / "prototype/txt/Words.txt"
OUT = ROOT / "ios/Packages/UsoolUI/Sources/UsoolUI/Previews/WordsG2PreviewSamples.swift"
OUT_ALL = ROOT / "ios/Packages/UsoolUI/Sources/UsoolUI/Previews/WordsG2AllNamesSamples.swift"

# The entry card's caption has no key in content/, the app catalog or docs/09. It is the frame's own words.
ENTRY_CAPTION = "Every Name, with its transliteration, translation and meaning"


def swift(text: str) -> str:
    """A Swift string literal. Only the backslash and the double quote are escaped; every other scalar is kept."""
    return '"' + text.replace("\\", "\\\\").replace('"', '\\"') + '"'


def scalars(text: str) -> int:
    return len(text)  # Python str is a sequence of code points: the codepoint count.


def front_matter_title(path: Path) -> str:
    text = path.read_text(encoding="utf-8")
    block = text.split("---\n")[1]
    title = yaml.safe_load(block)["title"]
    if not isinstance(title, str):
        sys.exit(f"the front matter title of {path} is not a string")
    return title


def longest(entries: list[dict[str, Any]], key: str) -> dict[str, Any]:
    best = entries[0]
    for entry in entries[1:]:
        if len(entry[key]) > len(best[key]):  # strictly longer: the first wins a tie
            best = entry
    return best


def word_literal(word: dict[str, Any], role: str, report: list[str]) -> str:
    for field in ("translit", "en", "ar", "definition"):
        report.append(
            f"{role}: content/words.yaml words[id={word['id']}].{field}: {scalars(word[field])} codepoints"
        )
    return (
        "PreviewWord(\n"
        f'        id: {swift(word["id"])}, transliteration: {swift(word["translit"])},\n'
        f'        english: {swift(word["en"])}, arabic: {swift(word["ar"])},\n'
        f'        definition: {swift(word["definition"])}\n    )'
    )


def name_literal(name: dict[str, Any], role: str, report: list[str]) -> str:
    for field in ("translit", "ar", "en", "meaning"):
        report.append(f"{role}: content/names.yaml names[n={name['n']}].{field}: {scalars(name[field])} codepoints")
    return (
        "PreviewName(\n"
        f'        number: {name["n"]}, transliteration: {swift(name["translit"])},\n'
        f'        arabic: {swift(name["ar"])}, english: {swift(name["en"])},\n'
        f'        meaning: {swift(name["meaning"])}\n    )'
    )


def main() -> None:
    words = yaml.safe_load(WORDS.read_text(encoding="utf-8"))["words"]
    names = yaml.safe_load(NAMES.read_text(encoding="utf-8"))["names"]
    stages = yaml.safe_load(STAGES.read_text(encoding="utf-8"))["stages"]
    frame = FRAME.read_text(encoding="utf-8")

    first_set = words[0]["set"]
    in_first_set = [w for w in words if w["set"] == first_set]
    if [w["id"] for w in in_first_set] != [w["id"] for w in words[: len(in_first_set)]]:
        sys.exit("the first set is not contiguous at the top of words.yaml")
    set_size = len(in_first_set)

    stage = next(s for s in stages if s.get("dimension") == first_set)
    set_name = stage["kicker"]
    dimension_name = stage["dimLabel"].split(" · ")[0]
    header_line = f"{dimension_name} · {set_size} words"
    # The frame shows the set name over "Iman · 16 words": the content and the frame must agree.
    if set_name not in frame.splitlines() or header_line not in frame.splitlines():
        sys.exit(f"the frame does not show {set_name!r} over {header_line!r}")
    if ENTRY_CAPTION not in frame.splitlines():
        sys.exit("the entry card caption is not a line of prototype/txt/Words.txt")
    entry_title = front_matter_title(LESSON)
    if entry_title not in frame.splitlines():
        sys.exit("the entry card title (lesson 2.4's title) is not a line of prototype/txt/Words.txt")
    allah = next(w for w in words if w["id"] == "allah")
    if allah["ar"] not in frame.splitlines():
        sys.exit("the Name of God in content/words.yaml is not the frame's Arabic line")
    if not re.fullmatch(r"[a-z]+", first_set):
        sys.exit("unexpected set id")

    report: list[str] = []
    picked_words = {
        "firstWord": words[0],
        "secondWord": words[1],
        "longestTransliterationWord": longest(words, "translit"),
        "longestDefinitionWord": longest(words, "definition"),
    }
    picked_names = {
        "firstName": names[0],
        "secondName": names[1],
        "thirdName": names[2],
        "lastName": names[-1],
        "longestMeaningName": longest(names, "meaning"),
        "longestTransliterationName": longest(names, "translit"),
    }
    word_lines = "".join(
        f"    /// content/words.yaml, the entry `{word['id']}` ({role})\n"
        f"    static let {role} = {word_literal(word, role, report)}\n"
        for role, word in picked_words.items()
    )
    name_lines = "".join(
        f"    /// content/names.yaml, the entry `n: {name['n']}` ({role})\n"
        f"    static let {role} = {name_literal(name, role, report)}\n"
        for role, name in picked_names.items()
    )
    comment_report = "".join(f"//   {line}\n" for line in report)

    text = f"""#if DEBUG
// GENERATED by ios/Packages/UsoolUI/Scripts/generate_words_preview_samples.py. Do not edit; run the script.
// Sources: content/words.yaml, content/names.yaml, content/stages.yaml, content/lessons/2.4.md (front matter `title`)
// and prototype/txt/Words.txt. Nothing here is typed, trimmed or normalised: every string is copied as read, and
// `WordsSamplesTests` compares each one with its source scalar for scalar.
// Entries are chosen by position (first two words of the first set, the longest transliteration, the longest
// definition; the first three Names, the last, the longest meaning) and taken whole.
//
// FRAME TEXT, NO KEY: `namesEntryCaption` is the prototype's own words ("{ENTRY_CAPTION}"), byte for byte as in
// prototype/txt/Words.txt. It has no key in content/, the app catalog or docs/09.
//
// Codepoints per copied field:
{comment_report}/// One entry of content/words.yaml, whole.
struct PreviewWord: Equatable {{
    let id: String
    let transliteration: String
    let english: String
    let arabic: String
    let definition: String
}}

/// One entry of content/names.yaml, whole.
struct PreviewName: Equatable {{
    let number: Int
    let transliteration: String
    let arabic: String
    let english: String
    let meaning: String
}}

/// Words and Names samples for previews, the catalog and snapshot tests.
extension PreviewSamples {{
{word_lines}{name_lines}    /// content/stages.yaml, the stage whose `dimension` is `{first_set}` (`kicker`)
    static let wordSetName = {swift(set_name)}
    /// content/stages.yaml, the same stage (`dimLabel`, the part before the dot)
    static let wordSetDimension = {swift(dimension_name)}
    /// the number of entries of content/words.yaml in the set `{first_set}`, counted by the script
    static let wordSetCount = {set_size}
    /// content/words.yaml, the entry `allah` (`ar`): the Name of God, as the entry card shows it
    static let namesEntryArabic = {swift(allah["ar"])}
    /// content/lessons/2.4.md front matter `title`
    static let namesEntryTitle = {swift(entry_title)}
    /// FRAME TEXT, NO KEY (prototype/txt/Words.txt)
    static let namesEntryCaption = {swift(ENTRY_CAPTION)}
}}
#endif
"""
    OUT.write_text(text, encoding="utf-8")
    every_name = "".join(
        f"        PreviewName(number: {name['n']}, transliteration: {swift(name['translit'])}, "
        f"arabic: {swift(name['ar'])},\n"
        f"                    english: {swift(name['en'])}, meaning: {swift(name['meaning'])}),\n"
        for name in names
    )
    all_text = f"""#if DEBUG
// GENERATED by ios/Packages/UsoolUI/Scripts/generate_words_preview_samples.py. Do not edit; run the script.
// Source: content/names.yaml (`names[]`: n, translit, ar, en, meaning). Nothing here is typed, trimmed or normalised:
// every string is copied as read, and `WordsSamplesTests` compares each entry with its source scalar for scalar.

extension PreviewSamples {{
    /// content/names.yaml, every entry of `names[]` in the file's order, each whole
    static let allNames: [PreviewName] = [
{every_name}    ]
}}
#endif
"""
    OUT_ALL.write_text(all_text, encoding="utf-8")
    print(f"wrote {OUT.relative_to(ROOT)}")
    for line in report:
        print(line)


if __name__ == "__main__":
    main()
