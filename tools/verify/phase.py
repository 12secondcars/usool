"""Checks shared by verify_g1 to verify_g4."""

from __future__ import annotations

import re
from collections.abc import Sequence
from pathlib import Path

import yaml

from verify import coverage, guardrails
from verify.gate import Check, Problems, grep_files, make, sh, tail


def earlier_gate(n: int) -> Check:
    def run(repo: Path) -> Problems:
        result = sh(["uv", "run", "--quiet", "python", "-m", f"verify.verify_g{n}"], repo / "tools", timeout=7200)
        last = result.output.strip().splitlines()[-1] if result.output.strip() else ""
        if result.code == 0 and last.startswith(f"GATE G{n}: PASS"):
            return []
        failing = [ln for ln in result.output.splitlines() if ln.endswith(": FAIL")]
        return [f"verify_g{n} ends {last!r}", *failing]

    return Check("earlier-gates", run, heavy=True)


FROZEN = Check("frozen-gates", lambda repo: guardrails.frozen_files(repo) or _tag_exists(repo))


def _tag_exists(repo: Path) -> Problems:
    if sh(["git", "rev-parse", "-q", "--verify", f"refs/tags/{guardrails.FREEZE_TAG}"], repo).code != 0:
        return [f"tag {guardrails.FREEZE_TAG} does not exist yet"]
    return []


def case_ids(repo: Path, globs: Sequence[str], ids: Sequence[str]) -> Problems:
    text = "\n".join(p.read_text(encoding="utf-8", errors="ignore") for g in globs for p in repo.glob(g) if p.is_file())
    return [f"no named test for {case}" for case in ids if not re.search(rf"\b{re.escape(case)}\b", text)]


def ids(prefix: str, count: int) -> list[str]:
    return [f"{prefix}-{n}" for n in range(1, count + 1)]


def make_check(name: str, target: str, timeout: int = 3600) -> Check:
    return Check(name, lambda repo: make(target, repo, timeout), heavy=True)


def coverage_check(name: str, target: str, minimum: float) -> Check:
    return Check(name, lambda repo: coverage.at_least(repo, target, minimum))


def files_exist(name: str, paths: Sequence[str]) -> Check:
    return Check(name, lambda repo: [f"missing: {p}" for p in paths if not (repo / p).exists()])


def content_line(name: str, prefix: str, needle: str) -> Check:
    def run(repo: Path) -> Problems:
        result = sh(["make", "content-check"], repo, timeout=900)
        line = next((ln.strip() for ln in result.output.splitlines() if ln.strip().startswith(prefix)), "")
        if "PASS" in line and needle in line:
            return []
        return [f"{prefix} should PASS with {needle!r}: {line or 'no line'}", *([] if line else tail(result.output))]

    return Check(name, run, heavy=True)


def review_status(name: str, allowed: str, expected_count: int) -> Check:
    def run(repo: Path) -> Problems:
        records = sorted((repo / "content/reviews").glob("*.yaml"))
        problems = (
            [] if len(records) == expected_count else [f"{len(records)} ReviewRecords, expected {expected_count}"]
        )
        for record in records:
            status = (yaml.safe_load(record.read_text(encoding="utf-8")) or {}).get("status")
            if status != allowed:
                problems.append(f"{record.name}: status {status!r}, expected {allowed!r}")
        return problems

    return Check(name, run)


def swift_types(name: str, glob: str, type_names: Sequence[str]) -> Check:
    def run(repo: Path) -> Problems:
        hits = grep_files(repo, [glob], r"\b(struct|class|enum|protocol|actor)\s+\w+")
        declared = {re.findall(r"(?:struct|class|enum|protocol|actor)\s+(\w+)", ln)[0] for _, _, ln in hits}
        return [f"no type {t} in {glob}" for t in type_names if t not in declared]

    return Check(name, run)
