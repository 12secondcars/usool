"""The two G0 checks amended for G1 (ADR 022): what they now let through, and what they still stop."""

from pathlib import Path

from verify import verify_g0

FEATURES = "ios/Packages/UsoolFeatures/Sources/UsoolFeatures"
RENDERER = f"{FEATURES}/Lesson/Renderer/LessonRenderer.swift"
EXTRACTED = [f"{stage}.{n}" for stage in range(2, 8) for n in range(1, 9)][:47]


def write(root: Path, rel: str, text: str) -> None:
    path = root / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding="utf-8")


def lesson_problems(root: Path, ids: list[str]) -> list[str]:
    for lesson in ids:
        write(root, f"content/lessons/{lesson}.md", "---\n---\n")
    return [p for p in verify_g0.content_extracted(root) if "lesson files" in p]


def test_the_lesson_renderer_may_declare_views(tmp_path: Path) -> None:
    write(tmp_path, RENDERER, "struct LessonRenderer: View {}\n")
    assert verify_g0.forbidden_code(tmp_path) == []


def test_a_feature_screen_outside_the_renderer_still_fails(tmp_path: Path) -> None:
    screens = [
        f"{FEATURES}/Lesson/LessonView.swift",
        f"{FEATURES}/Lesson/RendererExtras/Extra.swift",
        f"{FEATURES}/Today/TodayView.swift",
    ]
    for rel in screens:
        write(tmp_path, rel, "struct Screen: View {}\n")
    assert verify_g0.forbidden_code(tmp_path) == [f"{rel}:1: feature screen before G3" for rel in screens]


def test_forbidden_imports_still_fail_inside_the_renderer(tmp_path: Path) -> None:
    write(tmp_path, RENDERER, "import StoreKit\n")
    assert verify_g0.forbidden_code(tmp_path) == [f"{RENDERER}:1: forbidden in the MVP: import StoreKit"]


def test_47_extracted_lessons_pass_alone_as_at_g0(tmp_path: Path) -> None:
    assert len(EXTRACTED) == 47
    assert lesson_problems(tmp_path, EXTRACTED) == []


def test_47_extracted_lessons_pass_with_the_two_spec_lessons_as_at_g1(tmp_path: Path) -> None:
    assert lesson_problems(tmp_path, [*EXTRACTED, "1.1", "1.2"]) == []


def test_the_spec_lessons_do_not_stand_in_for_extracted_ones(tmp_path: Path) -> None:
    assert lesson_problems(tmp_path, [*EXTRACTED[:45], "1.1", "1.2"]) == [
        "45 extracted lesson files (1.1 and 1.2 not counted), expected 47"
    ]


def test_an_extra_extracted_lesson_still_fails(tmp_path: Path) -> None:
    assert lesson_problems(tmp_path, [*EXTRACTED, "8.1", "1.1", "1.2"]) == [
        "48 extracted lesson files (1.1 and 1.2 not counted), expected 47"
    ]
