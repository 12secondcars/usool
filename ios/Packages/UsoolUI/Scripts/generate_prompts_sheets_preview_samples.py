#!/usr/bin/env python3
"""Writes Sources/UsoolUI/Previews/PromptsSheetsG2PreviewSamples.swift.

The approved copy for the prompts and sheets (G2-18, G2-20: Toast, ConfirmSheet, PermissionPrompt, ReportIssueSheet,
PlacePicker) is copied here, byte for byte, from
- ios/Usool/Resources/Localizable.xcstrings (the app catalog; the key is named in the generated comment), and
- docs/09-content-spec.md sections 7.4 and 7.9 for the few strings that have no catalog key yet (the Undo and
  Reset-everything / Cancel button words), and docs/04 section 6.3 for the one example prayer and time.
Nothing is typed by hand. Where a string must be cut out of an approved one (the title of the reset question, the
message of the undo line), the cut is made here, at a sentence or markup boundary, and named in the comment.
Run:  python3 ios/Packages/UsoolUI/Scripts/generate_prompts_sheets_preview_samples.py
"""
import json
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parents[4]
CATALOG = ROOT / "ios/Usool/Resources/Localizable.xcstrings"
SPEC = ROOT / "docs/09-content-spec.md"
PRD = ROOT / "docs/04-product-requirements-doc.md"
OUT = ROOT / "ios/Packages/UsoolUI/Sources/UsoolUI/Previews/PromptsSheetsG2PreviewSamples.swift"

# (Swift name, app catalog key)
CATALOG_SAMPLES = [
    ("permissionsLocationTitle", "permissions.location.title"),
    ("permissionsLocationBody", "permissions.location.body"),
    ("permissionsLocationAllow", "permissions.location.allow"),
    ("permissionsLocationCity", "permissions.location.city"),
    ("permissionsNotificationsTitle", "permissions.notifications.title"),
    ("permissionsNotificationsBody", "permissions.notifications.body"),
    ("permissionsNotificationsAllow", "permissions.notifications.allow"),
    ("permissionsNotificationsLater", "permissions.notifications.later"),
    ("reportTitle", "report.title"),
    ("reportBody", "report.body"),
    ("reportPlaceholder", "report.placeholder"),
    ("reportPrivacy", "report.privacy"),
    ("reportSend", "report.send"),
    ("reportSent", "report.sent"),
    # Stand-ins for the PlacePicker field label and retry word. Neither is written for a city search (open question):
    # "Choose a city" is the closest label, and "Try again" is a generic retry. The no-results and error lines have no
    # approved wording at all, so they are plainly synthetic (below).
    ("placeFieldLabel", "empty.circleNoLocation.action"),
    ("placeRetry", "error.timesFailed.action"),
]


def swift_string(value: str) -> str:
    return '"' + value.replace("\\", "\\\\").replace('"', '\\"') + '"'


def catalog_value(strings: dict, key: str) -> str:
    return strings[key]["localizations"]["en"]["stringUnit"]["value"]


def example_prayer_and_time() -> tuple[str, str]:
    """PRD 6.3: 'future ones show a toast "ʿIshaʾ starts at 6:08 PM"'."""
    match = re.search(r'toast "([^"]+?) starts at ([^"]+?)"', PRD.read_text(encoding="utf-8"))
    if not match:
        raise SystemExit("the example toast was not found in docs/04 section 6.3")
    return match.group(1), match.group(2)


def reset_buttons() -> tuple[str, str]:
    """09 7.9: 'Buttons: **Reset everything** / Cancel'."""
    for line in SPEC.read_text(encoding="utf-8").splitlines():
        if line.startswith("- `privacy.reset.confirm`"):
            match = re.search(r"Buttons: \*\*(.+?)\*\* / (.+?)\s*$", line)
            if match:
                return match.group(1), match.group(2)
    raise SystemExit("the privacy.reset.confirm buttons were not found in docs/09 section 7.9")


def reset_progress_label() -> str:
    """09 7.9: '**Privacy** (Share anonymous usage · ... · Export my data · Reset progress)': the last item."""
    match = re.search(r"\*\*Privacy\*\* \(([^)]+)\)", SPEC.read_text(encoding="utf-8"))
    if not match:
        raise SystemExit("the Privacy settings list was not found in docs/09 section 7.9")
    return match.group(1).split(" · ")[-1].strip()


