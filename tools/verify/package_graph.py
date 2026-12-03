"""ST-5: check the Swift package graph against ARCHITECTURE §3.

app → UsoolFeatures → UsoolUI | UsoolDomain | UsoolAPI | UsoolData | UsoolContent | UsoolPlatform → UsoolDesign

UsoolDomain has no dependencies and imports only Foundation. UsoolUI depends only on UsoolDesign.
Nothing depends upward. Remote packages need an ADR, so none are allowed here.

Usage: python -m verify.package_graph [repo_root]
"""

import re
import sys
from collections.abc import Sequence
from pathlib import Path

PACKAGES_DIR = Path("ios") / "Packages"

# package → (dependencies it may have, dependencies it must have)
RULES: dict[str, tuple[frozenset[str], frozenset[str]]] = {
    "UsoolDesign": (frozenset(), frozenset()),
    "UsoolDomain": (frozenset(), frozenset()),
    "UsoolUI": (frozenset({"UsoolDesign"}), frozenset({"UsoolDesign"})),
    "UsoolContent": (frozenset({"UsoolDesign"}), frozenset()),
    "UsoolData": (frozenset({"UsoolDesign"}), frozenset()),
    "UsoolAPI": (frozenset({"UsoolDesign"}), frozenset()),
    "UsoolPlatform": (frozenset({"UsoolDesign"}), frozenset()),
    "UsoolFeatures": (
        frozenset({"UsoolUI", "UsoolDomain", "UsoolAPI", "UsoolData", "UsoolContent", "UsoolPlatform", "UsoolDesign"}),
        frozenset({"UsoolUI", "UsoolDomain", "UsoolAPI", "UsoolData", "UsoolContent", "UsoolPlatform"}),
    ),
}

DOMAIN = "UsoolDomain"
DOMAIN_ALLOWED_IMPORTS = frozenset({"Foundation"})

_STRING_OR_COMMENT = re.compile(r"(\"(?:\\.|[^\"\\\n])*\")|//[^\n]*")
_PATH_DEP = re.compile(r"\.package\(\s*(?:name:\s*\"[^\"]*\"\s*,\s*)?path:\s*\"([^\"]+)\"")
_URL_DEP = re.compile(r"\.package\(\s*(?:name:\s*\"[^\"]*\"\s*,\s*)?url:\s*\"([^\"]+)\"")
_IMPORT = re.compile(
    r"^\s*(?:@\w+\s+)*import\s+(?:(?:typealias|struct|class|enum|protocol|let|var|func)\s+)?([A-Za-z_]\w*)",
    re.MULTILINE,
)


def _strip_comments(text: str) -> str:
    """Drop // comments but keep string literals (URLs contain //)."""
    return _STRING_OR_COMMENT.sub(lambda m: m.group(1) or "", text)


def local_dependencies(package_swift: Path) -> set[str]:
    """Names of the local packages a Package.swift depends on (the last path component)."""
    text = _strip_comments(package_swift.read_text(encoding="utf-8"))
    return {Path(match).name for match in _PATH_DEP.findall(text)}


def remote_dependencies(package_swift: Path) -> list[str]:
    text = _strip_comments(package_swift.read_text(encoding="utf-8"))
    return _URL_DEP.findall(text)


def imported_modules(source: Path) -> list[str]:
    return _IMPORT.findall(_strip_comments(source.read_text(encoding="utf-8")))


def _check_package(name: str, package_swift: Path) -> list[str]:
    allowed, required = RULES[name]
    violations = [
        f"{name} has a remote dependency {url} (needs an ADR; not allowed in G0)"
        for url in remote_dependencies(package_swift)
    ]
    deps = local_dependencies(package_swift)
    violations += [f"{name} must not depend on {dep}" for dep in sorted(deps - allowed)]
    violations += [f"{name} must depend on {dep}" for dep in sorted(required - deps)]
    return violations


def _check_domain_imports(package_dir: Path) -> list[str]:
    violations: list[str] = []
    for source in sorted((package_dir / "Sources").rglob("*.swift")):
        relative = source.relative_to(package_dir).as_posix()
        for module in imported_modules(source):
            if module not in DOMAIN_ALLOWED_IMPORTS:
                violations.append(f"{DOMAIN} imports {module} in {relative} (only Foundation is allowed)")
    return violations


def check(repo_root: Path) -> list[str]:
    """Return every violation of the package graph rules under repo_root (empty when clean)."""
    packages_dir = repo_root / PACKAGES_DIR
    present = {p.parent.name for p in packages_dir.glob("*/Package.swift")} if packages_dir.is_dir() else set()
    violations = [f"missing package {name}" for name in RULES if name not in present]
    violations += [f"unknown package {name} (not in ARCHITECTURE §3)" for name in sorted(present - RULES.keys())]
    for name in RULES:
        if name in present:
            violations += _check_package(name, packages_dir / name / "Package.swift")
    if DOMAIN in present:
        violations += _check_domain_imports(packages_dir / DOMAIN)
    return violations


def main(argv: Sequence[str] | None = None) -> int:
    args = list(sys.argv[1:] if argv is None else argv)
    root = Path(args[0]) if args else Path(__file__).resolve().parents[2]
    violations = check(root)
    for violation in violations:
        print(f"package graph: {violation}")
    if not violations:
        print("package graph: ok")
    return 1 if violations else 0


if __name__ == "__main__":
    raise SystemExit(main())
