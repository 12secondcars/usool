from pathlib import Path

import pytest

from verify import guardrails


def write(root: Path, rel: str, text: str) -> None:
    path = root / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding="utf-8")


@pytest.mark.parametrize(
    ("rel", "text"),
    [
        ("ios/Packages/UsoolDomain/Tests/UsoolDomainTests/A.swift", '@Test(.disabled("later")) func a() {}\n'),
        ("ios/UsoolTests/B.swift", 'throw XCTSkip("no")\n'),
        ("api/tests/test_x.py", "@pytest.mark.skip\ndef test_a() -> None: ...\n"),
        ("tools/build_content/tests/test_y.py", "@pytest.mark.xfail\ndef test_b() -> None: ...\n"),
        ("api/tests/test_z.py", "def test_c() -> None:\n    pytest.skip('x')\n"),
    ],
)
def test_skipped_tests_are_caught(tmp_path: Path, rel: str, text: str) -> None:
    write(tmp_path, rel, text)
    problems = guardrails.skipped_tests(tmp_path)
    assert len(problems) == 1
    assert rel in problems[0]


def test_disabled_view_modifier_in_app_code_is_not_a_skipped_test(tmp_path: Path) -> None:
    write(tmp_path, "ios/Packages/UsoolUI/Sources/UsoolUI/Primitives/UsoolButton.swift", ".disabled(!isEnabled)\n")
    write(tmp_path, "ios/Packages/UsoolUI/Tests/UsoolUIComponentTests/A.swift", "view.disabled(true)\n")
    assert guardrails.skipped_tests(tmp_path) == []


def test_disabled_suite_trait_is_caught(tmp_path: Path) -> None:
    write(tmp_path, "ios/Packages/UsoolDomain/Tests/UsoolDomainTests/S.swift", '@Suite("x", .disabled()) struct S {}\n')
    assert len(guardrails.skipped_tests(tmp_path)) == 1


def test_clean_tests_pass(tmp_path: Path) -> None:
    write(tmp_path, "api/tests/test_ok.py", "def test_ok() -> None:\n    assert True\n")
    write(tmp_path, "ios/Usool/UsoolTests/Ok.swift", "@Test func ok() { #expect(true) }\n")
    assert guardrails.skipped_tests(tmp_path) == []


@pytest.mark.parametrize(
    ("rel", "text", "ok"),
    [
        ("ios/Usool/A.swift", "// swiftlint:disable force_unwrapping\n", False),
        ("ios/Usool/B.swift", "// swiftlint:disable:next force_unwrapping exception: #12\n", True),
        ("api/app/c.py", "x = 1  # type: ignore\n", False),
        ("api/app/d.py", "import os  # noqa: F401\n", False),
        ("api/app/e.py", "import os  # noqa: F401 exception: #7\n", True),
    ],
)
def test_suppressions_need_an_exception_issue(tmp_path: Path, rel: str, text: str, ok: bool) -> None:
    write(tmp_path, rel, text)
    problems = guardrails.suppressions(tmp_path)
    assert (problems == []) is ok
    if not ok:
        assert f"{rel}:1" in problems[0]


def test_em_dashes_in_content_and_string_catalog(tmp_path: Path) -> None:
    write(tmp_path, "content/lessons/2.1.md", "Fine line\nBad — line\n")
    write(tmp_path, "ios/Usool/Resources/Localizable.xcstrings", '{"a": "b — c"}\n')
    write(tmp_path, "docs/notes.md", "docs are not checked — here\n")
    problems = guardrails.em_dashes(tmp_path)
    assert len(problems) == 2
    assert any("content/lessons/2.1.md:2" in p for p in problems)


def test_no_em_dashes_passes(tmp_path: Path) -> None:
    write(tmp_path, "content/lessons/2.1.md", "Fine, line\n")
    assert guardrails.em_dashes(tmp_path) == []


def test_verify_folder_is_not_scanned(tmp_path: Path) -> None:
    write(tmp_path, "tools/verify/guardrails.py", "PATTERN = 'pytest.mark.skip'  # noqa\n")
    assert guardrails.skipped_tests(tmp_path) == []
    assert guardrails.suppressions(tmp_path) == []


def test_frozen_files_pass_without_the_tag(tmp_path: Path) -> None:
    assert guardrails.frozen_files(tmp_path, tag="no-such-tag") == []