def main() -> None:
    strings = json.loads(CATALOG.read_text(encoding="utf-8"))["strings"]
    prayer, time = example_prayer_and_time()
    destructive, cancel = reset_buttons()

    undo = catalog_value(strings, "today.undo")  # "Marked {prayer} as prayed. **Undo**"
    undo_match = re.fullmatch(r"(.*?)\s*\*\*(.+?)\*\*", undo)
    if not undo_match:
        raise SystemExit("today.undo no longer has the shape 'message **Action**'")
    success_message = undo_match.group(1).replace("{prayer}", prayer)
    undo_action = undo_match.group(2)
    info_message = catalog_value(strings, "today.notStartedToast").replace("{prayer}", prayer).replace("{time}", time)

    reset = catalog_value(strings, "settings.privacy.reset.confirm")  # "Reset all progress? This clears ..."
    reset_title, _, reset_message = reset.partition("? ")
    reset_title += "?"

    lines = [
        "#if DEBUG",
        "import Foundation",
        "",
        "/// Prompt and sheet samples for previews, the catalog and snapshot tests (G2-18, G2-20).",
        "/// Generated by ios/Packages/UsoolUI/Scripts/generate_prompts_sheets_preview_samples.py: every string is",
        "/// copied byte for byte from the app catalog (ios/Usool/Resources/Localizable.xcstrings; the key is in the",
        "/// comment) or from docs/09 sections 7.4 and 7.9. Never typed or edited by hand.",
        "extension PreviewSamples {",
    ]
    for name, key in CATALOG_SAMPLES:
        lines.append(f"    /// app catalog key `{key}`")
        lines.append(f"    static let {name} = {swift_string(catalog_value(strings, key))}")
    derived = [
        ("toastInfoMessage", info_message, "app catalog key `today.notStartedToast`, with the PRD 6.3 example prayer and time"),
        ("toastSuccessMessage", success_message, "app catalog key `today.undo`, the words before the bold action, same prayer"),
        ("toastUndoAction", undo_action, "app catalog key `today.undo`, the bold action word (no key of its own yet)"),
        ("confirmResetTitle", reset_title, "app catalog key `settings.privacy.reset.confirm`, the first sentence (no key of its own yet)"),
        ("confirmResetMessage", reset_message, "app catalog key `settings.privacy.reset.confirm`, the rest (no key of its own yet)"),
        ("confirmResetDestructive", destructive, "docs/09 section 7.9 `privacy.reset.confirm`, first button (no catalog key yet)"),
        ("confirmCancel", cancel, "docs/09 section 7.9 `privacy.reset.confirm`, second button (no catalog key yet)"),
        ("reportCancel", cancel, "docs/09 section 7.9, the nearest approved Cancel (report.* has no cancel key)"),
        ("settingsResetProgress", reset_progress_label(), "docs/09 section 7.9, Settings > Privacy, the Reset progress row (the button that opens the confirmation)"),
    ]
    for name, value, source in derived:
        lines.append(f"    /// {source}")
        lines.append(f"    static let {name} = {swift_string(value)}")
    lines += [
        "",
        "    // Synthetic data. Not copy: the lesson title comes from the content pack and a suggestion from the search",
        "    // provider, both at run time.",
        '    static let syntheticLessonTitle = "Lesson title"',
        '    static let syntheticCityTitle = "City name"',
        '    static let syntheticCitySubtitle = "Region, Country"',
        "    // SYNTHETIC placeholders for PlacePicker states that have no approved copy (a copy gap, listed in the report):",
        "    // a city search needs its own no-results line and its own error line. Not borrowed from other contexts.",
        '    static let placeNoResults = "No results text"',
        '    static let placeError = "Search error text"',
        "    // SYNTHETIC: what a person might have typed into the report field. Not copy and not content; the second is",
        "    // short enough that its widest word fits the field at accessibility size 5 on the narrow screen.",
        '    static let syntheticReportText = "Synthetic report text, typed by a test."',
        '    static let syntheticReportTextAX5 = "Synthetic note, typed here."',
        "}",
        "#endif",
        "",
    ]
    OUT.write_text("\n".join(lines), encoding="utf-8")
    print(f"wrote {OUT.relative_to(ROOT)} ({len(CATALOG_SAMPLES) + len(derived)} strings)")


if __name__ == "__main__":
    main()
