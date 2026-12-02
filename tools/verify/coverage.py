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


def at_least(repo: Path, target: str, minimum: float) -> Problems:
    report = load(repo)
    if report is None:
        return [f"no coverage report at {XCCOV} (run make test-ios)"]
    if target == "*":
        value: float | None = float(report.get("lineCoverage", 0.0))
    else:
        value = target_line_coverage(report, target)
    if value is None:
        return [f"{target}: no coverage entry in {XCCOV}"]
    if value < minimum:
        return [f"{target}: {value:.1%} lines < {minimum:.0%}"]
    return []
