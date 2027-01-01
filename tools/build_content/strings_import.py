"""Copy the system copy in Content Spec section 7 into the app's String Catalogs.

    cd tools && uv run python -m build_content.strings_import

Writes ``ios/Usool/Resources/Localizable.xcstrings`` and ``InfoPlist.xcstrings``, and the report
``docs/review-packets/strings-omitted.md``. The script only slices ``docs/09-content-spec.md`` and moves its text,
byte for byte, into the catalogs (the Opening dedication included). It never rewords, "fixes" or invents anything. A
doc that doesn't have the expected shape is refused.

The rule: every string section 7 writes is in a catalog under a key the doc names, or it is listed in the report with
its doc line and the reason no key could be derived. Nothing is dropped silently and no key name is invented. A string
is left out of the catalog when
 - the doc names one key for a value that holds " · " (a pair of strings or a literal separator; the doc does not say);
 - it is a variant ("· (on devices without Face ID) ...", "· Buttons: ...", "· row: ...") with no key of its own;
 - the doc lists it without any key, or under a parent that gives no key path;
 - the doc leaves the cell unwritten ("use prototype ...").
Lesson text, check-ins and tour copy (7.3) are not in the catalog (they live in the content pack).
"""

from __future__ import annotations

import json
import re
import sys
from collections.abc import Callable
from dataclasses import dataclass, field
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
DOC = REPO / "docs" / "09-content-spec.md"
OUT = REPO / "ios" / "Usool" / "Resources"
REPORT = REPO / "docs" / "review-packets" / "strings-omitted.md"

PREFIX = {
    "7.1": "opening",
    "7.2": "welcome",
    "7.4": "today",
    "7.5": "permissions",
    "7.6": "notifications",
    "7.8": "circle",
    "7.9": "settings",
    "7.10": "report",
    "7.11": "path",
    "7.12": "tour",
    "7.13": "checkin",
    "7.14": "guide",
    "7.15": "largeSteps",
    "7.16": "prayerTab",
    "7.17": "qiblah",
    "7.18": "zakat",
    "7.19": "schools", "7.20": "words", "7.21": "names",
}
_KEY = re.compile(r"(?:^|\s·\s)`(?P<key>[A-Za-z][\w.]*)`(?: \([^)]*\))?: ")
_GROUP = re.compile(r"\(`(?P<prefix>[\w.]+)\.\*`\):$")
_PLIST = re.compile(r"^- iOS purpose string \(`(?P<key>NS\w+)`\): (?P<text>.+)$")
_VARIANT_CUTS = (" · (", " · Buttons:", " · row:")
_EDITORIAL = re.compile(r" \*\(Book attribution wording final only after.*\)\*$")
_SKIP_CELLS = ("n/a", "(prototype)")
_UNWRITTEN_CELL = "(use prototype"
_TABLE_KEYS = ("`empty.", "`error.", "`banner.")

# Lines that are notes for the maintainers, not copy. Listed (not skipped silently) in the report.
_NOT_COPY = (
    ("All UI strings live in", "an introduction to the section"),
    ("The compass on iOS needs no separate permission", "a note about the old v1.0 string"),
    ("v1.0's `error.compassDenied`", "a note about the old v1.0 string"),
    ("- Partner data (names", "a rule about the data source, not copy"),
)

REASON_PAIR = (
    "the doc names one key for this value and the value holds ' · ': it may be one string with a literal "
    "separator or two strings, and the doc does not say, so it is not guessed"
)
REASON_VARIANT = "a variant written after ' · ' with no key of its own in the doc"
REASON_NO_PATH = "the doc names `{key}` but gives no key path to it (the parent line has no key)"
REASON_NO_KEY = "the doc writes this without naming any key"
REASON_UNWRITTEN = "the doc leaves this unwritten ('use prototype ...')"


class StringsError(ValueError):
    pass


@dataclass
class Omission:
    """One doc line with at least one string that is not in a catalog, and why (label is a key or a short name)."""

    line_no: int
    line: str
    items: list[tuple[str, str]] = field(default_factory=list)


