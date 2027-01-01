"""G1-35: the String Catalogs are copied from docs/09 section 7 by a script, never typed.

This file reads the doc with its own small parser (split on backticks, not the script's regexes) and checks the
committed catalogs and the generated report of omitted strings against it. Rule under test: every string 09 section 7
writes is either in a catalog under a key the doc names, or listed in docs/review-packets/strings-omitted.md with its
doc line and the reason no key could be derived. It also runs the script into a temp dir to prove it is idempotent.
"""

from __future__ import annotations

import json
import re
from pathlib import Path

from build_content import strings_import

REPO = Path(__file__).resolve().parents[3]
DOC = (REPO / "docs" / "09-content-spec.md").read_text(encoding="utf-8")
RES = REPO / "ios" / "Usool" / "Resources"
REPORT = REPO / "docs" / "review-packets" / "strings-omitted.md"
EM_DASH = "—"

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
PLIST_KEYS = {"NSLocationWhenInUseUsageDescription", "NSFaceIDUsageDescription"}
CUTS = (" · (", " · Buttons:", " · row:")
TABLE_KEYS = ("`empty.", "`error.", "`banner.")
NO_STRING = ("n/a", "(prototype)")


def section7() -> dict[str, list[tuple[int, str]]]:
    """Section 7 split by sub-section number; every line with its 1-based line number in the doc."""
    lines = DOC.split("\n")
    start = lines.index("## 7. System copy (finished)")
    end = next(i for i in range(start + 1, len(lines)) if lines[i].startswith("## 8. "))
    out: dict[str, list[tuple[int, str]]] = {}
    current = ""
    for i in range(start, end):
        m = re.match(r"### (7\.\d+) ", lines[i])
        if m:
            current = m.group(1)
        out.setdefault(current, []).append((i + 1, lines[i]))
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


def main_text(value: str) -> str:
    """The value up to a variant ("· (...)", "· Buttons:", "· row:"), without the editorial note."""
    for marker in CUTS:
        if marker in value:
            value = value.split(marker, 1)[0]
    return value.split(" *(Book attribution", 1)[0]


def full_key(num: str, group: str | None, parent: str | None, key: str, nested: bool) -> str | None:
    """The key the doc names, in full, or None when the doc gives no path to it."""
    if group is not None:
        path = group if group.startswith(PREFIX[num] + ".") else f"{PREFIX[num]}.{group}"
        return f"{path}.{key}"
    if not nested:
        return f"{PREFIX[num]}.{key}"
    return f"{PREFIX[num]}.{parent}.{key}" if parent is not None else None


def named_pairs() -> list[tuple[str, int, str | None, str, str]]:
    """(sub-section, doc line, full key or None, bare key, value) for every key the doc writes in a list."""
    found = []
    for num, lines in section7().items():
        if num not in PREFIX:
            continue
        group = parent = None
        for number, line in lines:
            indent = len(line) - len(line.lstrip(" "))
            if not line.lstrip().startswith("- "):
                continue
            if indent == 0:
                group = parent = None
                m = re.search(r"\(`([\w.]+)\.\*`\):$", line)
                if m:
                    group = m.group(1)
                    continue
            pairs = keyed_values(line)
            for key, value in pairs:
                found.append((num, number, full_key(num, group, parent, key, indent > 0), key, value))
            if indent == 0 and pairs:
                parent = pairs[0][0]
    return found


def table_cells() -> list[tuple[int, str, str, str]]:
    """(doc line, key, column, cell) for every written cell of the 7.7 table (cells that say n/a are not strings)."""
    out = []
    for number, line in section7()["7.7"]:
        cells = [c.strip() for c in line.strip().strip("|").split(" | ")]
        if len(cells) == 4 and cells[0].startswith(TABLE_KEYS):
            for name, cell in zip(("title", "body", "action"), cells[1:], strict=True):
                if not cell.startswith(NO_STRING):
                    out.append((number, cells[0].strip("`"), name, cell))
    return out


