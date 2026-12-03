"""ST-5: the Swift package graph follows ARCHITECTURE §3 and UsoolDomain imports only Foundation."""

import shutil
from pathlib import Path

import pytest

from verify import package_graph

FIXTURES = Path(__file__).resolve().parent.parent / "fixtures" / "package_graph"
REPO_ROOT = Path(__file__).resolve().parents[3]


def _tree(tmp_path: Path, *overlays: str) -> Path:
    """Copy the correct graph, then lay each named fixture tree over it."""
    root = tmp_path / "repo"
    shutil.copytree(FIXTURES / "good", root)
    for overlay in overlays:
        shutil.copytree(FIXTURES / overlay, root, dirs_exist_ok=True)
    return root


def _package_swift(root: Path, name: str) -> Path:
    return root / "ios" / "Packages" / name / "Package.swift"


def test_correct_graph_passes(tmp_path: Path) -> None:
    assert package_graph.check(_tree(tmp_path)) == []


def test_ui_depending_on_data_fails(tmp_path: Path) -> None:
    violations = package_graph.check(_tree(tmp_path, "ui_to_data"))
    assert violations == ["UsoolUI must not depend on UsoolData"]


def test_domain_importing_swiftui_fails(tmp_path: Path) -> None:
    violations = package_graph.check(_tree(tmp_path, "domain_imports_swiftui"))
    assert violations == ["UsoolDomain imports SwiftUI in Sources/UsoolDomain/Bad.swift (only Foundation is allowed)"]


def test_domain_with_any_dependency_fails(tmp_path: Path) -> None:
    root = _tree(tmp_path)
    path = _package_swift(root, "UsoolDomain")
    path.write_text(
        path.read_text().replace("dependencies: [\n", 'dependencies: [\n        .package(path: "../UsoolDesign"),\n')
    )
    assert package_graph.check(root) == ["UsoolDomain must not depend on UsoolDesign"]


def test_upward_dependency_fails(tmp_path: Path) -> None:
    root = _tree(tmp_path)
    path = _package_swift(root, "UsoolData")
    path.write_text(
        path.read_text().replace("dependencies: [\n", 'dependencies: [\n        .package(path: "../UsoolFeatures"),\n')
    )
    assert package_graph.check(root) == ["UsoolData must not depend on UsoolFeatures"]


def test_features_missing_a_layer_fails(tmp_path: Path) -> None:
    root = _tree(tmp_path)
    path = _package_swift(root, "UsoolFeatures")
    path.write_text(path.read_text().replace('        .package(path: "../UsoolPlatform"),\n', ""))
    assert package_graph.check(root) == ["UsoolFeatures must depend on UsoolPlatform"]


def test_remote_package_fails(tmp_path: Path) -> None:
    root = _tree(tmp_path)
    path = _package_swift(root, "UsoolAPI")
    remote = '        .package(url: "https://github.com/example/thing.git", from: "1.0.0"),\n'
    path.write_text(path.read_text().replace("dependencies: [\n", "dependencies: [\n" + remote))
    assert package_graph.check(root) == [
        "UsoolAPI has a remote dependency https://github.com/example/thing.git (needs an ADR; not allowed in G0)"
    ]


def test_missing_package_fails(tmp_path: Path) -> None:
    root = _tree(tmp_path)
    shutil.rmtree(root / "ios" / "Packages" / "UsoolContent")
    assert "missing package UsoolContent" in package_graph.check(root)


def test_unknown_package_fails(tmp_path: Path) -> None:
    root = _tree(tmp_path)
    extra = root / "ios" / "Packages" / "UsoolExtra"
    shutil.copytree(root / "ios" / "Packages" / "UsoolDesign", extra)
    assert package_graph.check(root) == ["unknown package UsoolExtra (not in ARCHITECTURE §3)"]


@pytest.mark.parametrize(
    "line",
    [
        "import Foundation",
        "@testable import Foundation",
        "import struct Foundation.Date",
        "@preconcurrency import Foundation",
    ],
)
def test_foundation_import_forms_are_allowed(tmp_path: Path, line: str) -> None:
    root = _tree(tmp_path)
    source = root / "ios" / "Packages" / "UsoolDomain" / "Sources" / "UsoolDomain" / "Extra.swift"
    source.write_text(f"{line}\n\npublic enum Extra {{}}\n")
    assert package_graph.check(root) == []


@pytest.mark.parametrize("line", ["import SwiftData", "import CoreLocation", "@preconcurrency import Combine"])
def test_other_framework_imports_fail(tmp_path: Path, line: str) -> None:
    root = _tree(tmp_path)
    source = root / "ios" / "Packages" / "UsoolDomain" / "Sources" / "UsoolDomain" / "Extra.swift"
    source.write_text(f"{line}\n\npublic enum Extra {{}}\n")
    assert len(package_graph.check(root)) == 1


def test_main_exit_codes(tmp_path: Path, capsys: pytest.CaptureFixture[str]) -> None:
    assert package_graph.main([str(_tree(tmp_path))]) == 0
    assert package_graph.main([str(_tree(tmp_path / "bad", "ui_to_data"))]) == 1
    assert "UsoolUI must not depend on UsoolData" in capsys.readouterr().out


def test_repository_graph_passes() -> None:
    assert package_graph.check(REPO_ROOT) == []
