# /// script
# dependencies = ["pyyaml>=6,<7"]
# ///
"""Writes Previews/PathSettingsG2PreviewSamples.swift: the approved text the Path, school filter and Settings
components show in previews, the catalog page and the tests.

Nothing here is typed by hand. Every string is copied from its source:
  - stage names, "about" texts and lesson titles: content/stages.yaml and content/lessons/*.md front matter, whole
    entries by position (stage 1 and stage 3, their first lessons);
  - Settings labels and footers: docs/09 section 7.9 and ios/Usool/Resources/Localizable.xcstrings;
  - school names and the Essential tag: the UsoolUI String Catalog (the app catalog has no standalone school names);
  - the school filter's first chip and group label: prototype/SchoolsCompare.dc.html, read from the file ("frame text,
    no key").
Copy that no catalog or document holds is written as an obviously synthetic placeholder and marked
"placeholder, no key" in the generated file; it is never invented wording.

A test (PathSettingsSamplesTests) compares the committed file with the sources. A second run changes nothing.

    uv run --script ios/Packages/UsoolUI/Scripts/generate_path_settings_preview_samples.py          # rewrite
    uv run --script ios/Packages/UsoolUI/Scripts/generate_path_settings_preview_samples.py --check  # exit 1 if stale
    uv run --script ios/Packages/UsoolUI/Scripts/generate_path_settings_preview_samples.py --table  # source table
"""
import json
import re
import sys
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parents[4]
APP_CATALOG = ROOT / "ios/Usool/Resources/Localizable.xcstrings"
UI_CATALOG = ROOT / "ios/Packages/UsoolUI/Sources/UsoolUI/Resources/Localizable.xcstrings"
DOC_09 = ROOT / "docs/09-content-spec.md"
FRAME = ROOT / "prototype/SchoolsCompare.dc.html"
STAGES = ROOT / "content/stages.yaml"
LESSONS = ROOT / "content/lessons"
OUTPUT = ROOT / "ios/Packages/UsoolUI/Sources/UsoolUI/Previews/PathSettingsG2PreviewSamples.swift"

SAMPLE_STAGES = ("1", "3")
SAMPLE_LESSON_COUNT = 4
PLACEHOLDER = "placeholder, no key"
FRAME_TEXT = "frame text, no key"

# (swift name, value, source) rows, in file order, for the report table.
table: list[tuple[str, str, str]] = []


def swift(text: str) -> str:
    return json.dumps(text, ensure_ascii=False)


def english(strings: dict, key: str) -> str:
    return strings[key]["localizations"]["en"]["stringUnit"]["value"]


def frame_filter_text() -> tuple[str, str]:
    """The school filter's own words in the prototype frame: the first chip and the group's aria-label."""
    text = FRAME.read_text(encoding="utf-8")
    chip = re.search(r"const labels = \[\['all', '([^']+)'\]", text)
    group = re.search(r'role="group" aria-label="([^"]+)"', text)
    if not chip or not group:
        sys.exit(f"{FRAME.name} no longer holds the school filter's chip labels or group label")
    return chip.group(1), group.group(1)


def lesson(lesson_id: str) -> dict:
    text = (LESSONS / f"{lesson_id}.md").read_text(encoding="utf-8")
    match = re.match(r"---\n(.*?)\n---\n", text, re.S)
    if not match:
        sys.exit(f"{lesson_id}.md has no front matter")
    return yaml.safe_load(match.group(1))


