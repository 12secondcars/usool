"""Coverage thresholds from CONSTRAINTS.md, read from `xccov` JSON (build/coverage/coverage.json)."""

from __future__ import annotations

import json
from pathlib import Path
from typing import Any

from verify.gate import Problems

XCCOV = "build/coverage/coverage.json"


def load(repo: Path) -> dict[str, Any] | None:
    path = repo / XCCOV
    if not path.exists():
        return None
    data: dict[str, Any] = json.loads(path.read_text(encoding="utf-8"))
    return data


def target_line_coverage(report: dict[str, Any], target: str) -> float | None:
    for entry in report.get("targets", []):
        name = str(entry.get("name", ""))
        if name == target or name.split(".")[0] == target:
            return float(entry["lineCoverage"])
    return None


def package_source_coverage(report: dict[str, Any], package: str) -> float | None:
    """Lines of the package's own source files. Xcode links a static package into its test bundle, so the report
    has no target named after it, and the bundle's own number also counts the test files."""
    marker = f"/ios/Packages/{package}/Sources/"
    files: dict[str, tuple[int, int]] = {}
    for entry in report.get("targets", []):
        for file in entry.get("files", []):
            path = str(file.get("path", ""))
            if marker in path:  # a file linked into two bundles counts once, at its better-covered run
                files[path] = max(files.get(path, (0, 0)), (int(file["coveredLines"]), int(file["executableLines"])))
    executable = sum(lines for _, lines in files.values())
    return sum(covered for covered, _ in files.values()) / executable if executable else None


def at_least(repo: Path, target: str, minimum: float) -> Problems:
    report = load(repo)
    if report is None:
        return [f"no coverage report at {XCCOV} (run make test-ios)"]
    if target == "*":
        value: float | None = float(report.get("lineCoverage", 0.0))
    else:
        value = target_line_coverage(report, target)
        if value is None:
            value = package_source_coverage(report, target)
    if value is None:
        return [f"{target}: no coverage entry in {XCCOV}"]
    if value < minimum:
        return [f"{target}: {value:.1%} lines < {minimum:.0%}"]
    return []
