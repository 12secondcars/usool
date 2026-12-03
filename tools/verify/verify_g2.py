"""GATE G2 · Components (docs/backlog.md phase summary; 11 UI Kit; QA §4.4, §4.9). `make verify-g2`."""

from __future__ import annotations

import re
from pathlib import Path

from verify import phase
from verify.gate import Check, Problems, main_for

UI_KIT = "docs/11-ui-kit-component-library.md"


def components_done(repo: Path) -> Problems:
    text = (repo / UI_KIT).read_text(encoding="utf-8")
    start = text.index("## 3.")
    rows = [ln for ln in text[start:].splitlines() if re.match(r"\| `?\w", ln) and "Component" not in ln]
    rows = [ln for ln in rows if ln.count("|") >= 7]
    problems = [] if len(rows) >= 80 else [f"tracker lists {len(rows)} components, expected 80"]
    for row in rows:
        cells = [c.strip() for c in row.strip().strip("|").split("|")]
        if not all("✅" in c for c in cells[2:6]):
            problems.append(f"not Code+Preview+Test+A11y ✅: {cells[0]}")
    return problems


CHECKS = [
    phase.earlier_gate(1),
    phase.FROZEN,
    Check("components-80", components_done),
    phase.make_check("ios-tests", "test-ios"),
    phase.coverage_check("ui-coverage", "UsoolUI", 0.80),
    phase.swift_types(
        "platform-protocols",
        "ios/Packages/UsoolPlatform/Sources/**/*.swift",
        ["AnalyticsClient", "CrashReporter", "Haptics", "NetworkMonitor", "Biometrics"],
    ),
    phase.files_exist("catalog-audit", ["ios/UsoolUITests/CatalogAuditTests.swift"]),
    phase.make_check("a11y-audit", "test-ui"),
    phase.make_check("lint", "lint", 1200),
]


def main() -> None:
    main_for("G2", CHECKS)


if __name__ == "__main__":
    main()
