"""Shared runner for the phase gates.

Each gate is a list of named checks. A check returns a list of problems; an empty list is a pass.
Output is one `CHECK <name>: PASS|FAIL` line per check (problems indented under a FAIL), then
`GATE <phase>: PASS (n/n)` or `GATE <phase>: FAIL (n/n)` where n/n is passed/total.
Gates never edit tracked files and never call anything but localhost.
"""

from __future__ import annotations

import os
import re
import subprocess
import sys
from collections.abc import Callable, Sequence
from dataclasses import dataclass
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
NESTED_ENV = "USOOL_VERIFY_NESTED"

Problems = list[str]


@dataclass(frozen=True)
class Check:
    name: str
    run: Callable[[Path], Problems]
    heavy: bool = False  # builds or runs a test suite; not run when a gate is invoked from another gate


def nested() -> bool:
    return os.environ.get(NESTED_ENV) == "1"


def run_gate(phase: str, checks: Sequence[Check], repo: Path = REPO) -> int:
    passed = 0
    for check in checks:
        if check.heavy and nested():
            problems = ["not run: heavy check inside a nested gate run"]
        else:
            try:
                problems = check.run(repo)
            except Exception as exc:  # a crashing check is a failing check, never a pass
                problems = [f"check crashed: {type(exc).__name__}: {exc}"]
        status = "PASS" if not problems else "FAIL"
        passed += not problems
        print(f"CHECK {check.name}: {status}", flush=True)
        for problem in problems[:25]:
            print(f"    - {problem}", flush=True)
        if len(problems) > 25:
            print(f"    - … and {len(problems) - 25} more", flush=True)
    verdict = "PASS" if passed == len(checks) else "FAIL"
    print(f"GATE {phase}: {verdict} ({passed}/{len(checks)})", flush=True)
    return 0 if verdict == "PASS" else 1


@dataclass(frozen=True)
class Result:
    code: int
    output: str


def sh(args: Sequence[str], cwd: Path, timeout: int = 1800, env: dict[str, str] | None = None) -> Result:
    """Run a command, capturing stdout+stderr. Brew tools are put on PATH."""
    full_env = dict(os.environ)
    full_env["PATH"] = "/opt/homebrew/bin:" + full_env.get("PATH", "")
    full_env.pop("VIRTUAL_ENV", None)
    if env:
        full_env.update(env)
    try:
        proc = subprocess.run(
            list(args), cwd=cwd, capture_output=True, text=True, timeout=timeout, env=full_env, check=False
        )
    except subprocess.TimeoutExpired:
        return Result(124, f"timed out after {timeout}s: {' '.join(args)}")
    except FileNotFoundError as exc:
        return Result(127, str(exc))
    return Result(proc.returncode, proc.stdout + proc.stderr)


def tail(text: str, lines: int = 8) -> list[str]:
    return [line for line in text.strip().splitlines()[-lines:] if line.strip()]


def make(target: str, repo: Path, timeout: int = 1800) -> Problems:
    result = sh(["make", target], repo, timeout=timeout)
    if result.code != 0:
        return [f"`make {target}` exited {result.code}", *tail(result.output)]
    return []


def missing(repo: Path, paths: Sequence[str]) -> Problems:
    return [f"missing: {p}" for p in paths if not (repo / p).exists()]


def grep_files(repo: Path, globs: Sequence[str], pattern: str) -> list[tuple[Path, int, str]]:
    regex = re.compile(pattern)
    hits: list[tuple[Path, int, str]] = []
    for glob in globs:
        for path in sorted(repo.glob(glob)):
            if not path.is_file() or any(part in {".build", "build", ".venv", "node_modules"} for part in path.parts):
                continue
            try:
                text = path.read_text(encoding="utf-8")
            except UnicodeDecodeError:
                continue
            for number, line in enumerate(text.splitlines(), 1):
                if regex.search(line):
                    hits.append((path, number, line.strip()))
    return hits


def main_for(phase: str, checks: Sequence[Check]) -> None:
    sys.exit(run_gate(phase, checks))
