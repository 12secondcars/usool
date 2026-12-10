"""Compare the 99 Names and the phrases in content/ with Josh's islamicapi.com recordings (G1-31, H-08).

    cd tools && uv run python -m source_check            # print the report
    cd tools && uv run python -m source_check --write    # put it between the markers in the review packet

The comparison is codepoint for codepoint. Nothing is normalised, so two strings that look alike but are encoded
differently are reported as different, with every differing codepoint. The tool reads content/ and
api/tests/fixtures/islamicapi/ and writes only the marked section of docs/review-packets/g1-source-check.md.
It never changes content/ and never calls the live service. Every Arabic string in the report is copied by this
script from the file named beside it.

Content gives no entry number for a phrase, so each phrase is looked up in the recording by a letters-only key
(`letters_key`). The key only finds entries to compare with. It never decides a match: a match is an entry whose
`arabic` is codepoint-identical to the content string.
"""

import argparse
import hashlib
import json
import sys
import unicodedata
from collections.abc import Iterable, Iterator, Sequence
from dataclasses import dataclass
from pathlib import Path
from typing import Any, Literal, get_args

from pydantic import BaseModel, ValidationError

from build_content import schema
from build_content.loader import Content, load_content

REPO = Path(__file__).resolve().parents[2]
RECORDINGS = REPO / "api" / "tests" / "fixtures" / "islamicapi"
PACKET = REPO / "docs" / "review-packets" / "g1-source-check.md"
NAMES_RECORDING = "asma-ul-husna__language=en.json"
DUA_LIST_RECORDING = "dua__lang=en__type=translation.json"
DUA_170_RECORDING = "dua__dua_id=170__lang=en__type=translation.json"
NAMES_PATH = "/api/v1/asma-ul-husna/"
DUA_PATH = "/api/v1/dua/"
START = "<!-- g1-31:start (written by tools/source_check; rerun it instead of editing) -->"
END = "<!-- g1-31:end -->"

# The one phrase whose recorded entry the docs name: 09 §0 ("dua 170, after wudu") and the PRD's Wudu layout.
DECLARED = {("content/lessons/3.3.md", "b7"): 170}

# The marks api/tests/fixtures/guard.py refuses. That is a separate uv project, so they are repeated, not imported.
SYNTHETIC = ("_mock", "NOT A RECORDING", "SYNTHETIC TEST PAYLOAD")

Verdict = Literal["match", "differs", "not in the recording"]


class SourceError(Exception):
    """The recordings or the packet are not in a state this comparison can use."""


class SourceName(BaseModel):
    number: int
    name: str
    transliteration: str
    translation: str
    meaning: str


class SourceDua(BaseModel):
    dua_id: int
    arabic: str
    reference: str
    title: str


@dataclass(frozen=True)
class Difference:
    """One run of codepoints the two strings do not share. `at` counts codepoints from 0 in the content string."""

    at: int
    content: str
    source: str


def differences(content: str, source: str) -> list[Difference]:
    """The fewest codepoints to take out of one string and put into the other, as runs in reading order."""
    rows, columns = len(content), len(source)
    shared = [[0] * (columns + 1) for _ in range(rows + 1)]  # longest common subsequence of the two tails
    for row in range(rows - 1, -1, -1):
        for column in range(columns - 1, -1, -1):
            if content[row] == source[column]:
                shared[row][column] = shared[row + 1][column + 1] + 1
            else:
                shared[row][column] = max(shared[row + 1][column], shared[row][column + 1])
    found: list[Difference] = []
    row = column = 0
    while row < rows or column < columns:
        if row < rows and column < columns and content[row] == source[column]:
            row, column = row + 1, column + 1
            continue
        start, source_start = row, column
        while (row < rows or column < columns) and not (
            row < rows and column < columns and content[row] == source[column]
        ):
            if column == columns or (row < rows and shared[row + 1][column] >= shared[row][column + 1]):
                row += 1
            else:
                column += 1
        found.append(Difference(at=start, content=content[start:row], source=source[source_start:column]))
    return found


