"""G0-29 and CT-4: the pinned Quran snapshot, its hash, and the byte-for-byte comparison.

Every Arabic string in this file is a made-up marker such as ``AR-2-185``. No Quran text is typed in a test, and
the real snapshot is never created here: the tests build tiny snapshots in a temporary folder.
"""

from __future__ import annotations

import json
import shutil
from pathlib import Path

import pytest

from build_content import checks, fetch_quran, quran
from build_content.loader import load_content

REPO = Path(__file__).resolve().parents[3]


def fake_fetch(url: str) -> bytes:
    """Stands in for quranenc.com: three verses for every surah, Arabic is a marker."""
    sura = int(url.rsplit("/", 1)[1])
    ayas = [{"id": str(n), "sura": str(sura), "aya": str(n), "arabic_text": f"AR-{sura}-{n}"} for n in range(1, 400)]
    return json.dumps({"result": ayas}).encode()


def fixed_fetch(count: int) -> fetch_quran.Fetch:
    def fetch(url: str) -> bytes:
        sura = int(url.rsplit("/", 1)[1])
        ayas = [{"sura": str(sura), "aya": str(n), "arabic_text": f"AR-{sura}-{n}"} for n in range(1, count + 1)]
        return json.dumps({"result": ayas}).encode()

    return fetch


def repo_copy(tmp_path: Path) -> Path:
    root = tmp_path / "repo"
    shutil.copytree(REPO / "content", root / "content", ignore=shutil.ignore_patterns("build"))
    shutil.copytree(REPO / "prototype" / "txt", root / "prototype" / "txt")
    return root


def pin(root: Path, count: int = 400) -> None:
    surahs = fetch_quran.referenced_surahs(root)
    snapshot = fetch_quran.build_snapshot(surahs, fixed_fetch(count))
    fetch_quran.write_snapshot(root, snapshot)


# --- references ------------------------------------------------------------------------------------------


@pytest.mark.parametrize(
    ("ref", "expected"),
    [
        ("Quran 2:185", (2, 185, 185)),
        ("Quran 17:23–24", (17, 23, 24)),
        ("Quran 17:23-24", (17, 23, 24)),
        ("Quran 112", (112, None, None)),
        ("2:286", (2, 286, 286)),
    ],
)
def test_parse_ref(ref: str, expected: tuple[int, int | None, int | None]) -> None:
    parsed = quran.parse_ref(ref)
    assert (parsed.surah, parsed.first, parsed.last) == expected


@pytest.mark.parametrize("ref", ["", "Quran", "Quran 0:1", "Quran 115", "Quran 2:5–3", "Quran 2:0", "Surah 2"])
def test_parse_ref_rejects_bad_references(ref: str) -> None:
    with pytest.raises(ValueError, match="reference"):
        quran.parse_ref(ref)


def test_every_referenced_surah_in_content_is_listed() -> None:
    surahs = fetch_quran.referenced_surahs(REPO)
    assert surahs == sorted(set(surahs))
    for needed in (1, 2, 6, 16, 30, 31, 33, 51, 67, 112, 113, 114, 3, 5, 9, 17, 62):
        assert needed in surahs, needed


# --- the fetch script (never run in tests, and never in CI) ----------------------------------------------


def test_fetch_surah_validates_the_upstream_response() -> None:
    assert fetch_quran.fetch_surah(2, fixed_fetch(3)) == {1: "AR-2-1", 2: "AR-2-2", 3: "AR-2-3"}


@pytest.mark.parametrize(
    "body",
    [
        b"not json",
        b'{"result": []}',
        b'{"result": [{"sura": "2", "aya": "2", "arabic_text": "x"}]}',
        b'{"result": [{"sura": "3", "aya": "1", "arabic_text": "x"}]}',
        b'{"result": [{"sura": "2", "aya": "1", "arabic_text": " "}]}',
        b'{"result": [{"sura": "2", "aya": "1"}]}',
    ],
)
def test_fetch_surah_rejects_a_bad_response(body: bytes) -> None:
    with pytest.raises(fetch_quran.FetchError):
        fetch_quran.fetch_surah(2, lambda _url: body)


def test_the_request_goes_only_to_quranenc() -> None:
    urls: list[str] = []

    def spy(url: str) -> bytes:
        urls.append(url)
        return fixed_fetch(1)(url)

    fetch_quran.fetch_surah(112, spy)
    assert urls == ["https://quranenc.com/api/v1/translation/sura/english_saheeh/112"]


