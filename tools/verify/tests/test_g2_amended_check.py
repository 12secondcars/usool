"""The G2 components-80 check, amended (ADR 024): it reads Code, Preview and Test, not Proto or A11y."""

from pathlib import Path

import pytest

from verify import verify_g2

HEADER = (
    "## 3. Inventory\n\n### 3.1 Foundations\n\n"
    "| Component | Variants / states | Proto | Code | Preview | Test | A11y | Notes |\n"
    "|---|---|---|---|---|---|---|---|\n"
)
DONE = "✅"
PROTOS = ["⬜ **NEW**", "⚠️ 04", "✅ 02"]
A11YS = ["🟡", "⬜", "✅"]


def row(
    name: str, code: str = DONE, preview: str = DONE, test: str = DONE, proto: str = "✅ 02", a11y: str = "🟡"
) -> str:
    return f"| `{name}` | variants | {proto} | {code} | {preview} | {test} | {a11y} | notes |\n"


def tracker(tmp_path: Path, rows: list[str]) -> Path:
    path = tmp_path / verify_g2.UI_KIT
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(HEADER + "".join(rows), encoding="utf-8")
    return tmp_path


def seventy_nine() -> list[str]:
    return [row(f"C{i}", proto=PROTOS[i % 3], a11y=A11YS[i % 3]) for i in range(79)]


def test_80_rows_with_code_preview_test_done_pass_whatever_proto_and_a11y_say(tmp_path: Path) -> None:
    assert verify_g2.components_done(tracker(tmp_path, [*seventy_nine(), row("C79")])) == []


@pytest.mark.parametrize("state", ["⬜", "🟡"])
@pytest.mark.parametrize("column", ["code", "preview", "test"])
def test_a_row_not_done_in_code_preview_or_test_is_named(tmp_path: Path, column: str, state: str) -> None:
    broken = row("Broken", **{column: state})
    problems = verify_g2.components_done(tracker(tmp_path, [*seventy_nine(), broken]))
    assert problems == ["not Code+Preview+Test ✅: `Broken`"]


def test_fewer_than_80_rows_is_still_reported(tmp_path: Path) -> None:
    problems = verify_g2.components_done(tracker(tmp_path, seventy_nine()))
    assert problems == ["tracker lists 79 components, expected 80"]