def letters_key(text: str) -> str:
    """The letters of a string, used only to find recording entries worth comparing with a phrase.

    Canonical decomposition, then only codepoints of category Lo are kept, with alef wasla (U+0671) read as alef
    (U+0627). Vowel marks, hamza marks, the dagger alef, tatweel, spaces, digits and signs all drop out."""
    letters = (char for char in unicodedata.normalize("NFD", text) if unicodedata.category(char) == "Lo")
    return "".join("ا" if char == "ٱ" else char for char in letters)


def read_recording(file: Path, path: str) -> Any:
    """The `data` of one recorded response, after checking it is a real recording of `path`."""
    if not file.is_file():
        raise SourceError(f"{file.name}: not recorded yet (H-08 records it)")
    text = file.read_text(encoding="utf-8")
    if any(mark in text for mark in SYNTHETIC):
        raise SourceError(f"{file.name}: carries a synthetic mark, so it is not a recording")
    try:
        body = json.loads(text)
        recorded_path, data = body["request"]["path"], body["response"]["data"]
    except (ValueError, KeyError, TypeError) as error:
        raise SourceError(f"{file.name}: not in the recorder's shape") from error
    if recorded_path != path:
        raise SourceError(f"{file.name}: records {recorded_path}, not {path}")
    return data


@dataclass(frozen=True)
class Pair:
    """One content string beside the recorded string it is said to come from."""

    file: str
    key: str
    field: str
    content: str
    source: str

    @property
    def matches(self) -> bool:
        return self.content == self.source

    @property
    def differences(self) -> list[Difference]:
        return differences(self.content, self.source)


NAME_FIELDS = (("ar", "name"), ("translit", "transliteration"), ("en", "translation"), ("meaning", "meaning"))


def compare_names(names: Sequence[schema.DivineName], source: Sequence[SourceName]) -> list[Pair]:
    by_number = {entry.number: entry for entry in source}
    wanted = [name.n for name in names]
    if sorted(by_number) != sorted(wanted) or len(source) != len(names):
        raise SourceError(f"the recording has {len(source)} names and content has {len(names)}; they do not line up")
    return [
        Pair("content/names.yaml", f"n: {name.n}", ours, getattr(name, ours), getattr(by_number[name.n], theirs))
        for name in names
        for ours, theirs in NAME_FIELDS
    ]


@dataclass(frozen=True)
class ContentPhrase:
    file: str
    key: str
    value: str
    cited: str | None  # the phrase's own `source` line, when it has one


def content_phrases(content: Content) -> list[ContentPhrase]:
    """Every Arabic phrase content/ holds outside `quran` blocks: phrase blocks, phrases in steps, the Heart states."""
    found: list[ContentPhrase] = []
    for lesson_id, lesson in content.lessons.items():
        file = f"content/lessons/{lesson_id}.md"
        for block in lesson.blocks:
            if isinstance(block, schema.PhraseBlock):
                found.append(ContentPhrase(file, block.id, block.ar, block.source))
            elif isinstance(block, schema.Steps):
                for step in block.steps:
                    held = [("phrase", step.phrase)] if step.phrase else []
                    held += [(f"phrases[{index}]", extra) for index, extra in enumerate(step.phrases or [])]
                    found += [
                        ContentPhrase(file, f"{block.id} step {step.n} {name}", phrase.ar, phrase.source)
                        for name, phrase in held
                    ]
    states = content.heart.states if content.heart else []
    found += [
        ContentPhrase("content/heart.yaml", f"states[{index}]", state.ar, None) for index, state in enumerate(states)
    ]
    return found


@dataclass(frozen=True)
class Candidate:
    """The recording entries that share one exact `arabic` string, compared with a content phrase."""

    entries: tuple[SourceDua, ...]
    differences: list[Difference]

    @property
    def ids(self) -> tuple[int, ...]:
        return tuple(entry.dua_id for entry in self.entries)

    @property
    def text(self) -> str:
        return self.entries[0].arabic


@dataclass(frozen=True)
class PhraseResult:
    phrase: ContentPhrase
    declared: int | None  # the entry the docs name for this phrase, if they name one
    candidates: list[Candidate]
    contained_in: tuple[int, ...]  # with no candidate: entries whose letters hold this phrase's letters

    @property
    def verdict(self) -> Verdict:
        decisive = [c for c in self.candidates if self.declared is None or self.declared in c.ids]
        if any(not candidate.differences for candidate in decisive):
            return "match"
        return "differs" if self.candidates else "not in the recording"


