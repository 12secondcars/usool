"""GATE G1 · Engine (docs/backlog.md phase summary; QA §4.2, §4.3, §4.5, §4.6, §4.7). `make verify-g1`."""

from __future__ import annotations

from pathlib import Path

from verify import phase
from verify.gate import Check, Problems, grep_files, main_for

DOMAIN_TESTS = ["ios/Packages/UsoolDomain/Tests/**/*.swift", "ios/Packages/UsoolPlatform/Tests/**/*.swift"]
DOMAIN_IDS = (
    phase.ids("PR", 9)
    + phase.ids("NT", 5)
    + phase.ids("QB", 15)
    + phase.ids("ZK", 5)
    + phase.ids("CI", 4)
    + phase.ids("PG", 5)
    + phase.ids("OP", 2)
)


def api_routes_live(repo: Path) -> Problems:
    stubs = grep_files(repo, ["api/app/routers/*.py"], r"501|NOT_IMPLEMENTED")
    return [f"{p.relative_to(repo)}:{n}: route still returns 501" for p, n, _ in stubs]


def toronto_exact(repo: Path) -> Problems:
    hits = grep_files(repo, DOMAIN_TESTS, r"2026.?11.?29")
    text = " ".join(ln for _, _, ln in grep_files(repo, DOMAIN_TESTS, r"6:04|7:29|12:06|2:24|3:01|4:43|6:08"))
    expected = ["6:04", "7:29", "12:06", "2:24", "3:01", "4:43", "6:08"]
    problems = [] if hits else ["no UsoolDomain test pins Toronto, 29 Nov 2026"]
    return problems + [f"Toronto test does not assert {t}" for t in expected if t not in text]


CHECKS = [
    phase.earlier_gate(0),
    phase.FROZEN,
    Check("domain-suites", lambda repo: phase.case_ids(repo, DOMAIN_TESTS, DOMAIN_IDS)),
    phase.make_check("ios-tests", "test-ios"),
    phase.coverage_check("domain-coverage", "UsoolDomain", 0.95),
    phase.files_exist("prayer-parity", ["ios/Packages/UsoolDomain/Tests/UsoolDomainTests/Fixtures/islamicapi"]),
    Check("toronto-exact", toronto_exact),
    Check(
        "data-suites",
        lambda repo: phase.case_ids(repo, ["ios/Packages/UsoolData/Tests/**/*.swift"], phase.ids("DB", 5)),
    ),
    phase.swift_types(
        "repositories",
        "ios/Packages/UsoolData/Sources/**/*.swift",
        [
            "ProfileRepository",
            "LessonProgressRepository",
            "CheckinRepository",
            "ReflectionRepository",
            "PrayerLogRepository",
            "DhikrRepository",
            "HeartCheckinRepository",
            "PrayerTimesRepository",
        ],
    ),
    Check("api-suites", lambda repo: phase.case_ids(repo, ["api/tests/**/*.py"], phase.ids("API", 9))),
    Check("api-routes", api_routes_live),
    phase.make_check("api-tests", "test-api"),
    phase.files_exist("api-client", ["ios/Packages/UsoolAPI/Sources/UsoolAPI/Generated"]),
    phase.content_line("content-49", "CT-2", "49"),
    Check("content-suites", lambda repo: phase.case_ids(repo, ["tools/build_content/**/*.py"], phase.ids("CT", 13))),
    phase.review_status("ct-9-pending", "pending", 49),
    Check(
        "renderer-49",
        lambda repo: phase.case_ids(repo, ["ios/Packages/UsoolFeatures/Tests/**/*.swift"], ["RendererAll49"]),
    ),
    phase.make_check("lint", "lint", 1200),
    phase.make_check("gitleaks", "secrets-scan", 600),
]


def main() -> None:
    main_for("G1", CHECKS)


if __name__ == "__main__":
    main()
