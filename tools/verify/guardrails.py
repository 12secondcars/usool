"""Guardrails that stop a weakened quality bar (CONSTRAINTS.md §1 and §3).

Run with `python -m verify.guardrails`; prints `file:line` for every violation and exits non-zero.
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

from verify.gate import REPO, Problems, grep_files, sh

TEST_GLOBS = ["ios/**/Tests/**/*.swift", "ios/*Tests/**/*.swift", "api/tests/**/*.py", "tools/**/tests/**/*.py"]
CODE_GLOBS = ["ios/**/*.swift", "api/**/*.py", "tools/**/*.py"]
EXEMPT = ("tools/verify/",)  # the gate's own code names these patterns; it is frozen after G0

SKIP_PATTERN = (
    r"@(?:Test|Suite)\b[^\n]*\.disabled\b|XCTSkip|pytest\.mark\.skip|pytest\.mark\.xfail|pytest\.skip\(|pytest\.xfail\("
    r"|unittest\.skip|@skip\b"
)
SUPPRESSION_PATTERN = r"swiftlint:disable|#\s*type:\s*ignore|#\s*noqa"
EXCEPTION_PATTERN = re.compile(r"exception:\s*#\d+")
EM_DASH = "—"
FREEZE_TAG = "g0-complete"
FROZEN_PATHS = ["tools/verify", "CONSTRAINTS.md"]


def _rel(repo: Path, path: Path) -> str:
    return path.relative_to(repo).as_posix()


def _hits(repo: Path, globs: list[str], pattern: str) -> list[tuple[str, int, str]]:
    out = []
    for path, number, line in grep_files(repo, globs, pattern):
        rel = _rel(repo, path)
        if rel.startswith(EXEMPT):
            continue
        out.append((rel, number, line))
    return out


def skipped_tests(repo: Path) -> Problems:
    return [f"{rel}:{n}: skipped or disabled test: {line}" for rel, n, line in _hits(repo, TEST_GLOBS, SKIP_PATTERN)]


def suppressions(repo: Path) -> Problems:
    return [
        f"{rel}:{n}: suppression without `exception: #<issue>`: {line}"
        for rel, n, line in _hits(repo, CODE_GLOBS, SUPPRESSION_PATTERN)
        if not EXCEPTION_PATTERN.search(line)
    ]


def em_dashes(repo: Path) -> Problems:
    hits = _hits(repo, ["content/**/*", "**/*.xcstrings"], EM_DASH)
    return [f"{rel}:{n}: em dash in content or UI strings" for rel, n, _ in hits]


def frozen_files(repo: Path, tag: str = FREEZE_TAG) -> Problems:
    if sh(["git", "rev-parse", "-q", "--verify", f"refs/tags/{tag}"], repo).code != 0:
        return []
    diff = sh(["git", "diff", "--stat", tag, "--", *FROZEN_PATHS], repo)
    if diff.code != 0:
        return [f"git diff against {tag} failed: {diff.output.strip()}"]
    return [f"frozen after {tag}: {line.strip()}" for line in diff.output.splitlines() if "|" in line]


CHECKS = {
    "skipped-tests": skipped_tests,
    "suppressions": suppressions,
    "em-dashes": em_dashes,
    "frozen-gates": frozen_files,
}


def all_problems(repo: Path) -> Problems:
    return [f"[{name}] {p}" for name, check in CHECKS.items() for p in check(repo)]


def main() -> None:
    problems = all_problems(REPO)
    for problem in problems:
        print(problem)
    print(f"guardrails: {'PASS' if not problems else 'FAIL'} ({len(problems)} violations)")
    sys.exit(1 if problems else 0)


if __name__ == "__main__":
    main()
