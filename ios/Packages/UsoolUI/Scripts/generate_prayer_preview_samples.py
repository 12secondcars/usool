# /// script
# requires-python = ">=3.11"
# dependencies = ["pyyaml>=6.0,<7"]
# ///
"""Writes Sources/UsoolUI/Previews/PrayerG2PreviewSamples.swift and PrayerG2PreviewTimesSamples.swift.

Run with the tools project's locked dependencies (PyYAML is among them), from the repository root:

    cd tools && uv run python ../ios/Packages/UsoolUI/Scripts/generate_prayer_preview_samples.py

A second run changes nothing. (`uv run --script` also works; it resolves PyYAML from the header above.)

Reads, and only reads, these sources (no text in the output is typed by hand):
  content/fixtures/toronto-2026-11-29.yaml   prayer names, Arabic, times, units, aloud, windows, Hanafi time
  ios/Usool/Resources/Localizable.xcstrings  today.markedA11y, today.unmarkedA11y, today.notStartedToast,
                                             today.prayerDesc.asr, today.prayerDesc.asrHanafi,
                                             empty.noLocation.title, empty.noLocation.body
  docs/09-content-spec.md  section 7.7       empty.noLocation actions ("Use my location", "Choose a city")

The second file holds the Prayer tab's fasting card and avoid-times samples. Neither has an approved key in the app
catalog or docs/09 section 7 (checked: no `today.*`, `prayer.*` or `fasting.*` key carries them), so they are the
prototype's frame text as extracted into the fixture (`prayerTimes.frameText`, `prayerTimes.avoid`). They are for
previews, the catalog and tests only. The script checks the numbers agree (suhur ends at Fajr, iftar at Maghrib, the
length is their difference), which is a check on the fixture, not a computation the component does.

The script fails if a placeholder is left unfilled or if a generated string disagrees with the fixture's own text
(the prototype's Today description). Running it twice gives the same file.
"""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parents[4]
FIXTURE = ROOT / "content/fixtures/toronto-2026-11-29.yaml"
CATALOG = ROOT / "ios/Usool/Resources/Localizable.xcstrings"
SPEC = ROOT / "docs/09-content-spec.md"
OUT = ROOT / "ios/Packages/UsoolUI/Sources/UsoolUI/Previews/PrayerG2PreviewSamples.swift"
OUT_TIMES = ROOT / "ios/Packages/UsoolUI/Sources/UsoolUI/Previews/PrayerG2PreviewTimesSamples.swift"

TIME = r"\d{1,2}:\d{2} [AP]M"


def catalog_value(strings: dict, key: str) -> str:
    return strings[key]["localizations"]["en"]["stringUnit"]["value"]


def fill(template: str, **values: str) -> str:
    text = template
    for name, value in values.items():
        text = text.replace("{" + name + "}", value)
    left = re.findall(r"\{[A-Za-z]+\}", text)
    if left:
        sys.exit(f"unfilled placeholders {left} in {template!r}")
    return text


def swift(text: str) -> str:
    return '"' + text.replace("\\", "\\\\").replace('"', '\\"') + '"'


def literal(item: object) -> str:
    if isinstance(item, bool):
        return "true" if item else "false"
    if isinstance(item, str):
        return swift(item)
    return str(item)


def swift_list(items: list, one_per_line: bool = False) -> str:
    rendered = [literal(i) for i in items]
    if one_per_line:
        return "[\n" + "".join(f"        {r},\n" for r in rendered) + "    ]"
    return "[" + ", ".join(rendered) + "]"


def short(time: str) -> str:
    return re.sub(r" [AP]M$", "", time)


def hanafi_time_from(fixture: dict) -> str:
    """The Hanafi time, from the fixture's own text; it must agree everywhere the fixture states it."""
    window = fixture["prayerTimes"]["prayers"][2]["window"]
    today_line = next(t for t in fixture["today"]["frameText"] if "twice its length for Hanafis" in t)
    found = {re.search(r"twice the length: (" + TIME + ")", window).group(1)}
    found.add(re.search(r"Hanafis: (" + TIME + ")", today_line).group(1))
    for text in fixture["prayerTimes"]["frameText"]:
        match = re.search(r"Hanafi ʿAsr (" + TIME + ")", text)
        if match:
            found.add(match.group(1))
    if len(found) != 1:
        sys.exit(f"the fixture names more than one Hanafi time: {found}")
    return found.pop()


def minutes(time: str) -> int:
    match = re.fullmatch(r"(\d{1,2}):(\d{2}) ([AP])M", time)
    if not match:
        sys.exit(f"not a time: {time!r}")
    return (int(match.group(1)) % 12 + (12 if match.group(3) == "P" else 0)) * 60 + int(match.group(2))


