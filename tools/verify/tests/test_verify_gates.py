"""Every gate runs to a GATE line, fails on an empty repo and names what's missing."""

import importlib
import re
from pathlib import Path

import pytest

from verify import gate
from verify.gate import Check, run_gate

LINE = re.compile(r"CHECK [\w-]+: (PASS|FAIL)|    - .*|GATE G\d: (PASS|FAIL) \(\d+/\d+\)")


@pytest.mark.parametrize("n", [0, 1, 2, 3, 4])
def test_each_gate_fails_on_an_empty_repo(
    n: int, tmp_path: Path, monkeypatch: pytest.MonkeyPatch, capsys: pytest.CaptureFixture[str]
) -> None:
    monkeypatch.setenv(gate.NESTED_ENV, "1")  # heavy checks report "not run" instead of building
    (tmp_path / "docs").mkdir()
    module = importlib.import_module(f"verify.verify_g{n}")
    code = run_gate(f"G{n}", module.CHECKS, tmp_path)
    out = capsys.readouterr().out.strip().splitlines()
    assert code == 1
    assert out[-1].startswith(f"GATE G{n}: FAIL (")
    assert all(LINE.fullmatch(line) for line in out), [line for line in out if not LINE.fullmatch(line)]
    assert len({line.split(":")[0] for line in out if line.startswith("CHECK")}) == len(module.CHECKS)


def test_gate_passes_only_when_every_check_passes(capsys: pytest.CaptureFixture[str], tmp_path: Path) -> None:
    ok = Check("ok", lambda repo: [])
    bad = Check("bad", lambda repo: ["missing: thing"])
    assert run_gate("GX", [ok], tmp_path) == 0
    assert run_gate("GX", [ok, bad], tmp_path) == 1
    out = capsys.readouterr().out
    assert "GATE GX: PASS (1/1)" in out
    assert "CHECK bad: FAIL\n    - missing: thing" in out
    assert "GATE GX: FAIL (1/2)" in out


def test_a_crashing_check_fails(capsys: pytest.CaptureFixture[str], tmp_path: Path) -> None:
    def boom(repo: Path) -> list[str]:
        raise ValueError("no")

    assert run_gate("GX", [Check("boom", boom)], tmp_path) == 1
    assert "check crashed: ValueError: no" in capsys.readouterr().out


def test_heavy_checks_do_not_run_when_nested(
    monkeypatch: pytest.MonkeyPatch, capsys: pytest.CaptureFixture[str], tmp_path: Path
) -> None:
    monkeypatch.setenv(gate.NESTED_ENV, "1")
    ran: list[bool] = []

    def heavy(repo: Path) -> list[str]:
        ran.append(True)
        return []

    assert run_gate("GX", [Check("heavy", heavy, heavy=True)], tmp_path) == 1
    assert ran == []
    assert "not run: heavy check" in capsys.readouterr().out
