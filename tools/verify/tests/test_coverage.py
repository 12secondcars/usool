import json
from pathlib import Path

from verify import coverage


def write_report(root: Path, report: dict[str, object]) -> None:
    path = root / coverage.XCCOV
    path.parent.mkdir(parents=True)
    path.write_text(json.dumps(report), encoding="utf-8")


def test_missing_report_fails(tmp_path: Path) -> None:
    assert coverage.at_least(tmp_path, "UsoolDomain", 0.95)


def test_threshold(tmp_path: Path) -> None:
    write_report(tmp_path, {"lineCoverage": 0.72, "targets": [{"name": "UsoolDomain", "lineCoverage": 0.96}]})
    assert coverage.at_least(tmp_path, "UsoolDomain", 0.95) == []
    assert coverage.at_least(tmp_path, "*", 0.70) == []
    assert coverage.at_least(tmp_path, "*", 0.80)
    assert coverage.at_least(tmp_path, "UsoolUI", 0.80) == [
        "UsoolUI: no coverage entry in build/coverage/coverage.json"
    ]


def source_file(package: str, name: str, covered: int, executable: int) -> dict[str, object]:
    path = f"/ci/checkout/ios/Packages/{package}/Sources/{package}/{name}"
    return {"path": path, "coveredLines": covered, "executableLines": executable}


def file_of_tests(package: str, covered: int) -> dict[str, object]:
    path = f"/ci/checkout/ios/Packages/{package}/Tests/{package}Tests/Tests.swift"
    return {"path": path, "coveredLines": covered, "executableLines": covered}


def bundle(name: str, files: list[dict[str, object]]) -> dict[str, object]:
    return {"name": name, "lineCoverage": 0.99, "files": files}


def test_a_package_with_no_target_of_its_own_is_measured_on_its_source_files(tmp_path: Path) -> None:
    files = [source_file("UsoolDomain", "A.swift", 60, 60), source_file("UsoolDomain", "B.swift", 36, 40)]
    write_report(tmp_path, {"targets": [bundle("UsoolDomainTests", [*files, file_of_tests("UsoolDomain", 900)])]})
    assert coverage.at_least(tmp_path, "UsoolDomain", 0.95) == []
    assert coverage.at_least(tmp_path, "UsoolDomain", 0.97) == ["UsoolDomain: 96.0% lines < 97%"]


def test_fully_covered_test_files_do_not_lift_the_package_number(tmp_path: Path) -> None:
    files = [source_file("UsoolDomain", "A.swift", 90, 100), file_of_tests("UsoolDomain", 900)]
    write_report(tmp_path, {"targets": [bundle("UsoolDomainTests", files)]})
    assert coverage.at_least(tmp_path, "UsoolDomain", 0.95) == ["UsoolDomain: 90.0% lines < 95%"]


def test_a_source_file_linked_into_two_bundles_counts_once(tmp_path: Path) -> None:
    one = bundle("UsoolDomainTests", [source_file("UsoolDomain", "A.swift", 96, 100)])
    two = bundle("UsoolFeaturesTests", [source_file("UsoolDomain", "A.swift", 10, 100)])
    write_report(tmp_path, {"targets": [one, two]})
    assert coverage.at_least(tmp_path, "UsoolDomain", 0.95) == []


def test_another_package_s_sources_are_not_counted(tmp_path: Path) -> None:
    files = [source_file("UsoolDomainExtras", "A.swift", 100, 100), source_file("UsoolData", "B.swift", 100, 100)]
    write_report(tmp_path, {"targets": [bundle("UsoolDataTests", files)]})
    assert coverage.at_least(tmp_path, "UsoolDomain", 0.95) == [
        "UsoolDomain: no coverage entry in build/coverage/coverage.json"
    ]
