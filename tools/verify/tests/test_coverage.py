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
