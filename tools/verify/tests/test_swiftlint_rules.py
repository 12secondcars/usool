"""ST-2: each custom SwiftLint rule fires on its own bad fixture, and nothing fires on the clean ones.

The fixtures sit under the root config's `excluded` paths so `make lint-swift` ignores them; SwiftLint
still lints files passed explicitly, which is how these tests run them against the real `.swiftlint.yml`.
"""

import json
import shutil
import subprocess
from collections import Counter
from pathlib import Path

import pytest

REPO_ROOT = Path(__file__).resolve().parents[3]
CONFIG = REPO_ROOT / ".swiftlint.yml"
FIXTURES = REPO_ROOT / "tools" / "verify" / "fixtures" / "swiftlint"

# rule id → violations in <rule>_bad.swift
EXPECTED_BAD = {
    "color_literal_outside_design": 3,
    "system_font_outside_design": 2,
    "font_size_below_12": 2,
    "text_literal_outside_previews": 2,
    "no_print": 2,
    "force_unwrap_outside_tests": 2,
}

# Files where a rule's path scope allows what would otherwise be a violation.
SCOPED_CLEAN = [
    "scoped/ios/Packages/UsoolDesign/Sources/UsoolDesign/Tokens.swift",
    "scoped/ios/Packages/UsoolUI/Sources/UsoolUI/Previews/GreetingPreviews.swift",
    "scoped/ios/Packages/UsoolUI/Tests/UsoolUIComponentTests/GreetingTests.swift",
    "scoped/ios/UsoolUITests/GreetingUITests.swift",
]


def _swiftlint() -> str:
    path = shutil.which("swiftlint")
    assert path is not None, "swiftlint is not installed (brew bundle installs it)"
    return path


def _lint(paths: list[Path]) -> list[dict[str, object]]:
    result = subprocess.run(
        [_swiftlint(), "lint", "--strict", "--quiet", "--no-cache", "--reporter", "json", "--config", str(CONFIG)]
        + [str(p) for p in paths],
        cwd=REPO_ROOT,
        capture_output=True,
        text=True,
        check=False,
    )
    violations: list[dict[str, object]] = json.loads(result.stdout or "[]")
    return violations


@pytest.fixture(scope="module")
def fired() -> dict[str, Counter[str]]:
    """Fixture path (relative to FIXTURES) → rule ids that fired on it, with counts."""
    files = sorted(FIXTURES.rglob("*.swift"))
    by_file: dict[str, Counter[str]] = {f.relative_to(FIXTURES).as_posix(): Counter() for f in files}
    for violation in _lint(files):
        relative = Path(str(violation["file"])).resolve().relative_to(FIXTURES.resolve()).as_posix()
        by_file[relative][str(violation["rule_id"])] += 1
    return by_file


def test_every_rule_has_a_bad_and_a_good_fixture() -> None:
    for rule in EXPECTED_BAD:
        assert (FIXTURES / f"{rule}_bad.swift").is_file()
        assert (FIXTURES / f"{rule}_good.swift").is_file()


@pytest.mark.parametrize(("rule", "count"), EXPECTED_BAD.items())
def test_rule_fires_on_its_bad_fixture_and_nothing_else_does(
    fired: dict[str, Counter[str]], rule: str, count: int
) -> None:
    assert fired[f"{rule}_bad.swift"] == Counter({rule: count})


@pytest.mark.parametrize("rule", EXPECTED_BAD)
def test_good_fixture_is_clean(fired: dict[str, Counter[str]], rule: str) -> None:
    assert fired[f"{rule}_good.swift"] == Counter()


@pytest.mark.parametrize("path", SCOPED_CLEAN)
def test_rules_respect_their_path_scope(fired: dict[str, Counter[str]], path: str) -> None:
    assert fired[path] == Counter()


def test_repository_tree_is_clean() -> None:
    result = subprocess.run(
        [_swiftlint(), "lint", "--strict", "--quiet", "--no-cache"],
        cwd=REPO_ROOT,
        capture_output=True,
        text=True,
        check=False,
    )
    assert result.returncode == 0, result.stdout + result.stderr