def _sections(doc: str) -> dict[str, list[tuple[int, str]]]:
    lines = doc.split("\n")
    try:
        start = lines.index("## 7. System copy (finished)")
        end = next(i for i in range(start + 1, len(lines)) if lines[i].startswith("## 8. "))
    except (ValueError, StopIteration) as error:
        raise StringsError("section 7 not found in docs/09") from error
    out: dict[str, list[tuple[int, str]]] = {}
    current = ""
    for i in range(start, end):
        m = re.match(r"### (7\.\d+) ", lines[i])
        if m:
            current = m.group(1)
        out.setdefault(current, []).append((i + 1, lines[i]))
    return out


def _pairs(body: str) -> list[tuple[str, str]]:
    found = list(_KEY.finditer(body))
    pairs = []
    for i, m in enumerate(found):
        end = found[i + 1].start() if i + 1 < len(found) else len(body)
        pairs.append((m.group("key"), body[m.end() : end]))
    return pairs


def _split_variant(value: str) -> tuple[str, str | None]:
    """(the written string, a variant that follows it or None), without the maintainers' editorial note."""
    for marker in _VARIANT_CUTS:
        if marker in value:
            main, variant = value.split(marker, 1)
            return _EDITORIAL.sub("", main), marker.removeprefix(" · ") + variant
    return _EDITORIAL.sub("", value), None


def build(doc_text: str | None = None) -> tuple[dict[str, str], dict[str, str], list[Omission]]:
    """Return (strings, plist strings, omissions)."""
    doc = doc_text if doc_text is not None else DOC.read_text(encoding="utf-8")
    strings: dict[str, str] = {}
    omissions: dict[int, Omission] = {}
    sections = _sections(doc)

    def omit(line_no: int, line: str, label: str, reason: str) -> None:
        omissions.setdefault(line_no, Omission(line_no, line)).items.append((label, reason))

    for num, prefix in PREFIX.items():
        group: str | None = None
        parent: str | None = None
        for line_no, line in sections.get(num, []):
            if _PLIST.match(line):
                continue
            m = re.match(r"^(\s*)- (.*)$", line)
            if not m:
                if line.strip() not in ("", "---") and not line.startswith("#") and not _is_not_copy(line):
                    omit(line_no, line, "unnamed strings", REASON_NO_KEY)
                continue
            indent, body = len(m.group(1)), m.group(2)
            if indent == 0:
                group = parent = None
                g = _GROUP.search(body)
                if g:
                    group = g.group("prefix")
                    continue
            if _is_not_copy(line):
                continue
            pairs = _pairs(body)
            if not pairs:
                omit(line_no, line, "unnamed strings", REASON_NO_KEY)
                continue
            if indent == 0:
                parent = pairs[0][0]
            for key, value in pairs:
                path = _path(prefix, group, parent, key, nested=indent > 0)
                text, variant = _split_variant(value)
                if path is None:
                    omit(line_no, line, key, REASON_NO_PATH.format(key=key))
                    continue
                if " · " in text:
                    omit(line_no, line, path, REASON_PAIR)
                else:
                    strings[path] = text
                if variant is not None:
                    omit(line_no, line, path, REASON_VARIANT)

    for line_no, line in sections.get("7.7", []):
        _table_row(line_no, line, strings, omit)

    plist = {}
    for ln in doc.splitlines():
        m = _PLIST.match(ln)
        if m:
            plist[m.group("key")] = m.group("text")
    return strings, plist, [omissions[n] for n in sorted(omissions)]


def _path(prefix: str, group: str | None, parent: str | None, key: str, nested: bool) -> str | None:
    """The full key, built only from names the doc writes; None when the doc gives no path to it."""
    if group is not None:
        # A group header writes the full path ("`today.prayerDesc.*`"): the section prefix is already in it.
        head = group if group.startswith(prefix + ".") else f"{prefix}.{group}"
        return f"{head}.{key}"
    if not nested:
        return f"{prefix}.{key}"
    return f"{prefix}.{parent}.{key}" if parent is not None else None


def _is_not_copy(line: str) -> bool:
    return any(line.startswith(start) for start, _ in _NOT_COPY)


