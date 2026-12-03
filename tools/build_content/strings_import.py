"""Copy the system copy in Content Spec section 7 into the app's String Catalogs.

    cd tools && uv run python -m build_content.strings_import

Writes ``ios/Usool/Resources/Localizable.xcstrings`` and ``InfoPlist.xcstrings``. The script only slices
``docs/09-content-spec.md`` and moves its text, byte for byte, into the catalogs (the Opening dedication
included). It never rewords or "fixes" anything. A doc that doesn't have the expected shape is refused.

Left out on purpose (reported as ``TODO(content)``, printed on every run): an entry the doc gives as an unnamed
pair ("A · B", two strings with no key for the second) or leaves unwritten. Values with a trailing variant
("· (on devices without Face ID) ...", "· Buttons: ...") keep only the first, named string.
Lesson text, check-ins and tour copy are not in the catalog (they live in the content pack).
"""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
DOC = REPO / "docs" / "09-content-spec.md"
OUT = REPO / "ios" / "Usool" / "Resources"

PREFIX = {
    "7.1": "opening",
    "7.2": "welcome",
    "7.4": "today",
    "7.5": "permissions",
    "7.6": "notifications",
    "7.8": "circle",
    "7.9": "settings",
    "7.10": "report",
}
_KEY = re.compile(r"(?:^|\s·\s)`(?P<key>[A-Za-z][\w.]*)`(?: \([^)]*\))?: ")
_GROUP = re.compile(r"\(`(?P<prefix>[\w.]+)\.\*`\):$")
_PLIST = re.compile(r"^- iOS purpose string \(`(?P<key>NS\w+)`\): (?P<text>.+)$")
_INTRO = re.compile(r"^- Intro \(verbatim\): (?P<text>.+)$")
_VARIANT_CUTS = (" · (", " · Buttons:", " · row:")
_EDITORIAL = re.compile(r" \*\(Book attribution wording final only after.*\)\*$")
_SKIP_CELLS = ("n/a", "(prototype)", "(use prototype")
_TABLE_KEYS = ("`empty.", "`error.", "`banner.")


class StringsError(ValueError):
    pass


def _sections(doc: str) -> dict[str, list[str]]:
    start = doc.find("\n## 7. System copy (finished)\n")
    if start < 0:
        raise StringsError("section 7 not found in docs/09")
    body = doc[start:].split("\n## 8. ", 1)[0]
    out: dict[str, list[str]] = {}
    current = ""
    for line in body.splitlines():
        m = re.match(r"### (7\.\d+) ", line)
        if m:
            current = m.group(1)
        out.setdefault(current, []).append(line)
    return out


def _pairs(body: str) -> list[tuple[str, str]]:
    found = list(_KEY.finditer(body))
    pairs = []
    for i, m in enumerate(found):
        end = found[i + 1].start() if i + 1 < len(found) else len(body)
        pairs.append((m.group("key"), body[m.end() : end]))
    return pairs


def _clean(value: str) -> str:
    for marker in _VARIANT_CUTS:
        value = value.split(marker, 1)[0]
    return _EDITORIAL.sub("", value)


def build(doc_text: str | None = None) -> tuple[dict[str, str], dict[str, str], list[str]]:
    """Return (strings, plist strings, omitted keys)."""
    doc = doc_text if doc_text is not None else DOC.read_text(encoding="utf-8")
    strings: dict[str, str] = {}
    omitted: list[str] = []
    sections = _sections(doc)

    for num, prefix in PREFIX.items():
        group: str | None = None
        for line in sections.get(num, []):
            m = re.match(r"^(\s*)- (.*)$", line)
            if not m:
                continue
            indent, body = len(m.group(1)), m.group(2)
            if indent == 0:
                group = None
                g = _GROUP.search(body)
                if g:
                    group = g.group("prefix")
                    continue
            elif group is None:
                # A nested list under a parent that gives no key path: its members are unnamed.
                continue
            if _PLIST.match(line):
                continue
            for key, value in _pairs(body):
                full = f"{prefix}.{group + '.' if group else ''}{key}"
                text = _clean(value)
                if " · " in text:
                    omitted.append(full)
                else:
                    strings[full] = text

    for ln in sections.get("7.8", []):
        m = _INTRO.match(ln)
        if m:
            strings["circle.intro"] = m.group("text")

    plist = {}
    for ln in doc.splitlines():
        m = _PLIST.match(ln)
        if m:
            plist[m.group("key")] = m.group("text")

    _table(sections.get("7.7", []), strings, omitted)

    # The nested start-question choices are unnamed pairs: kept out of the catalog, named in the report.
    return strings, plist, sorted(set(omitted) | set(_unnamed_choices(sections)))


def _unnamed_choices(sections: dict[str, list[str]]) -> list[str]:
    keys = []
    inside = False
    for ln in sections.get("7.2", []):
        if ln.startswith("- `startQuestion`"):
            inside = True
            continue
        if inside:
            m = re.match(r"^  - `(\w+)`: ", ln)
            if not m:
                break
            keys.append(f"welcome.startQuestion.{m.group(1)}")
    return keys


def _table(lines: list[str], strings: dict[str, str], omitted: list[str]) -> None:
    for line in lines:
        cells = [c.strip() for c in line.strip().strip("|").split(" | ")]
        if len(cells) != 4 or not cells[0].startswith(_TABLE_KEYS):
            continue
        key = cells[0].strip("`")
        for name, cell in zip(("title", "body", "action"), cells[1:], strict=True):
            full = f"{key}.{name}"
            if cell.startswith(_SKIP_CELLS):
                if cell.startswith("(use prototype"):
                    omitted.append(full)
                continue
            if " · " in cell:
                omitted.append(full)
            else:
                strings[full] = cell


def _catalog(values: dict[str, str]) -> str:
    entries = {
        key: {"extractionState": "manual", "localizations": {"en": {"stringUnit": {"state": "translated", "value": v}}}}
        for key, v in sorted(values.items())
    }
    data = {"sourceLanguage": "en", "strings": entries, "version": "1.0"}
    return json.dumps(data, ensure_ascii=False, indent=2) + "\n"


def write(out: Path = OUT) -> list[str]:
    strings, plist, omitted = build()
    for text in (*strings.values(), *plist.values()):
        if "—" in text:
            raise StringsError("em dash in system copy")
    out.mkdir(parents=True, exist_ok=True)
    (out / "Localizable.xcstrings").write_text(_catalog(strings), encoding="utf-8")
    (out / "InfoPlist.xcstrings").write_text(_catalog(plist), encoding="utf-8")
    return omitted


def main() -> int:
    omitted = write()
    strings, plist, _ = build()
    print(f"wrote {len(strings)} strings and {len(plist)} Info.plist strings to {OUT}")
    for key in omitted:
        print(f"TODO(content): {key} (unnamed pair or unwritten in 09 section 7)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
