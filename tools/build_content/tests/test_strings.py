"""G1-35: the String Catalogs are copied from docs/09 section 7 by a script, never typed.

This file reads the doc with its own small parser (split on backticks, not the script's regexes) and diffs the
result against the committed catalogs. It also runs the script into a temp dir to prove it is idempotent.
"""

from __future__ import annotations

import json
import re
from pathlib import Path

from build_content import strings_import

REPO = Path(__file__).resolve().parents[3]
DOC = (REPO / "docs" / "09-content-spec.md").read_text(encoding="utf-8")
RES = REPO / "ios" / "Usool" / "Resources"
EM_DASH = "—"

# Entries the doc names but gives as an unnamed pair ("A · B") or leaves unwritten: left out, reported as TODO(content).
OMITTED = {
    "welcome.startQuestion.new",
    "welcome.startQuestion.months",
    "welcome.startQuestion.refresh",
    "today.continueKicker",
    "today.greeting",
    "today.islam",
    "today.iman",
    "today.ihsan",
    "notifications.prayerBegun.body",
    "settings.privacy.analytics",
    "empty.circleNoPartners.action",
    "empty.mentor.action",
    "empty.noLocation.action",
    "empty.pathDone.body",
}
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
PLIST_KEYS = {"NSLocationWhenInUseUsageDescription", "NSFaceIDUsageDescription"}


def section7() -> dict[str, list[str]]:
    body = DOC.split("\n## 7. System copy (finished)\n", 1)[1].split("\n## 8. ", 1)[0]
    out: dict[str, list[str]] = {}
    current = ""
    for line in body.splitlines():
        m = re.match(r"### (7\.\d+) ", line)
        if m:
            current = m.group(1)
        out.setdefault(current, []).append(line)
    return out


def keyed_values(line: str) -> list[tuple[str, str]]:
    """Every `key`: value pair on a line, using backtick tokens."""
    tokens = line.split("`")
    pairs = []
    for i in range(1, len(tokens) - 1, 2):
        after = tokens[i + 1]
        note = re.match(r" \([^)]*\)", after)
        rest = after[note.end() :] if note else after
        if not rest.startswith(": "):
            continue
        value = rest[2:]
        if value.endswith(" · "):
            value = value[:-3]
        pairs.append((tokens[i], value))
    return pairs


def cut(value: str) -> str:
    for marker in (" · (", " · Buttons:", " · row:"):
        if marker in value:
            value = value.split(marker, 1)[0]
    # editorial note for the maintainers, not copy
    return value.split(" *(Book attribution", 1)[0]


def parse_doc() -> tuple[dict[str, str], dict[str, str]]:
    strings: dict[str, str] = {}
    plist: dict[str, str] = {}
    secs = section7()
    for num, lines in secs.items():
        group = None
        for line in lines:
            indent = len(line) - len(line.lstrip(" "))
            if indent == 0:
                group = None
            m = re.search(r"\(`([\w.]+)\.\*`\):$", line)
            if m and indent == 0:
                group = m.group(1)
                continue
            if num in PREFIX and line.lstrip().startswith("- "):
                if indent and group is None:
                    continue
                for key, value in keyed_values(line):
                    full = f"{PREFIX[num]}.{group + '.' if group else ''}{key}"
                    strings[full] = cut(value)
    for m in re.finditer(r"^- iOS purpose string \(`(NS\w+)`\): (.+)$", DOC, re.M):
        plist[m.group(1)] = m.group(2)
    intro = re.search(r"^- Intro \(verbatim\): (.+)$", DOC, re.M)
    assert intro
    strings["circle.intro"] = intro.group(1)
    for line in secs["7.7"]:
        cells = [c.strip() for c in line.strip().strip("|").split(" | ")]
        if len(cells) == 4 and cells[0].startswith(("`empty.", "`error.", "`banner.")):
            key = cells[0].strip("`")
            for name, cell in zip(("title", "body", "action"), cells[1:], strict=True):
                if cell.startswith(("n/a", "(prototype)", "(use prototype")):
                    continue
                strings[f"{key}.{name}"] = cell
    return strings, plist


def load(path: Path) -> dict[str, str]:
    data = json.loads(path.read_text(encoding="utf-8"))
    assert data["sourceLanguage"] == "en"
    return {k: v["localizations"]["en"]["stringUnit"]["value"] for k, v in data["strings"].items()}


def test_catalog_matches_spec_section_7() -> None:
    """G1-35: every 09 section 7 key is in Localizable.xcstrings with identical text."""
    expected = {k: v for k, v in parse_doc()[0].items() if " · " not in v}
    actual = load(RES / "Localizable.xcstrings")
    assert actual == expected
    assert len(actual) == 95


def test_omitted_keys_are_exactly_the_documented_todo_list() -> None:
    parsed = parse_doc()[0]
    unnamed = {k for k, v in parsed.items() if " · " in v}
    assert unnamed <= OMITTED
    assert set(strings_import.build()[2]) == OMITTED
    assert not (set(load(RES / "Localizable.xcstrings")) & OMITTED)


def test_infoplist_catalog_has_purpose_strings() -> None:
    plist = parse_doc()[1]
    assert set(plist) == PLIST_KEYS
    assert load(RES / "InfoPlist.xcstrings") == plist


def test_opening_dedication_is_byte_for_byte() -> None:
    """The Opening dedication is religiously significant: exact UTF-8 bytes from 09 7.1."""
    catalog = load(RES / "Localizable.xcstrings")
    lines = section7()["7.1"]
    for key in ("bismillah", "dedication", "sadaqahJariyah", "begin", "firstTime"):
        prefix = f"- `{key}`: "
        want = next(ln for ln in lines if ln.startswith(prefix)).removeprefix(prefix)
        assert catalog[f"opening.{key}"].encode("utf-8") == want.encode("utf-8")
    raw = (RES / "Localizable.xcstrings").read_bytes()
    dedication = next(ln for ln in lines if ln.startswith("- `dedication`: ")).removeprefix("- `dedication`: ")
    assert dedication.encode("utf-8") in raw


def test_no_em_dashes() -> None:
    for name in ("Localizable.xcstrings", "InfoPlist.xcstrings"):
        assert EM_DASH not in (RES / name).read_text(encoding="utf-8")


def test_script_is_idempotent_and_committed_catalogs_are_current(tmp_path: Path) -> None:
    strings_import.write(tmp_path)
    first = {p.name: p.read_bytes() for p in tmp_path.glob("*.xcstrings")}
    strings_import.write(tmp_path)
    second = {p.name: p.read_bytes() for p in tmp_path.glob("*.xcstrings")}
    assert set(first) == {"Localizable.xcstrings", "InfoPlist.xcstrings"}
    assert first == second
    for name, data in first.items():
        assert (RES / name).read_bytes() == data, f"{name} is stale: run python -m build_content.strings_import"
