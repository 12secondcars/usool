"""GATE G4 · Hardening and launch gate (docs/backlog.md phase summary; QA §2, §6 to §8, §12.2). `make verify-g4`."""

from __future__ import annotations

import re
from pathlib import Path

from verify import phase
from verify.gate import Check, Problems, main_for

PERF_REPORT = "docs/perf-report.md"
PERF_LIMITS = {"perf-launch": 0.8, "perf-opening": 3.0, "perf-lesson": 0.3, "perf-scroll": 5.0}


def perf(repo: Path) -> Problems:
    path = repo / PERF_REPORT
    if not path.exists():
        return [f"missing {PERF_REPORT} (measured numbers per check id)"]
    text = path.read_text(encoding="utf-8")
    problems = []
    for check_id, limit in PERF_LIMITS.items():
        match = re.search(rf"{check_id}\D*([\d.]+)", text)
        if not match:
            problems.append(f"{check_id}: no measured value")
        elif float(match.group(1)) > limit:
            problems.append(f"{check_id}: {match.group(1)} over the limit {limit}")
    return problems


def ipa_size(repo: Path) -> Problems:
    path = repo / "build/ipa-size.txt"
    if not path.exists():
        return ["missing build/ipa-size.txt from the release lane"]
    megabytes = float(path.read_text(encoding="utf-8").split()[0])
    return [] if megabytes <= 40 else [f"app download size {megabytes} MB > 40 MB"]


def sections(name: str, rel: str, ids: list[str]) -> Check:
    def run(repo: Path) -> Problems:
        if not (repo / rel).exists():
            return [f"missing {rel}"]
        text = (repo / rel).read_text(encoding="utf-8")
        return [f"{rel} has no evidence for {i}" for i in ids if i not in text]

    return Check(name, run)


CHECKS = [
    phase.earlier_gate(3),
    phase.FROZEN,
    sections("a11y-suite", "docs/a11y-scripts.md", phase.ids("A11Y", 6)),
    Check("perf-suite", perf),
    sections("security-suite", "docs/security-report.md", phase.ids("SP", 9)),
    phase.files_exist("privacy-manifest", ["ios/Usool/PrivacyInfo.xcprivacy"]),
    Check("ipa-size", ipa_size),
    phase.review_status("reviews-approved", "approved", 49),
    phase.files_exist("launch-readiness", ["LAUNCH-READINESS.md"]),
    phase.make_check("lint", "lint", 1200),
]


def main() -> None:
    main_for("G4", CHECKS)


if __name__ == "__main__":
    main()
