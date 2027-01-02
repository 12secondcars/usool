"""G0's `forbidden-code` amended for G3 (ADR 027): the screens G3 requires pass it, the forbidden code still fails."""

from pathlib import Path

import pytest

from verify import verify_g0

FEATURES = "ios/Packages/UsoolFeatures/Sources/UsoolFeatures"
SCREENS = [
    f"{FEATURES}/App/AppRootView.swift",
    f"{FEATURES}/Today/TodayView.swift",
    f"{FEATURES}/Lesson/LessonView.swift",
    f"{FEATURES}/Lesson/RendererExtras/Extra.swift",
    f"{FEATURES}/Lesson/Renderer/LessonRenderer.swift",
]
FORBIDDEN = [
    "import StoreKit",
    "import FoundationModels",
    "let auth = Clerk()",
    "SKPaymentQueue.default()",
    "let session = LanguageModelSession()",
]


def write(root: Path, rel: str, text: str) -> None:
    path = root / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding="utf-8")


def test_the_g3_screens_pass(tmp_path: Path) -> None:
    for rel in SCREENS:
        write(tmp_path, rel, "struct Screen: View {}\n")
    assert verify_g0.forbidden_code(tmp_path) == []


@pytest.mark.parametrize("line", FORBIDDEN)
@pytest.mark.parametrize("rel", SCREENS)
def test_forbidden_code_still_fails_in_a_screen(tmp_path: Path, rel: str, line: str) -> None:
    write(tmp_path, rel, f"struct Screen: View {{}}\n{line}\n")
    assert verify_g0.forbidden_code(tmp_path) == [f"{rel}:2: forbidden in the MVP: {line}"]


@pytest.mark.parametrize("line", FORBIDDEN)
def test_forbidden_code_still_fails_elsewhere(tmp_path: Path, line: str) -> None:
    rel = "ios/Packages/UsoolUI/Sources/UsoolUI/Any.swift"
    write(tmp_path, rel, f"{line}\n")
    assert verify_g0.forbidden_code(tmp_path) == [f"{rel}:1: forbidden in the MVP: {line}"]


def test_the_api_is_still_checked(tmp_path: Path) -> None:
    write(tmp_path, "api/app/auth.py", "from clerk import Clerk\n")
    assert verify_g0.forbidden_code(tmp_path) == ["api/app/auth.py:1: forbidden in the MVP: from clerk import Clerk"]