def _table_row(line_no: int, line: str, strings: dict[str, str], omit: Callable[[int, str, str, str], None]) -> None:
    cells = [c.strip() for c in line.strip().strip("|").split(" | ")]
    if len(cells) != 4 or not cells[0].startswith(_TABLE_KEYS):
        return
    key = cells[0].strip("`")
    for name, cell in zip(("title", "body", "action"), cells[1:], strict=True):
        full = f"{key}.{name}"
        if cell.startswith(_SKIP_CELLS):
            continue
        if cell.startswith(_UNWRITTEN_CELL):
            omit(line_no, line, full, REASON_UNWRITTEN)
        elif " · " in cell:
            omit(line_no, line, full, REASON_PAIR)
        else:
            strings[full] = cell


def _catalog(values: dict[str, str]) -> str:
    entries = {
        key: {"extractionState": "manual", "localizations": {"en": {"stringUnit": {"state": "translated", "value": v}}}}
        for key, v in sorted(values.items())
    }
    data = {"sourceLanguage": "en", "strings": entries, "version": "1.0"}
    return json.dumps(data, ensure_ascii=False, indent=2) + "\n"


def report_text(doc_text: str | None = None) -> str:
    doc = doc_text if doc_text is not None else DOC.read_text(encoding="utf-8")
    strings, _, omissions = build(doc)
    sections = _sections(doc)
    out = [
        "# Strings in 09 section 7 that are not in the String Catalogs",
        "",
        "Generated by `python -m build_content.strings_import` (tools/build_content/strings_import.py). Do not edit.",
        "",
        "Rule: every string section 7 writes is in `Localizable.xcstrings` or `InfoPlist.xcstrings` under a key the "
        "doc names, or it is listed here with its doc line and the reason no key could be derived. Nothing is dropped "
        "silently, no key name is invented and no copy is written by the script. Each entry quotes the doc line "
        "verbatim. Josh or the orchestrator decides what to do with each (for example, name a key in 09).",
        "",
        f"{len(strings)} strings are in the catalog; {len(omissions)} doc lines have something that is not.",
        "",
    ]
    for item in omissions:
        out += [f"## docs/09 line {item.line_no}", "", f"> {item.line}", ""]
        out += [f"- `{label}`: {reason}" for label, reason in item.items]
        out.append("")
    out += ["## Lines that are not copy, or not in the catalog by design", ""]
    for line_no, line in sections.get("7.3", []):
        if line.strip() and not line.startswith("#"):
            out += [f"- docs/09 line {line_no} (7.3 Tour): tour copy lives in the content pack, not the catalog", ""]
            out += [f"  > {line}", ""]
    for num in sections:
        for line_no, line in sections[num]:
            for start, why in _NOT_COPY:
                if line.startswith(start):
                    out += [f"- docs/09 line {line_no}: {why}", "", f"  > {line}", ""]
    heading_done = False
    for num in sections:
        for line_no, line in sections[num]:
            note = _EDITORIAL.search(line)
            if note is None:
                continue
            if not heading_done:
                out += ["## Editorial notes cut from a value", ""]
                heading_done = True
            out += [
                f"- docs/09 line {line_no}: the trailing note to the maintainers is not copy and is not in the catalog",
                "",
                f"  > {note.group(0).strip()}",
                "",
            ]
    return "\n".join(out)


def write(out: Path = OUT, report: Path = REPORT) -> list[Omission]:
    strings, plist, omissions = build()
    for text in (*strings.values(), *plist.values()):
        if "—" in text:
            raise StringsError("em dash in system copy")
    out.mkdir(parents=True, exist_ok=True)
    (out / "Localizable.xcstrings").write_text(_catalog(strings), encoding="utf-8")
    (out / "InfoPlist.xcstrings").write_text(_catalog(plist), encoding="utf-8")
    report.parent.mkdir(parents=True, exist_ok=True)
    report.write_text(report_text(), encoding="utf-8")
    return omissions


def main() -> int:
    omissions = write()
    strings, plist, _ = build()
    print(f"wrote {len(strings)} strings and {len(plist)} Info.plist strings to {OUT}")
    print(f"wrote {REPORT.relative_to(REPO)}: {len(omissions)} doc lines with strings not in the catalog")
    for item in omissions:
        for label, _ in item.items:
            print(f"TODO(content): {label} (docs/09 line {item.line_no}, see the report)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