def times_file(fixture: dict) -> str:
    """The fasting card and avoid-times samples, read from the fixture's frame text and `avoid` list."""
    frame = fixture["prayerTimes"]["frameText"]
    start = frame.index("If fasting today")
    title, suhur_label, suhur, iftar_label, iftar, length_label, length, note = frame[start : start + 8]
    prayers = fixture["prayerTimes"]["prayers"]
    if suhur != prayers[0]["time"] or iftar != prayers[3]["time"]:
        sys.exit("the fasting card's suhur and iftar are not Fajr and Maghrib in the fixture (docs/09 section 8)")
    spent = minutes(iftar) - minutes(suhur)
    if length != f"{spent // 60}h {spent % 60}m":
        sys.exit(f"the fixture's length {length!r} is not iftar minus suhur")
    avoid_at = frame.index("Times to avoid voluntary prayer")
    avoid_title = frame[avoid_at]
    avoid = fixture["prayerTimes"]["avoid"]
    if frame[avoid_at + 1 : avoid_at + 1 + 2 * len(avoid)] != [x for a in avoid for x in (a["label"], a["span"])]:
        sys.exit("prayerTimes.avoid does not match the frame text that follows the avoid-times title")
    return f"""#if DEBUG
// GENERATED by ios/Packages/UsoolUI/Scripts/generate_prayer_preview_samples.py. Do not edit; run the script.
// Source: content/fixtures/toronto-2026-11-29.yaml (`prayerTimes.frameText`, `prayerTimes.avoid`), a test fixture.
// FRAME TEXT, NO KEY: none of these strings has an approved key in the app catalog or docs/09 section 7. They are the
// prototype's words, for previews, the catalog and tests only; the components take every word as an input.
/// Fasting card and avoid-times samples for previews, the catalog and snapshot tests.
extension PreviewSamples {{
    /// fixture `prayerTimes.frameText`, the fasting card's kicker
    static let fastingTitle = {swift(title)}
    static let fastingSuhurLabel = {swift(suhur_label)}
    /// the fixture's Fajr time
    static let fastingSuhur = {swift(suhur)}
    static let fastingIftarLabel = {swift(iftar_label)}
    /// the fixture's Maghrib time
    static let fastingIftar = {swift(iftar)}
    static let fastingLengthLabel = {swift(length_label)}
    /// fixture text; the script checked it is iftar minus suhur
    static let fastingLength = {swift(length)}
    static let fastingNote = {swift(note)}
    static let avoidTitle = {swift(avoid_title)}
    /// fixture `prayerTimes.avoid[].label`
    static let avoidLabels = {swift_list([a["label"] for a in avoid])}
    /// fixture `prayerTimes.avoid[].span`
    static let avoidSpans = {swift_list([a["span"] for a in avoid])}
    // PLACEHOLDER, NO KEY: what VoiceOver says for a time, a length and a span is the caller's, and its wording is
    // still to be approved. The visible string stands in; this is not invented wording.
    static let fastingSuhurSpoken = fastingSuhur
    static let fastingIftarSpoken = fastingIftar
    static let fastingLengthSpoken = fastingLength
    static let avoidSpokenSpans = avoidSpans
}}
#endif
"""