def render_stage(stage: dict) -> str:
    ids = [str(i) for i in stage["lessonIds"]]
    rows = []
    for lesson_id in ids[:SAMPLE_LESSON_COUNT]:
        front = lesson(lesson_id)
        rows.append(
            f"            PathSampleLesson(id: {swift(lesson_id)}, title: {swift(front['title'])}, "
            f"isEssential: {'true' if front['essential'] else 'false'}),"
        )
        table.append((f"stage {stage['num']} lesson {lesson_id} title", front["title"], f"content/lessons/{lesson_id}.md title"))
    table.append((f"stage {stage['num']} dimLabel", stage["dimLabel"], f"content/stages.yaml stage {stage['num']} dimLabel"))
    table.append((f"stage {stage['num']} title", stage["title"], f"content/stages.yaml stage {stage['num']} title"))
    table.append((f"stage {stage['num']} about", stage["about"], f"content/stages.yaml stage {stage['num']} about"))
    body = "\n".join(rows)
    return f"""    static let stage{stage['num']} = PathSampleStage(
        number: {stage['num']}, dimensionLabel: {swift(stage['dimLabel'])}, title: {swift(stage['title'])},
        about: {swift(stage['about'])}, lessonCount: {len(ids)},
        lessons: [
{body}
        ]
    )"""


def sections_line() -> str:
    for line in DOC_09.read_text(encoding="utf-8").splitlines():
        if line.startswith("Sections and labels:"):
            return line
    sys.exit("docs/09 section 7.9 has no 'Sections and labels:' line")


def parse_sections(line: str) -> dict[str, list[str]]:
    found = re.findall(r"\*\*([^*]+)\*\* \(([^)]*)\)", line)
    return {name: items.split(" · ") for name, items in found}


def analytics_footer() -> tuple[str, str]:
    for line in DOC_09.read_text(encoding="utf-8").splitlines():
        match = re.match(r"- `privacy\.analytics`: (.+?) · (.+)$", line)
        if match:
            return match.group(1), match.group(2)
    sys.exit("docs/09 section 7.9 has no privacy.analytics line")