def expected_catalog() -> tuple[dict[str, str], dict[str, str]]:
    strings: dict[str, str] = {}
    for _num, _, key, _, value in named_pairs():
        if key is None:
            continue
        text = main_text(value)
        if " · " not in text:
            strings[key] = text
    for _, key, name, cell in table_cells():
        if " · " not in cell and not cell.startswith("(use prototype"):
            strings[f"{key}.{name}"] = cell
    plist = {m.group(1): m.group(2) for m in re.finditer(r"^- iOS purpose string \(`(NS\w+)`\): (.+)$", DOC, re.M)}
    return strings, plist


def load(path: Path) -> dict[str, str]:
    data = json.loads(path.read_text(encoding="utf-8"))
    assert data["sourceLanguage"] == "en"
    return {k: v["localizations"]["en"]["stringUnit"]["value"] for k, v in data["strings"].items()}


def test_catalog_matches_spec_section_7() -> None:
    """G1-35: every 09 section 7 key the doc names with one written string is in Localizable.xcstrings, same text."""
    assert load(RES / "Localizable.xcstrings") == expected_catalog()[0]


def test_prayer_descriptions_use_the_key_path_the_doc_writes() -> None:
    """The doc names `today.prayerDesc.*`: the section prefix is not added a second time."""
    catalog = load(RES / "Localizable.xcstrings")
    wanted = {f"today.prayerDesc.{n}" for n in ("fajr", "zuhr", "asr", "asrHanafi", "maghrib", "isha")}
    assert wanted <= set(catalog)
    assert not [k for k in catalog if k.startswith("today.today")]
    assert not [k for k in catalog if re.match(r"(\w+)\.\1\.", k)]


def test_every_key_the_doc_names_is_in_the_catalog_or_the_report() -> None:
    catalog = load(RES / "Localizable.xcstrings")
    report = REPORT.read_text(encoding="utf-8")
    for _, number, key, bare, _ in named_pairs():
        if key is not None and key in catalog:
            continue
        assert f"`{key}`" in report or f"`{bare}`" in report, f"line {number}: {key or bare}"
        assert f"## docs/09 line {number}\n" in report
    for number, key, name, _ in table_cells():
        assert f"{key}.{name}" in catalog or f"`{key}.{name}`" in report, f"line {number}: {key}.{name}"


def segments(num: str, line: str) -> list[str]:
    """The written pieces of one doc line: split on " · ", keys and their notes removed."""
    if num == "7.7":
        cells = [c.strip() for c in line.strip().strip("|").split(" | ")]
        if len(cells) != 4 or not cells[0].startswith(TABLE_KEYS):
            return []
        pieces = [p for cell in cells[1:] if not cell.startswith(NO_STRING) for p in cell.split(" · ")]
        return [p.strip() for p in pieces if p.strip()]
    text = line.strip().removeprefix("- ").split(" *(Book attribution", 1)[0]  # the doc's note to its maintainers
    if re.search(r"\(`[\w.]+\.\*`\):$", text) or text.startswith("iOS purpose string") or not text:
        return []
    text = re.sub(r"(?:`[\w.]+`(?: / )?)+(?: \([^)]*\))?: ", "", text)
    return [p.strip() for p in text.split(" · ") if p.strip()]


def test_every_string_in_section_7_is_in_the_catalog_or_the_report() -> None:
    """Nothing is silently dropped: each written piece of every 7.x line is in a catalog value or in the report."""
    catalog = "\n".join(load(RES / "Localizable.xcstrings").values())
    plist = "\n".join(load(RES / "InfoPlist.xcstrings").values())
    report = REPORT.read_text(encoding="utf-8")
    checked = 0
    for num, lines in section7().items():
        if num in ("", "7.3") or not num:
            continue  # the intro paragraph; 7.3 is tour copy, which lives in the content pack (09 section 7 intro)
        for number, line in lines:
            if line.startswith(("### ", "|---", "| Key |")) or line.strip() in ("", "---"):
                continue
            for piece in segments(num, line):
                checked += 1
                assert piece in catalog or piece in plist or piece in report, f"line {number}: {piece!r}"
    assert checked > 150