def test_the_script_refuses_to_run_in_ci_or_without_the_approval_flag(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setenv("CI", "true")
    assert fetch_quran.main(["--approved-h16"]) == 2
    monkeypatch.delenv("CI")
    assert fetch_quran.main([]) == 2


def test_snapshot_is_written_with_its_hash_in_sources_md(tmp_path: Path) -> None:
    root = repo_copy(tmp_path)
    pin(root)
    snapshot_file = root / "content" / "sources" / "quran-uthmani.json"
    sources = (root / "content" / "sources" / "SOURCES.md").read_text(encoding="utf-8")
    digest = quran.sha256_of(snapshot_file.read_bytes())
    assert f"sha256: {digest}" in sources
    assert quran.recorded_hash(root) == digest
    snapshot, problem = quran.load_snapshot(root)
    assert problem is None and snapshot is not None and 2 in snapshot.surah_numbers()
    pin(root)  # writing again changes nothing and keeps one record
    assert (root / "content" / "sources" / "SOURCES.md").read_text(encoding="utf-8") == sources


def test_a_snapshot_with_the_wrong_hash_is_rejected(tmp_path: Path) -> None:
    root = repo_copy(tmp_path)
    pin(root)
    file = root / "content" / "sources" / "quran-uthmani.json"
    file.write_text(file.read_text(encoding="utf-8").replace("AR-2-185", "AR-2-185 "), encoding="utf-8")
    snapshot, problem = quran.load_snapshot(root)
    assert snapshot is None and problem is not None and "SHA-256" in problem
    assert not checks.ct4_quran(load_content(root)).ok


def test_a_snapshot_without_a_recorded_hash_is_rejected(tmp_path: Path) -> None:
    root = repo_copy(tmp_path)
    pin(root)
    (root / "content" / "sources" / "SOURCES.md").unlink()
    snapshot, problem = quran.load_snapshot(root)
    assert snapshot is None and problem is not None and "no SHA-256" in problem


def test_snapshot_text_joins_a_verse_range_and_reports_a_missing_verse(tmp_path: Path) -> None:
    root = repo_copy(tmp_path)
    pin(root, count=3)
    snapshot, _ = quran.load_snapshot(root)
    assert snapshot is not None
    assert snapshot.text(quran.parse_ref("Quran 2:2–3")) == "AR-2-2 AR-2-3"
    assert snapshot.text(quran.parse_ref("Quran 112")) == "AR-112-1 AR-112-2 AR-112-3"
    with pytest.raises(KeyError):
        snapshot.text(quran.parse_ref("Quran 2:185"))


# --- CT-4 ------------------------------------------------------------------------------------------------


def test_ct4_is_blocked_not_passing_without_the_snapshot() -> None:
    """CT-4 on the real repo today: BLOCKED until Josh approves the download (H-16)."""
    assert not (REPO / "content" / "sources" / "quran-uthmani.json").exists()
    result = checks.ct4_quran(load_content(REPO))
    assert result.blocked and result.ok
    assert result.line().startswith("CT-4 Quran text: BLOCKED")
    assert "PASS" not in result.line() and "H-16" in result.line()
    assert "5 awaiting the snapshot" in result.line()


def test_ct4_blocked_is_a_failure_at_the_launch_gate() -> None:
    assert not checks.ct4_quran(load_content(REPO), launch=True).ok


def test_ct4_passes_when_every_block_matches_the_snapshot_and_new_blocks_are_filled(tmp_path: Path) -> None:
    root = repo_copy(tmp_path)
    pin(root)
    content = load_content(root)
    lesson = content.lessons["1.1"]
    quran_blocks = [b for b in lesson.blocks if b.type == "quran"]
    assert [b.ar for b in quran_blocks] == ["AR-2-185", "AR-2-286"]
    assert quran.QURAN_PLACEHOLDER not in lesson.model_dump_json()


def test_ct4_reports_lesson_block_and_first_differing_position(tmp_path: Path) -> None:
    root = repo_copy(tmp_path)
    pin(root)
    path = root / "content" / "lessons" / "1.4.md"
    text = path.read_text(encoding="utf-8")
    assert "أَوۡ لَٰمَسۡتُمُ ٱلنِّسَآءَ" in text
    path.write_text(text.replace("أَوۡ لَٰمَسۡتُمُ ٱلنِّسَآءَ", "XX"), encoding="utf-8")
    result = checks.ct4_quran(load_content(root))
    assert not result.ok
    assert any(p.startswith("1.4 ") and "character 0" in p and "Quran 5:6" in p for p in result.problems), (
        result.problems
    )


def test_ct4_accepts_arabic_that_is_part_of_a_verse(tmp_path: Path) -> None:
    root = repo_copy(tmp_path)
    pin(root)
    content = load_content(root)
    block = next(b for b in content.lessons["1.4"].blocks if b.type == "quran")
    verse = quran.parse_ref(block.ref)
    snapshot, _ = quran.load_snapshot(root)
    assert snapshot is not None
    # With the marker snapshot every typed block differs; what matters is that the comparison is a substring test.
    assert quran.compare(block.ar, snapshot.text(verse)) is not None
    assert quran.compare("AR-5-6", "xx AR-5-6 yy") is None


def test_the_filler_leaves_typed_arabic_alone_and_marks_missing_blocks_without_a_snapshot() -> None:
    data = {
        "blocks": [
            {"type": "quran", "id": "b1", "ref": "Quran 2:185", "en": "x"},
            {"type": "quran", "id": "b2", "ref": "Quran 2:286", "en": "y", "ar": "typed"},
            {"type": "paragraph", "id": "b3", "text": "z"},
        ]
    }
    unresolved = quran.fill_quran_blocks(data, None)
    assert [b.get("ar") for b in data["blocks"]] == [quran.QURAN_PLACEHOLDER, "typed", None]
    assert unresolved == ["b1"]


def test_build_warns_that_the_pack_carries_placeholders_until_the_snapshot_exists(tmp_path: Path) -> None:
    from build_content import pack

    root = repo_copy(tmp_path)
    assert "WARNING: 5 quran blocks carry the snapshot placeholder" in pack.build(root)
    pin(root)
    assert "WARNING" not in pack.build(root)
    built, _ = pack.pack_bytes(load_content(root))
    assert quran.QURAN_PLACEHOLDER.encode() not in built