def compare_phrase(phrase: ContentPhrase, duas: Sequence[SourceDua], declared: int | None = None) -> PhraseResult:
    if declared is not None and all(entry.dua_id != declared for entry in duas):
        raise SourceError(f"{phrase.file} {phrase.key}: entry {declared} is not in the recording")
    key = letters_key(phrase.value)
    by_text: dict[str, list[SourceDua]] = {}
    for entry in duas:
        if entry.dua_id == declared or (entry.arabic and letters_key(entry.arabic) == key):
            by_text.setdefault(entry.arabic, []).append(entry)
    candidates = [Candidate(tuple(entries), differences(phrase.value, text)) for text, entries in by_text.items()]
    candidates.sort(key=lambda candidate: (len(candidate.differences), candidate.ids))
    inside = () if candidates or not key else tuple(e.dua_id for e in duas if key in letters_key(e.arabic))
    return PhraseResult(phrase, declared, candidates, inside)


def _codepoints(text: str) -> str:
    return " ".join(f"U+{ord(char):04X}" for char in text) or "nothing"


def _describe(found: Iterable[Difference]) -> str:
    """Each distinct difference once, with every place it occurs."""
    places: dict[tuple[str, str], list[int]] = {}
    for difference in found:
        places.setdefault((difference.content, difference.source), []).append(difference.at)
    return "<br>".join(
        f"content {_codepoints(content)}, recording {_codepoints(source)} (at {', '.join(map(str, at))})"
        for (content, source), at in places.items()
    )


def _cell(text: str) -> str:
    return text.replace("|", "\\|").replace("\n", "<br>")


def _table(header: Sequence[str], rows: Iterable[Sequence[str]]) -> list[str]:
    lines = ["| " + " | ".join(header) + " |", "|" + "---|" * len(header)]
    return [*lines, *("| " + " | ".join(row) + " |" for row in rows), ""]


def _mark(pair: Pair) -> str:
    return "match" if pair.matches else "differs"


def _count(pairs: Sequence[Pair]) -> str:
    return f"{sum(pair.matches for pair in pairs)} of {len(pairs)}"


def _names_sections(pairs: Sequence[Pair]) -> list[str]:
    by_field = {ours: [pair for pair in pairs if pair.field == ours] for ours, _ in NAME_FIELDS}
    arabic, translit, english, meaning = (by_field[ours] for ours, _ in NAME_FIELDS)
    return [
        "### 10.1 The 99 Names: Arabic",
        "",
        f"**{_count(arabic)} codepoint-identical.** `content/names.yaml` `ar` against the recording's `name`, "
        "paired by number.",
        "",
        *_table(
            ("Key", "Content `ar`", "Recording `name`", "Result", "Differing codepoints"),
            ((p.key, _cell(p.content), _cell(p.source), _mark(p), _describe(p.differences)) for p in arabic),
        ),
        "### 10.2 The 99 Names: transliteration and English name",
        "",
        f"**Transliteration: {_count(translit)} identical. English name: {_count(english)} identical.** "
        "`translit` against `transliteration`, `en` against `translation`.",
        "",
        *_table(
            (
                "Key",
                "Content `translit`",
                "Recording `transliteration`",
                "Result",
                "Content `en`",
                "Recording `translation`",
                "Result",
            ),
            (
                (t.key, _cell(t.content), _cell(t.source), _mark(t), _cell(e.content), _cell(e.source), _mark(e))
                for t, e in zip(translit, english, strict=True)
            ),
        ),
        "### 10.3 The 99 Names: meanings",
        "",
        f"**{_count(meaning)} identical.** `meaning` against the recording's `meaning`.",
        "",
        "<details><summary>All 99 pairs</summary>",
        "",
        *_table(
            ("Key", "Content `meaning`", "Recording `meaning`", "Result"),
            ((p.key, _cell(p.content), _cell(p.source), _mark(p)) for p in meaning),
        ),
        "</details>",
        "",
    ]