def test_the_report_names_the_strings_the_review_found_dropped() -> None:
    report = REPORT.read_text(encoding="utf-8")
    for needle in (
        "Sections and labels",  # every 7.9 label
        "Lock my notes with Touch ID",
        "Lock my notes with your passcode",
        "(if no intention)",
        "row: {name} · {time}",
    ):
        assert needle in report, needle
    # "Reset everything" was dropped until 31 Dec 2026 (G3-18), when it got its own key.
    assert load(RES / "Localizable.xcstrings")["settings.privacy.reset.button"] == "Reset everything"
    for number in (next(n for n, line in section7()["7.9"] if line.startswith("Sections and labels")),):
        assert f"## docs/09 line {number}\n" in report


def test_welcome_school_notes_and_step_buttons_are_in_the_catalog() -> None:
    """H-43 (c), 31 Dec 2026: 09 now names keys for the school notes, chips, start options and step buttons."""
    catalog = load(RES / "Localizable.xcstrings")
    for school in ("unsure", "maliki", "other"):
        assert f"welcome.schoolNote.{school}" in catalog
    for school in ("hanafi", "maliki", "shafii", "hanbali", "unsure"):
        assert f"welcome.school.{school}" in catalog
    for start in ("new", "months", "refresh"):
        assert {f"welcome.startQuestion.{start}.label", f"welcome.startQuestion.{start}.sub"} <= set(catalog)
    assert catalog["welcome.next"] == "Next"
    assert catalog["welcome.back"] == "Back"


def test_today_frame_words_are_in_the_catalog() -> None:
    """H-43 (c), 31 Dec 2026: the greeting, Continue line and dimensions are split into keys at the middle dots."""
    catalog = load(RES / "Localizable.xcstrings")
    assert catalog["today.greeting"] == "Assalamu alaykum"
    assert catalog["today.title"] == "Today"
    assert catalog["today.continue"] == "Continue"
    for dimension in ("islam", "iman", "ihsan"):
        assert {f"today.{dimension}.name", f"today.{dimension}.sub"} <= set(catalog)


def test_report_sheet_has_cancel_and_the_failure_line() -> None:
    """Josh, 31 Dec 2026: the sheet's Cancel button and the line shown when a report could not be sent."""
    catalog = load(RES / "Localizable.xcstrings")
    assert catalog["report.cancel"] == "Cancel"
    assert catalog["report.failed"] == "Couldn't send your report. Check your connection and try again."


def test_checkin_frame_words_are_in_the_catalog() -> None:
    """H-43 (c), 31 Dec 2026: the Quiz frame's words, byte for byte (verdicts keep the frame's curly apostrophes)."""
    catalog = load(RES / "Localizable.xcstrings")
    assert catalog["checkin.correct"] == "That\u2019s right."
    assert catalog["checkin.wrong"] == "Not quite. Here\u2019s why:"
    assert catalog["checkin.counter"] == "{n} / {total}"
    assert catalog["checkin.hint"] == "Choose an answer. There's no penalty for getting it wrong."
    for key in ("close", "done", "nextQuestion", "seeResults", "tryAgain", "lowScore", "next"):
        assert f"checkin.{key}" in catalog


def test_large_steps_words_are_in_the_catalog() -> None:
    """PRD 6.8 and 10 Onboarding §3.1: the bridge and Large steps."""
    catalog = load(RES / "Localizable.xcstrings")
    assert catalog["largeSteps.bridge"].startswith("It's {prayer} time now. Ready to pray it?")
    assert catalog["largeSteps.prayWithGuide"] == "Pray with the guide"
    assert catalog["largeSteps.markPrayed"] == "Mark {prayer} as prayed"
    for key in ("open", "later", "hint", "close"):
        assert f"largeSteps.{key}" in catalog