def main() -> None:
    fixture = yaml.safe_load(FIXTURE.read_text(encoding="utf-8"))
    strings = json.loads(CATALOG.read_text(encoding="utf-8"))["strings"]
    prayers = fixture["prayerTimes"]["prayers"]

    names = [p["name"] for p in prayers]
    times = [p["time"] for p in prayers]
    if names != fixture["today"]["names"]:
        sys.exit("today.names and prayerTimes names differ")
    short_times = [short(t) for t in times]
    if short_times != fixture["today"]["times"]:
        sys.exit("today.times is not prayerTimes time without AM/PM")

    hanafi_time = hanafi_time_from(fixture)
    today_line = next(t for t in fixture["today"]["frameText"] if "twice its length for Hanafis" in t)
    desc_standard = fill(catalog_value(strings, "today.prayerDesc.asr"), hanafiAsr=hanafi_time)
    if desc_standard != today_line:
        sys.exit("today.prayerDesc.asr filled does not equal the fixture's Today description")
    desc_hanafi = fill(catalog_value(strings, "today.prayerDesc.asrHanafi"), standardAsr=times[2])

    marked = catalog_value(strings, "today.markedA11y")
    unmarked = catalog_value(strings, "today.unmarkedA11y")
    not_started = catalog_value(strings, "today.notStartedToast")

    def spoken(template: str, name: str, time: str) -> str:
        return fill(template, prayer=name, time=time)

    row = next(r for r in SPEC.read_text(encoding="utf-8").splitlines() if r.startswith("| `empty.noLocation`"))
    cells = [c.strip() for c in row.strip("|").split("|")]
    title, body, actions = cells[1], cells[2], cells[3].split(" · ")
    if title != catalog_value(strings, "empty.noLocation.title"):
        sys.exit("docs/09 7.7 and the app catalog disagree on empty.noLocation.title")
    if body != catalog_value(strings, "empty.noLocation.body"):
        sys.exit("docs/09 7.7 and the app catalog disagree on empty.noLocation.body")

    done = swift_list([spoken(marked, n, t) for n, t in zip(names, times, strict=True)], True)
    todo = swift_list([spoken(unmarked, n, t) for n, t in zip(names, times, strict=True)], True)
    not_yet = swift_list([spoken(not_started, n, t) for n, t in zip(names, times, strict=True)], True)

    text = f"""#if DEBUG
// GENERATED by ios/Packages/UsoolUI/Scripts/generate_prayer_preview_samples.py. Do not edit; run the script.
// Sources: content/fixtures/toronto-2026-11-29.yaml (a test fixture), ios/Usool/Resources/Localizable.xcstrings
// (today.markedA11y, today.unmarkedA11y, today.notStartedToast, today.prayerDesc.asr, today.prayerDesc.asrHanafi,
// empty.noLocation.title and .body) and docs/09-content-spec.md section 7.7 (empty.noLocation actions).
/// Prayer-card samples for previews, the catalog and snapshot tests.
extension PreviewSamples {{
    /// fixture `today.names`
    static let prayerNames = {swift_list(names)}
    /// fixture `today.times`
    static let prayerShortTimes = {swift_list(short_times)}
    /// fixture `prayerTimes.prayers[].ar`
    static let prayerArabic = {swift_list([p["ar"] for p in prayers])}
    /// fixture `prayerTimes.prayers[].en`
    static let prayerEnglish = {swift_list([p["en"] for p in prayers])}
    /// fixture `prayerTimes.prayers[].time`
    static let prayerTimes = {swift_list(times)}
    /// fixture `prayerTimes.prayers[].units`
    static let prayerUnits = {swift_list([p["units"] for p in prayers])}
    /// fixture `prayerTimes.prayers[].aloud` (true: the first two units are aloud; false: all silent)
    static let prayerAloud = {swift_list([p["aloud"] for p in prayers])}
    /// fixture `prayerTimes.prayers[].window`
    static let prayerWindows = {swift_list([p["window"] for p in prayers], one_per_line=True)}
    /// app catalog `today.prayerDesc.asr` with `{{hanafiAsr}}` from the fixture; equals fixture `today.frameText`
    static let nextPrayerDescription = {swift(desc_standard)}
    /// app catalog `today.prayerDesc.asrHanafi` with `{{standardAsr}}` from fixture `prayerTimes.prayers[2].time`
    static let nextPrayerDescriptionHanafi = {swift(desc_hanafi)}
    /// the Hanafi ʿAsr time the fixture states (`prayerTimes.prayers[2].window`, `today.frameText`)
    static let hanafiAsrTime = {swift(hanafi_time)}
    /// the same without AM or PM, as the tick shows it
    static let hanafiAsrShortTime = {swift(short(hanafi_time))}
    /// app catalog `today.markedA11y`, one per prayer
    static let prayerSpokenDone = {done}
    /// app catalog `today.unmarkedA11y`, one per prayer
    static let prayerSpokenTodo = {todo}
    /// app catalog `today.notStartedToast`, one per prayer
    static let prayerSpokenNotStarted = {not_yet}
    /// The three sentences for ʿAsr at the Hanafi time.
    static let hanafiAsrSpokenDone = {swift(spoken(marked, names[2], hanafi_time))}
    static let hanafiAsrSpokenTodo = {swift(spoken(unmarked, names[2], hanafi_time))}
    static let hanafiAsrSpokenNotStarted = {swift(spoken(not_started, names[2], hanafi_time))}
    /// docs/09 section 7.7 `empty.noLocation` (title and body also in the app catalog)
    static let noLocationTitle = {swift(title)}
    static let noLocationBody = {swift(body)}
    static let noLocationUseLocation = {swift(actions[0])}
    static let noLocationChooseCity = {swift(actions[1])}
}}
#endif
"""
    OUT.write_text(text, encoding="utf-8")
    OUT_TIMES.write_text(times_file(fixture), encoding="utf-8")


if __name__ == "__main__":
    main()