def _phrase_rows(result: PhraseResult) -> Iterator[Sequence[str]]:
    phrase = result.phrase
    where = f"`{phrase.file}` {phrase.key}"
    if not result.candidates:
        inside = ", ".join(map(str, result.contained_in))
        entry = "no entry has these letters" + (f"; they occur inside longer entries {inside}" if inside else "")
        verdict = f"{result.verdict} · TODO(content): no entry in the pinned duʿaʾ source"
        yield where, _cell(phrase.value), _cell(phrase.cited or ""), verdict, entry, "", ""
        return
    for index, candidate in enumerate(result.candidates):
        entries = "<br>".join(_cell(f"{e.dua_id} · {e.title} · {e.reference}") for e in candidate.entries)
        if result.declared in candidate.ids:
            entries += f"<br>(entry {result.declared} is the one the docs name)"
        yield (
            where,
            _cell(phrase.value) if index == 0 else "(same string)",
            _cell(phrase.cited or "") if index == 0 else "",
            result.verdict if index == 0 else "also compared",
            entries,
            _cell(candidate.text),
            _describe(candidate.differences) or "none: identical",
        )


def _phrases_section(results: Sequence[PhraseResult]) -> list[str]:
    counts = {verdict: sum(result.verdict == verdict for result in results) for verdict in get_args(Verdict)}
    return [
        "### 10.4 Duʿaʾ and other phrases",
        "",
        f"**{len(results)} phrases: " + ", ".join(f"{count} {verdict}" for verdict, count in counts.items()) + ".** "
        "Each row is one Arabic string in content, compared with every recording entry that has the same letters. "
        "Where several entries carry the same letters with different marks, each distinct recorded string has its "
        "own row.",
        "",
        *_table(
            (
                "Where",
                "Content Arabic",
                "Cited in content",
                "Result",
                "Recording entry (id · title · reference)",
                "Recording `arabic`",
                "Differing codepoints",
            ),
            (row for result in results for row in _phrase_rows(result)),
        ),
    ]


def _kinds_and_legend(pairs: Sequence[Pair], results: Sequence[PhraseResult]) -> list[str]:
    in_names = [{(d.content, d.source) for d in pair.differences} for pair in pairs if pair.field == "ar"]
    closest = [
        {(d.content, d.source) for d in result.candidates[0].differences} for result in results if result.candidates
    ]
    kinds = sorted({kind for kinds in in_names + closest for kind in kinds})
    others = [d for result in results for candidate in result.candidates[1:] for d in candidate.differences]
    chars = sorted(
        {char for content, source in kinds for char in content + source}
        | {c for d in others for c in d.content + d.source}
    )
    return [
        "### 10.5 Kinds of difference",
        "",
        "Each distinct difference, with the number of Names and the number of phrases that show it at least once. "
        "A phrase is counted against its first recording row in 10.4, the entry with the fewest differences.",
        "",
        *_table(
            ("Content", "Recording", "Names", "Phrases"),
            (
                (
                    _codepoints(content),
                    _codepoints(source),
                    str(sum((content, source) in found for found in in_names)),
                    str(sum((content, source) in found for found in closest)),
                )
                for content, source in kinds
            ),
        ),
        "### 10.6 Codepoints named in the differences",
        "",
        *_table(("Codepoint", "Unicode name"), ((_codepoints(c), unicodedata.name(c, "(no name)")) for c in chars)),
    ]


METHOD = (
    "**Method.** `tools/source_check` (`cd tools && uv run python -m source_check`) read `content/` through the "
    "content loader and the recordings as committed, and compared each pair of strings codepoint for codepoint. "
    "Nothing was normalised: two strings that render alike but are encoded differently are listed as different. "
    '"At" counts codepoints from 0 in the content string. A Name is paired with the recorded name of the same '
    "number. Content gives no entry number for a phrase, so each phrase was looked up in the recording by a "
    "letters-only key (canonical decomposition, codepoints of category Lo only, alef wasla read as alef). The key "
    "only finds entries to compare with and hides hamza and vowel differences, so it never decides a match: "
    '"match" means an entry whose `arabic` is codepoint-identical. Every Arabic string below was copied by the '
    "script from the file named beside it; none was typed."
)