def test_prayer_tab_words_are_in_the_catalog() -> None:
    """PRD 6.10, frame 07 (prototype/Times.dc.html): the Prayer tab's words, with their times as placeholders."""
    catalog = load(RES / "Localizable.xcstrings")
    assert catalog["prayerTab.title"] == "Prayer"
    assert catalog["prayerTab.window.fajr"] == "From first light on the eastern horizon until sunrise ({sunrise})."
    assert catalog["prayerTab.footnote"].startswith("Times: {method} method. ʿAsr at one shadow-length")
    assert catalog["prayerTab.markLearned"] == "Mark this lesson as learned"
    for prayer in ("fajr", "zuhr", "asr", "maghrib", "isha"):
        assert f"prayerTab.en.{prayer}" in catalog
    for method in ("isna", "karachi", "muslimWorldLeague", "ummAlQura", "egyptian"):
        assert f"prayerTab.method.{method}" in catalog


def test_qiblah_words_are_in_the_catalog() -> None:
    """PRD 6.11, the Qiblah frame (prototype/Qibla.dc.html): the compass screen's words."""
    catalog = load(RES / "Localizable.xcstrings")
    assert catalog["qiblah.heading"] == "Find the qiblah"
    assert catalog["qiblah.status.turnRight"] == "Turn right {degrees}°"
    assert catalog["qiblah.status.facing"] == "You’re facing the qiblah"
    assert catalog["qiblah.locationNotShared"] == "Location wasn’t shared, so the qiblah is worked out from {place}."
    for tip in ("flat", "calibrate", "point", "check", "direction"):
        assert f"qiblah.tips.{tip}" in catalog
    for key in ("back", "kicker", "title", "instruction", "start", "locate", "located", "waiting", "finding"):
        assert f"qiblah.{key}" in catalog


def test_guide_mode_words_are_in_the_catalog() -> None:
    """Josh, 31 Dec 2026: the words of guide mode, a new screen with no frame (PRD 6.7)."""
    catalog = load(RES / "Localizable.xcstrings")
    assert catalog["guide.start"] == "Step through it"
    assert catalog["guide.position"] == "Step {n} of {count}"
    assert catalog["guide.close"] == "Close step by step"
    for key in ("next", "previous", "finish"):
        assert f"guide.{key}" in catalog


def test_report_is_the_scripts_output_and_has_no_em_dash() -> None:
    assert REPORT.read_text(encoding="utf-8") == strings_import.report_text()
    assert EM_DASH not in REPORT.read_text(encoding="utf-8")


def test_infoplist_catalog_has_purpose_strings() -> None:
    plist = expected_catalog()[1]
    assert set(plist) == PLIST_KEYS
    assert load(RES / "InfoPlist.xcstrings") == plist


def test_opening_dedication_is_byte_for_byte() -> None:
    """The Opening dedication is religiously significant: exact UTF-8 bytes from 09 7.1."""
    catalog = load(RES / "Localizable.xcstrings")
    lines = [line for _, line in section7()["7.1"]]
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
    report = tmp_path / "strings-omitted.md"
    strings_import.write(tmp_path, report)
    first = {p.name: p.read_bytes() for p in tmp_path.iterdir()}
    strings_import.write(tmp_path, report)
    second = {p.name: p.read_bytes() for p in tmp_path.iterdir()}
    assert set(first) == {"Localizable.xcstrings", "InfoPlist.xcstrings", "strings-omitted.md"}
    assert first == second
    for name in ("Localizable.xcstrings", "InfoPlist.xcstrings"):
        assert (RES / name).read_bytes() == first[name], f"{name} is stale: run python -m build_content.strings_import"
    assert REPORT.read_bytes() == first["strings-omitted.md"]


