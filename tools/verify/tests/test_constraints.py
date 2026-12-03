from pathlib import Path

from verify import constraints
from verify.gate import REPO

QA_SNIPPET = """# QA
## 2. The quality bar (`CONSTRAINTS.md`)

| Dimension | Threshold | Enforced |
|---|---|---|
| Domain logic coverage | ≥ 95% lines | CI (`xccov`) |
| Lesson open | ≤ 300 ms | Perf job |

---

## 3. Next
"""


def make_repo(tmp_path: Path, constraints_md: str) -> Path:
    (tmp_path / "docs").mkdir()
    (tmp_path / "docs/13-qa-and-testing-plan.md").write_text(QA_SNIPPET, encoding="utf-8")
    (tmp_path / ".github/workflows").mkdir(parents=True)
    (tmp_path / ".github/workflows/ios.yml").write_text("name: ios\n", encoding="utf-8")
    (tmp_path / "CONSTRAINTS.md").write_text(constraints_md, encoding="utf-8")
    return tmp_path


HEADER = "| Dimension | Threshold | Enforced | Check id | Where |\n|---|---|---|---|---|\n"


def test_complete_constraints_pass(tmp_path: Path) -> None:
    repo = make_repo(
        tmp_path,
        HEADER
        + "| Domain logic coverage | ≥ 95% lines | CI (`xccov`) | `domain-coverage` | `ios.yml` |\n"
        + "| Lesson open | ≤ 300 ms | Perf job | `perf-lesson` | perf job |\n",
    )
    assert constraints.check(repo) == []


def test_lowered_threshold_fails(tmp_path: Path) -> None:
    repo = make_repo(
        tmp_path,
        HEADER
        + "| Domain logic coverage | ≥ 90% lines | CI (`xccov`) | `domain-coverage` | `ios.yml` |\n"
        + "| Lesson open | ≤ 300 ms | Perf job | `perf-lesson` | perf job |\n",
    )
    assert any("threshold differs" in p for p in constraints.check(repo))


def test_missing_row_fails(tmp_path: Path) -> None:
    repo = make_repo(tmp_path, HEADER + "| Lesson open | ≤ 300 ms | Perf job | `perf-lesson` | perf job |\n")
    assert any("missing" in p for p in constraints.check(repo))


def test_ci_row_must_name_a_real_workflow(tmp_path: Path) -> None:
    repo = make_repo(
        tmp_path,
        HEADER
        + "| Domain logic coverage | ≥ 95% lines | CI (`xccov`) | `domain-coverage` | `nowhere.yml` |\n"
        + "| Lesson open | ≤ 300 ms | Perf job | `perf-lesson` | perf job |\n",
    )
    assert any("names no existing" in p for p in constraints.check(repo))


def test_real_constraints_file_matches_qa_plan() -> None:
    assert constraints.check(REPO) == []
