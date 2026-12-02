"""CONSTRAINTS.md must carry every row of docs/13 §2 with the same threshold."""

from __future__ import annotations

import re
from pathlib import Path

from verify.gate import Problems

QA = "docs/13-qa-and-testing-plan.md"
CONSTRAINTS = "CONSTRAINTS.md"
PATH_TOKEN = re.compile(r"`((?:tools|\.github|api|ios|content)/[^`]+|[\w.-]+\.ya?ml|\.swiftlint\.yml)`")


def _section(text: str, heading_prefix: str) -> str:
    start = text.index(heading_prefix)
    nxt = text.find("\n## ", start + 1)
    return text[start : nxt if nxt != -1 else len(text)]


def table_rows(markdown: str) -> list[list[str]]:
    rows = []
    for line in markdown.splitlines():
        if not line.startswith("|") or set(line.replace("|", "").strip()) <= {"-", " ", ":"}:
            continue
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        rows.append(cells)
    return rows[1:]  # drop the header row


def qa_rows(repo: Path) -> list[tuple[str, str, str]]:
    section = _section((repo / QA).read_text(encoding="utf-8"), "## 2. The quality bar")
    return [(r[0], r[1], r[2]) for r in table_rows(section) if len(r) >= 3]


def check(repo: Path) -> Problems:
    if not (repo / CONSTRAINTS).exists():
        return [f"missing: {CONSTRAINTS}"]
    rows = {r[0]: r for r in table_rows((repo / CONSTRAINTS).read_text(encoding="utf-8")) if len(r) >= 5}
    problems: Problems = []
    for dimension, threshold, enforced in qa_rows(repo):
        row = rows.get(dimension)
        if row is None:
            problems.append(f"QA §2 row missing from CONSTRAINTS.md: {dimension}")
            continue
        if row[1] != threshold:
            problems.append(f"threshold differs for {dimension}: QA {threshold!r} vs {row[1]!r}")
        if row[2] != enforced:
            problems.append(f"enforcement differs for {dimension}: QA {enforced!r} vs {row[2]!r}")
        if not row[3].strip("` "):
            problems.append(f"no check id for {dimension}")
        if enforced.startswith("CI"):
            paths = PATH_TOKEN.findall(row[4])
            workflows = re.findall(r"`?([\w-]+\.yml)`?", row[4])
            exists = [p for p in paths if (repo / p).exists()] + [
                w for w in workflows if (repo / ".github/workflows" / w).exists() or (repo / w).exists()
            ]
            if not exists:
                problems.append(f"CI row {dimension} names no existing workflow or script: {row[4]}")
    return problems