def test_zakat_words_are_in_the_catalog() -> None:
    """PRD 6.12, the Zakat frame (prototype/Zakat.dc.html): the calculator's words."""
    catalog = load(RES / "Localizable.xcstrings")
    assert catalog["zakat.calculator.title"] == "Try it with a number"
    assert catalog["zakat.calculator.hint"] == "Cash, bank balances, stocks and funds you held all year ({currency})"
    assert catalog["zakat.result.between"] == "Above silver, below gold"
    assert catalog["zakat.result.belowNote"].startswith("No zakah is owed.")
    for key in ("aboveBoth", "aboveBothNote", "betweenNote", "below"):
        assert f"zakat.result.{key}" in catalog
    assert "zakat.loading" in catalog
    assert "zakat.unavailable" in catalog


def test_schools_compared_words_are_in_the_catalog() -> None:
    """PRD 6.13, frames 13 and 13b (prototype/SchoolsCompare*.dc.html): the filter and the summary line."""
    catalog = load(RES / "Localizable.xcstrings")
    assert catalog["schools.kicker"] == "Reference"
    assert catalog["schools.filter.all"] == "All four"
    assert catalog["schools.summary.all"] == "{count} differences on this page."
    assert catalog["schools.summary.school"] == "Showing the {school} ruling for each of the {count} differences."
    for key in ("back", "filter.label"):
        assert f"schools.{key}" in catalog


def test_words_and_names_words_are_in_the_catalog() -> None:
    """PRD 6.14, frames 09, 09b and 09c (prototype/Words.dc.html, Names.dc.html, NamesMore.dc.html)."""
    catalog = load(RES / "Localizable.xcstrings")
    assert catalog["words.kicker"] == "{count} words from the book, in three sets"
    assert catalog["words.set.islam"] == "Worship"
    assert catalog["words.dimension.ihsan"] == "Ihsan"
    assert catalog["names.back"] == "Back to Words"
    assert catalog["names.stage"] == "Stage {n}"
    assert catalog["names.jumpItem"] == "{number}. {name}"
    assert not catalog["names.intro"].endswith("of 99.")
    for key in ("words.title", "words.intro", "words.namesCaption", "names.source", "names.jump"):
        assert key in catalog


def test_circle_words_are_in_the_catalog() -> None:
    """PRD 6.16, frame 11 (prototype/Circle.dc.html), and the Circle empty states' actions (09 §7.7)."""
    catalog = load(RES / "Localizable.xcstrings")
    assert catalog["circle.title"] == "Your circle"
    assert catalog["circle.back"] == "Back to Today"
    assert catalog["circle.intro"].startswith("Books and apps inform you.")
    assert catalog["circle.mentor.ask"] == "Ask {partner} for a mentor"
    assert catalog["circle.mentor.find"] == "See masjids near you"
    assert catalog["circle.noPartners.friday"] == "Find Friday prayer near me"
    assert catalog["circle.noPartners.tellUs"] == "Tell us about your masjid"


def test_settings_words_are_in_the_catalog() -> None:
    """PRD 6.17 (no frame): the labels of 09 §7.9, one key each, and the method names of PRD §6.17."""
    catalog = load(RES / "Localizable.xcstrings")
    assert catalog["settings.title"] == "Settings"
    assert catalog["settings.section.prayerTimes"] == "Prayer times"
    assert catalog["settings.row.asr"] == "ʿAsr time"
    assert catalog["settings.asr.school"] == "Follows your school"
    assert catalog["settings.method.isna"] == "ISNA"
    assert catalog["settings.row.version"] == "Version {v}"
    assert catalog["settings.privacy.analytics"] == "Share anonymous usage"
    assert catalog["settings.privacy.analyticsNote"].startswith("Helps us see which lessons work.")
    assert catalog["settings.privacy.reset.button"] == "Reset everything"
    assert catalog["settings.privacy.reset.confirm"].endswith("It can't be undone.")