def render() -> str:
    app = json.loads(APP_CATALOG.read_text(encoding="utf-8"))["strings"]
    ui = json.loads(UI_CATALOG.read_text(encoding="utf-8"))["strings"]
    doc = parse_sections(sections_line())
    stages = {str(s["id"]): s for s in yaml.safe_load(STAGES.read_text(encoding="utf-8"))["stages"]}

    # Settings, docs/09 section 7.9.
    prayer, learning, zakah = doc["Prayer times"], doc["Learning"], doc["Zakah"]
    privacy, about = doc["Privacy"], doc["About"]
    asr = next(item for item in prayer if item.startswith("ʿAsr time: "))
    asr_label, asr_options = asr.split(": ", 1)
    asr_value = asr_options.split(" / ")[0]
    version = next(item for item in about if item.startswith("Version "))
    analytics_title, analytics_help = analytics_footer()
    face_label = english(app, "permissions.faceID.settingLabel")
    face_footer = english(app, "permissions.faceID.settingFooter")
    for expected, where in (
        (analytics_title, privacy), (face_label, privacy), ("Export my data", privacy), ("Reset progress", privacy),
        ("School of law", learning), ("Show Arabic", learning), ("Replay the tour", learning),
    ):
        if expected not in where:
            sys.exit(f"docs/09 section 7.9 no longer lists {expected!r}")
    ui_ess = english(ui, "Essential")
    frame_all, frame_group = frame_filter_text()
    schools = {name: english(ui, name) for name in ("Hanafi", "Maliki", "Shafiʿi", "Hanbali")}

    every = [lesson(p.stem) | {"_id": p.stem} for p in sorted(LESSONS.glob("*.md"))]
    # Every title with the most characters (Unicode scalars). A tie is resolved by rendered width, which needs the
    # app's font: `PathSample.longestLessonTitle` (Previews/PathSampleWidth.swift) picks the widest of these.
    most = max(len(f["title"]) for f in every)
    candidates = [f for f in every if len(f["title"]) == most]

    def place(f: dict) -> str:
        """The candidate with its own stage's number, its 1-based position there and that stage's lesson count."""
        for number, stage in stages.items():
            ids = [str(i) for i in stage["lessonIds"]]
            if f["_id"] in ids:
                return (
                    f"PathSampleTitle(title: {swift(f['title'])}, stageNumber: {number}, "
                    f"position: {ids.index(f['_id']) + 1}, stageLessonCount: {len(ids)})"
                )
        sys.exit(f"lesson {f['_id']} is in no stage of content/stages.yaml")

    longest_word = max(
        (word for p in LESSONS.glob("*.md") for word in lesson(p.stem)["title"].split()), key=len
    )
    table.extend(
        [
            *(
                (
                    "longest lesson title candidate", f["title"],
                    f"content/lessons/{f['_id']}.md title (most characters; ties go to rendered width)",
                )
                for f in candidates
            ),
            ("lesson count", str(sum(len(st["lessonIds"]) for st in stages.values())), "content/stages.yaml lessonIds"),
            ("stage count", str(len(stages)), "content/stages.yaml stages"),
            ("longest lesson word", longest_word, "longest word in any content/lessons/*.md title"),
            ("essentialLabel", ui_ess, "UsoolUI catalog key `Essential`"),
            ("schools.hanafi", schools["Hanafi"], "UsoolUI catalog key `Hanafi`"),
            ("schools.maliki", schools["Maliki"], "UsoolUI catalog key `Maliki`"),
            ("schools.shafii", schools["Shafiʿi"], "UsoolUI catalog key `Shafiʿi`"),
            ("schools.hanbali", schools["Hanbali"], "UsoolUI catalog key `Hanbali`"),
            ("schools.all", frame_all, f"{FRAME_TEXT}: prototype/SchoolsCompare.dc.html first chip"),
            ("schools.groupLabel", frame_group, f"{FRAME_TEXT}: prototype/SchoolsCompare.dc.html group aria-label"),
            ("settings sections", " | ".join(doc), "docs/09 7.9 'Sections and labels'"),
            ("settings asrTime", asr_label, "docs/09 7.9"),
            ("settings asrTimeValue", asr_value, "docs/09 7.9 (first option)"),
            ("settings schoolOfLawValue", schools["Maliki"], "UsoolUI catalog key `Maliki`"),
            ("settings shareUsage footer", analytics_help, "docs/09 7.9 `privacy.analytics`"),
            ("settings lockNotes", face_label, "app catalog `permissions.faceID.settingLabel`"),
            ("settings lockNotes footer", face_footer, "app catalog `permissions.faceID.settingFooter`"),
            ("settings versionTitle", version.replace(" {v}", ""), "docs/09 7.9 'Version {v}'"),
            ("settings versionValue", "0.0.0", PLACEHOLDER),
        ]
    )
    stage_code = "\n\n".join(render_stage(stages[number]) for number in SAMPLE_STAGES)
    return f"""// Generated by Scripts/generate_path_settings_preview_samples.py from content/stages.yaml, content/lessons/*.md,
// docs/09-content-spec.md section 7.9, ios/Usool/Resources/Localizable.xcstrings and the UsoolUI String Catalog.
// Do not edit by hand. Strings marked "{PLACEHOLDER}" have no approved key anywhere; they are synthetic stand-ins.
// Strings marked "{FRAME_TEXT}" are the prototype frame's own words, copied byte for byte from the frame.
#if DEBUG
import Foundation

/// One lesson as the content pack gives it: front matter `title` and `essential`, in stage order.
struct PathSampleLesson {{
    let id: String
    let title: String
    let isEssential: Bool
}}

/// A lesson title with its own stage's number, its place in that stage (from 1) and that stage's lesson count, so a
/// sample never pairs a title with another stage's position.
struct PathSampleTitle {{
    let title: String
    let stageNumber: Int
    let position: Int
    let stageLessonCount: Int
}}

/// One stage as `content/stages.yaml` gives it, with its first lessons. `lessonCount` is the whole stage.
struct PathSampleStage {{
    let number: Int
    let dimensionLabel: String
    let title: String
    let about: String
    let lessonCount: Int
    let lessons: [PathSampleLesson]
}}

enum PathSample {{
{stage_code}

    /// UsoolUI catalog key `Essential`.
    static let essentialLabel = {swift(ui_ess)}
    /// Every lesson title with the most characters (Unicode scalars) in content/lessons/*.md, in file order. More than
    /// one is a tie; `longestLessonTitle` (PathSampleWidth.swift) resolves it by rendered width.
    static let longestLessonTitleCandidates: [PathSampleTitle] = [
        {(","+chr(10)+"        ").join(place(f) for f in candidates)},
    ]
    /// How many stages and lessons the content pack holds (content/stages.yaml).
    static let stageCount = {len(stages)}
    static let lessonCount = {sum(len(st["lessonIds"]) for st in stages.values())}
    /// The longest single word in any lesson title.
    static let longestLessonWord = {swift(longest_word)}
}}

enum SchoolFilterSample {{
    /// UsoolUI catalog keys `Hanafi`, `Maliki`, `Shafiʿi`, `Hanbali` (the ʿ is the catalog's own character).
    static let hanafi = {swift(schools['Hanafi'])}
    static let maliki = {swift(schools['Maliki'])}
    static let shafii = {swift(schools['Shafiʿi'])}
    static let hanbali = {swift(schools['Hanbali'])}
    /// {FRAME_TEXT}: the first chip in prototype/SchoolsCompare.dc.html.
    static let all = {swift(frame_all)}
    /// {FRAME_TEXT}: the group's aria-label in prototype/SchoolsCompare.dc.html.
    static let groupLabel = {swift(frame_group)}
}}

enum SettingsSample {{
    // docs/09 section 7.9, "Sections and labels".
    static let sectionPrayerTimes = {swift('Prayer times')}
    static let sectionLearning = {swift('Learning')}
    static let sectionZakah = {swift('Zakah')}
    static let sectionPrivacy = {swift('Privacy')}
    static let sectionAbout = {swift('About')}
    static let asrTime = {swift(asr_label)}
    static let asrTimeValue = {swift(asr_value)}
    static let schoolOfLaw = {swift('School of law')}
    /// UsoolUI catalog key `Maliki`.
    static let schoolOfLawValue = {swift(schools['Maliki'])}
    static let showArabic = {swift('Show Arabic')}
    static let replayTour = {swift('Replay the tour')}
    static let shareUsage = {swift(analytics_title)}
    /// docs/09 section 7.9, `privacy.analytics` (the text after the label).
    static let shareUsageFooter = {swift(analytics_help)}
    /// App catalog `permissions.faceID.settingLabel` and `permissions.faceID.settingFooter`.
    static let lockNotes = {swift(face_label)}
    static let lockNotesFooter = {swift(face_footer)}
    static let exportData = {swift('Export my data')}
    static let resetProgress = {swift('Reset progress')}
    static let whyUsool = {swift(next(i for i in about if i.startswith('Why Usool')))}
    static let shareUsool = {swift(next(i for i in about if i.startswith('Share Usool')))}
    static let versionTitle = {swift(version.replace(' {v}', ''))}
    /// {PLACEHOLDER}: the real value is the app's version, supplied at run time.
    static let versionValue = "0.0.0"
}}
#endif
"""


def main() -> None:
    rendered = render()
    if "--table" in sys.argv:
        print("| Sample | Value | Source |\n|---|---|---|")
        for name, value, source in table:
            print(f"| {name} | {value} | {source} |")
        return
    if "--check" in sys.argv:
        current = OUTPUT.read_text(encoding="utf-8") if OUTPUT.exists() else ""
        if current != rendered:
            sys.exit(f"{OUTPUT} is out of date; run this script without --check")
        return
    OUTPUT.write_text(rendered, encoding="utf-8")


if __name__ == "__main__":
    main()