def render(pairs: Sequence[Pair], results: Sequence[PhraseResult], *, provenance: Sequence[str]) -> str:
    lines = [
        START,
        "## 10. The 99 Names and the duʿaʾ texts against the islamicapi.com recordings (G1-31)",
        "",
        "**Compared.**",
        "",
        *(f"- {line}" for line in provenance),
        "",
        METHOD,
        "",
        *_names_sections(pairs),
        *_phrases_section(results),
        *_kinds_and_legend(pairs, results),
        END,
    ]
    return "\n".join(lines) + "\n"


def write_section(packet: Path, section: str) -> None:
    """Replace what lies between the markers in the packet, and nothing else."""
    text = packet.read_text(encoding="utf-8")
    if text.count(START) != 1 or text.count(END) != 1 or text.index(START) > text.index(END):
        raise SourceError(f"{packet.name}: the g1-31 markers are missing or repeated; add them where the section goes")
    before, after = text[: text.index(START)], text[text.index(END) + len(END) :]
    packet.write_text(before + section.removesuffix("\n") + after, encoding="utf-8")


def _sha256(file: Path) -> str:
    return hashlib.sha256(file.read_bytes()).hexdigest()


def build_report() -> str:
    content = load_content(REPO)
    if content.errors or content.names is None:
        raise SourceError("content/ does not load: " + "; ".join(content.errors[:3]))
    try:
        names = [
            SourceName.model_validate(n) for n in read_recording(RECORDINGS / NAMES_RECORDING, NAMES_PATH)["names"]
        ]
        duas = [SourceDua.model_validate(d) for d in read_recording(RECORDINGS / DUA_LIST_RECORDING, DUA_PATH)]
        alone = SourceDua.model_validate(read_recording(RECORDINGS / DUA_170_RECORDING, DUA_PATH))
    except (ValidationError, KeyError, TypeError) as error:
        raise SourceError(f"a recording is not in the shape islamicapi.com returned on 7 Dec 2026: {error}") from error
    phrases = content_phrases(content)
    results = [compare_phrase(phrase, duas, DECLARED.get((phrase.file, phrase.key))) for phrase in phrases]
    listed = next((entry for entry in duas if entry.dua_id == alone.dua_id), None)
    same = "the same" if listed is not None and listed.arabic == alone.arabic else "NOT the same"
    folder = RECORDINGS.relative_to(REPO)
    provenance = [
        f"`content/names.yaml` ({len(content.names.names)} names) against `{folder}/{NAMES_RECORDING}` "
        f"({len(names)} names, sha256 `{_sha256(RECORDINGS / NAMES_RECORDING)}`).",
        f"{len(phrases)} phrases ({sum(p.file != 'content/heart.yaml' for p in phrases)} in `phrase` blocks and steps "
        f"of `content/lessons/*.md`, {sum(p.file == 'content/heart.yaml' for p in phrases)} in `content/heart.yaml`) "
        f"against `{folder}/{DUA_LIST_RECORDING}` ({len(duas)} entries, {sum(bool(d.arabic) for d in duas)} with "
        f"Arabic, sha256 `{_sha256(RECORDINGS / DUA_LIST_RECORDING)}`).",
        f"`{folder}/{DUA_170_RECORDING}` (sha256 `{_sha256(RECORDINGS / DUA_170_RECORDING)}`): its `arabic` is "
        f"{same} codepoints as entry {alone.dua_id} of the list, so the list is used throughout.",
    ]
    return render(compare_names(content.names.names, names), results, provenance=provenance)


def main(argv: Sequence[str]) -> int:
    parser = argparse.ArgumentParser(prog="source_check", description=__doc__.splitlines()[0])
    parser.add_argument("--write", action="store_true", help=f"replace the marked section of {PACKET.name}")
    arguments = parser.parse_args(argv)
    try:
        report = build_report()
        if arguments.write:
            write_section(PACKET, report)
            print(f"wrote the G1-31 section of {PACKET.relative_to(REPO)}")
        else:
            sys.stdout.write(report)
    except SourceError as error:
        print(f"source_check: {error}", file=sys.stderr)
        return 2
    return 0
