"""GATE G3 · Screens (docs/backlog.md phase summary; PRD §6; QA §4.8). `make verify-g3`."""

from __future__ import annotations

from pathlib import Path

from verify import phase
from verify.gate import Check, Problems, main_for, sh, tail

SCREENS = [
    "OpeningView",
    "WelcomeView",
    "TourView",
    "TodayView",
    "PathView",
    "LessonView",
    "CheckInView",
    "WuduGuideView",
    "HowToPrayView",
    "PrayerReferenceView",
    "PrayerView",
    "QiblahView",
    "ZakahView",
    "SchoolsCompareView",
    "WordsView",
    "NamesView",
    "HeartView",
    "CircleView",
    "SettingsView",
]


def _se(repo: Path) -> Problems:
    result = sh(["make", "test-ui", "SIM=iPhone SE (3rd generation)"], repo, timeout=3600)
    return [] if result.code == 0 else ["E2E on iPhone SE (3rd generation) failed", *tail(result.output)]


CHECKS = [
    phase.earlier_gate(2),
    phase.FROZEN,
    phase.swift_types("screens", "ios/Packages/UsoolFeatures/Sources/**/*.swift", SCREENS),
    Check("e2e-journeys", lambda repo: phase.case_ids(repo, ["ios/UsoolUITests/**/*.swift"], phase.ids("E2E", 8))),
    phase.make_check("e2e-iphone-17", "test-ui"),
    Check("e2e-iphone-se", _se, heavy=True),
    phase.make_check("ios-tests", "test-ios"),
    phase.coverage_check("app-coverage", "*", 0.70),
    phase.files_exist("fidelity-baselines", ["docs/fidelity/approved.md"]),
    phase.files_exist("testflight", ["ios/fastlane/Fastfile"]),
]


def main() -> None:
    main_for("G3", CHECKS)


if __name__ == "__main__":
    main()
