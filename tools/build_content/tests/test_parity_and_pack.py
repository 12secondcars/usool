"""CT-11 parity fixtures (G0-33), pack determinism and CT-12 (G0-32), review records (G0-34), the CLI."""

from __future__ import annotations

import json
import shutil
from pathlib import Path

import pytest
import yaml
from pydantic import ValidationError

from build_content import cli, pack, reviews
from build_content.loader import load_content
from build_content.parity import apply_allowlist, check_lesson, lesson_lines
from build_content.schema import AllowlistEntry

REPO = Path(__file__).resolve().parents[3]
FRAME = [
    "Usool – Lesson",
    "1 / 8",
    "Stage 2 · Belief · Lesson 1 of 8",
    "Title",
    "Ask a teacher",
    "A line.",
    "Previous: X",
]
FRAME += ["Today", "Path", "Prayer", "Words", "Heart"]
LESSON = ["Stage 2 · Belief · Lesson 1 of 8", "Title", "A line."]


def entry(**fields: object) -> AllowlistEntry:
    base: dict[str, object] = {
        "lessonId": "2.1",
        "kind": "removed",
        "prototype": ["Ask a teacher"],
        "reason": "H-15",
        "reviewRecord": "content/reviews/2.1.yaml",
    }
    base.update(fields)
    return AllowlistEntry.model_validate(base)


def test_frame_chrome_is_removed() -> None:
    assert lesson_lines(FRAME) == ["Stage 2 · Belief · Lesson 1 of 8", "Title", "Ask a teacher", "A line."]


def test_a_changed_word_fails() -> None:
    result = check_lesson("2.1", FRAME, ["Stage 2 · Belief · Lesson 1 of 8", "Title", "A lime."], [entry()])
    assert not result.ok and "differs at character" in result.message


def test_an_allowlisted_removal_passes_and_without_it_fails() -> None:
    assert check_lesson("2.1", FRAME, LESSON, [entry()]).ok
    assert not check_lesson("2.1", FRAME, LESSON, []).ok


def test_replaced_and_relocated_entries() -> None:
    replaced = entry(kind="replaced", prototype=["Title"], content=["New title"])
    moved = entry(kind="relocated", prototype=["Ask a teacher"], content=["Ask a teacher"])
    lesson = ["Stage 2 · Belief · Lesson 1 of 8", "New title", "A line.", "Ask a teacher"]
    assert check_lesson("2.1", FRAME, lesson, [replaced, moved]).ok


def test_stale_allowlist_entries_fail() -> None:
    proto, content, problems = apply_allowlist(["a"], ["b"], [entry(prototype=["zzz"])])
    assert problems and proto == ["a"]
    _, _, problems = apply_allowlist(["a"], ["b"], [entry(kind="relocated", prototype=["a"], content=["zzz"])])
    assert problems


def test_allowlist_entries_need_a_review_record_reference() -> None:
    with pytest.raises(ValidationError, match="reviewRecord"):
        AllowlistEntry.model_validate({"lessonId": "2.1", "kind": "removed", "prototype": ["x"], "reason": "r"})


def test_allowlist_reference_to_a_missing_record_fails(tmp_path: Path) -> None:
    root = _copy_repo(tmp_path)
    allowlist = root / "content" / "parity-allowlist.yaml"
    data = yaml.safe_load(allowlist.read_text(encoding="utf-8"))
    data["entries"][0]["reviewRecord"] = "content/reviews/none.yaml"
    allowlist.write_text(yaml.safe_dump(data, allow_unicode=True), encoding="utf-8")
    from build_content.checks import ct11_parity

    result = ct11_parity(load_content(root))
    assert not result.ok and any("missing ReviewRecord" in p for p in result.problems)


def _copy_repo(tmp_path: Path) -> Path:
    root = tmp_path / "repo"
    shutil.copytree(REPO / "content", root / "content", ignore=shutil.ignore_patterns("build"))
    shutil.copytree(REPO / "prototype" / "txt", root / "prototype" / "txt")
    return root


def test_pack_is_deterministic() -> None:
    first, manifest = pack.pack_bytes(load_content(REPO))
    second, again = pack.pack_bytes(load_content(REPO))
    assert first == second and manifest == again
    assert manifest.sha256 == pack.sha256(first)
    assert manifest.lesson_count == 49
    data = json.loads(first)
    assert len(data["lessons"]) == 49 and all(lesson["review"]["status"] == "pending" for lesson in data["lessons"])


def test_build_writes_the_pack_and_copies_only_into_an_existing_app_folder(tmp_path: Path) -> None:
    root = _copy_repo(tmp_path)
    assert "nothing copied" in pack.build(root)
    built = pack.read_built(root)
    assert built is not None and built[1].sha256 == pack.sha256(built[0])
    (root / pack.APP_RESOURCES).mkdir(parents=True)
    assert "copied" in pack.build(root)
    assert (root / pack.APP_RESOURCES / pack.PACK).read_bytes() == built[0]


def test_ct12_fails_when_the_built_manifest_is_tampered_with(tmp_path: Path) -> None:
    root = _copy_repo(tmp_path)
    pack.build(root)
    (root / "content" / "build" / pack.PACK).write_bytes(b"{}")
    from build_content.checks import ct12_manifest

    assert not ct12_manifest(load_content(root)).ok


def test_pack_needs_every_file(tmp_path: Path) -> None:
    root = _copy_repo(tmp_path)
    (root / "content" / "heart.yaml").unlink()
    with pytest.raises(ValueError, match="heart.yaml"):
        pack.pack_bytes(load_content(root))


def test_review_packet_lists_arabic_and_rulings() -> None:
    packet = pack.review_packet(REPO, "3.3")
    assert "Review packet · lesson 3.3" in packet and "ruling:" in packet and "phrase" in packet
    assert pack.review_packet(REPO, "9.9") == "no lesson 9.9"


def test_review_records_are_pending_and_current() -> None:
    content = load_content(REPO)
    assert set(content.reviews) == set(content.lessons)
    for lesson_id, record in content.reviews.items():
        assert record.status == "pending" and record.reviewed_by == []
        assert record.content_hash == content.lesson_hashes[lesson_id]
        assert record.sources or "No Content Spec §6.1 source row matched" in (record.notes or ""), lesson_id


def test_create_missing_never_overwrites(tmp_path: Path) -> None:
    root = _copy_repo(tmp_path)
    assert reviews.create_missing(root) == []
    (root / "content" / "reviews" / "2.1.yaml").unlink()
    assert reviews.create_missing(root) == ["2.1"]
    sources, refs = reviews.sources_for(load_content(root).lessons["3.3"])
    assert reviews.DUA in sources and "Sahih Muslim 234" in refs


def test_cli_commands(tmp_path: Path, capsys: pytest.CaptureFixture[str]) -> None:
    root = _copy_repo(tmp_path)
    assert cli.main(["schema", "--root", str(root)]) == 0
    assert (root / "content" / "content-schema.json").read_text(encoding="utf-8") == (
        REPO / "content" / "content-schema.json"
    ).read_text(encoding="utf-8")
    assert cli.main(["check", "--root", str(root)]) == 0
    assert cli.main(["build", "--root", str(root), "--review-packet", "2.1"]) == 0
    assert cli.main(["reviews", "--root", str(root)]) == 0
    out = capsys.readouterr().out
    assert "content check: PASS" in out and "Review packet · lesson 2.1" in out
    (root / "content" / "reviews" / "2.1.yaml").unlink()
    assert cli.main(["build", "--root", str(root)]) == 1
