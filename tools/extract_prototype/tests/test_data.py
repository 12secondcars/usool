"""G0-28: counts and verbatim checks for the inline data, and the committed outputs match a fresh run."""

from __future__ import annotations

import re
import shutil
from pathlib import Path

import pytest
import yaml

from build_content.cli import main as build_content_main
from build_content.framemap import ALL_FRAMES
from extract_prototype import data
from extract_prototype.dom import Frame, load
from extract_prototype.plaintext import to_text
from extract_prototype.run import main

REPO = Path(__file__).resolve().parents[3]
PROTOTYPE = REPO / "prototype"


def frame(name: str) -> Frame:
    return load(PROTOTYPE / f"{name}.dc.html")


def test_words_58_in_three_sets() -> None:
    words = data.words(frame("Words"))
    sets = [w["set"] for w in words]
    assert (len(words), sets.count("iman"), sets.count("islam"), sets.count("ihsan")) == (58, 16, 25, 17)
    assert len({w["id"] for w in words}) == 58
    shahadah = next(w for w in words if w["id"] == "shahadah")
    assert (
        shahadah["en"] == "The testimony of faith"
        and shahadah["ar"].encode() in (PROTOTYPE / "Words.dc.html").read_bytes()
    )


def test_word_ids() -> None:
    assert data.word_id("Duʿaʾ") == "dua"
    assert data.word_id("Mala'ikah") == "malaikah"
    assert data.word_id("Ijmaʿ") == "ijma"


def test_99_names_in_order() -> None:
    names = data.names([frame("Names"), frame("NamesMore")])
    assert [n["n"] for n in names["names"]] == list(range(1, 100))
    assert names["source"].startswith("Names, translations and meanings: islamicapi.com")


def test_tour_three_profiles_eight_stops_with_the_09_changes() -> None:
    tour, changes = data.tour(frame("TourBody"))
    assert len(tour["profiles"]) == 3 and len(tour["stops"]) == 8
    stops = {s["key"]: s for s in tour["stops"]}
    assert stops["path"]["body"] == data.TOUR_PATH_BODY
    assert stops["circle"]["tips"] == ["Find Friday prayer and new Muslim circles near you"]
    assert stops["finish"]["tips"][-1] == data.TOUR_SETTINGS_TIP
    assert not any("Ask a teacher" in t or "mentor" in t for s in tour["stops"] for t in s["tips"])
    assert stops["intro"]["kicker"] == "{profile.introKicker}"
    assert len(changes) == 5


def test_heart_4_7_7() -> None:
    heart = data.heart(frame("Heart"))
    assert (len(heart["states"]), len(heart["vices"]["items"]), len(heart["virtues"]["items"])) == (4, 7, 7)
    assert heart["vices"]["items"][1] == {
        "name": "Resentful envy",
        "gloss": "hasad",
        "text": heart["vices"]["items"][1]["text"],
        "remedy": heart["vices"]["items"][1]["remedy"],
    }


def test_schools_compared_two_parts() -> None:
    compared = data.schools_compared([frame("SchoolsCompare"), frame("SchoolsCompare2")])
    assert [p["part"] for p in compared["parts"]] == [1, 2]
    first = compared["parts"][0]["groups"][0]["issues"][0]
    assert first["topic"] == "What wudu requires" and first["rows"][0]["schools"] == ["hanafi"]


def test_quiz_is_the_prototype_check_in() -> None:
    quiz = data.quiz(frame("Quiz"))
    assert [q["answer"] for q in quiz["questions"]] == [2, 1, 1]
    assert quiz["next"] == {"lessonId": "3.3", "label": "Start the wudu guide"}


def test_toronto_fixture_is_test_data_only() -> None:
    fixture = data.toronto_fixture(frame("Home"), frame("Times"), frame("Zakat"))
    assert fixture["note"].startswith("Test fixture only")
    assert [p["time"] for p in fixture["prayerTimes"]["prayers"]] == [
        "6:04 AM",
        "12:06 PM",
        "2:24 PM",
        "4:43 PM",
        "6:08 PM",
    ]
    assert fixture["nisab"]["gold"] == 14223.36


@pytest.mark.parametrize("name", ALL_FRAMES)
def test_committed_txt_matches_the_generator(name: str) -> None:
    assert (PROTOTYPE / "txt" / f"{name}.txt").read_text(encoding="utf-8") == to_text(frame(name))


def assert_same_allowlist_entries(fresh: str, committed: str) -> None:
    def split(text: str) -> tuple[str, list[str]]:
        head, *entries = re.split(r"(?m)^(?=- lessonId: )", text)
        return head, entries

    fresh_head, fresh_entries = split(fresh)
    committed_head, committed_entries = split(committed)
    assert fresh_head == committed_head
    assert sorted(fresh_entries) == sorted(committed_entries)

    def per_lesson(entries: list[str]) -> dict[str, list[str]]:
        grouped: dict[str, list[str]] = {}
        for entry in entries:
            grouped.setdefault(entry.split("\n", 1)[0], []).append(entry)
        return grouped

    assert per_lesson(fresh_entries) == per_lesson(committed_entries)


def test_a_fresh_run_reproduces_the_committed_content(tmp_path: Path) -> None:
    """A fresh extraction plus the scripted G1 steps (spec import, Quran snapshot, check-in links) is byte-identical
    to the committed content. Nothing is skipped except the review records (their timestamps and stamps are not
    content), the build output and the exported schema."""
    root = tmp_path / "repo"
    shutil.copytree(PROTOTYPE, root / "prototype", ignore=shutil.ignore_patterns("txt"))
    assert main(["--root", str(root)]) == 0
    # Inputs of the scripted steps, copied from the repo (no network): the reviewed spec and the pinned snapshot.
    (root / "docs").mkdir()
    shutil.copy(REPO / "docs" / "09-content-spec.md", root / "docs" / "09-content-spec.md")
    (root / "content" / "sources").mkdir(parents=True, exist_ok=True)
    for name in ("quran-uthmani.json", "SOURCES.md"):
        shutil.copy(REPO / "content" / "sources" / name, root / "content" / "sources" / name)
    for step in (["import-spec"], ["reviews"], ["quran-snapshot"], ["link-check-ins"]):
        assert build_content_main([*step, "--root", str(root)]) == 0, step
    for path in sorted((REPO / "content").rglob("*")):
        rel = path.relative_to(REPO / "content")
        if path.is_dir() or rel.parts[0] in ("reviews", "build") or rel.name == "content-schema.json":
            continue
        if rel.as_posix() == "parity-allowlist.yaml":
            # The one file that is not byte-identical: the committed file has the lesson 3.7 button entry last
            # (appended by an earlier run of link-check-ins); a fresh run puts it in check-in order. The entries
            # are still compared byte for byte, and in order within each lesson (the order CT-11 applies them).
            assert_same_allowlist_entries((root / "content" / rel).read_text("utf-8"), path.read_text("utf-8"))
            continue
        assert (root / "content" / rel).read_bytes() == path.read_bytes(), rel
    for name in ALL_FRAMES:
        assert (root / "prototype" / "txt" / f"{name}.txt").read_bytes() == (
            PROTOTYPE / "txt" / f"{name}.txt"
        ).read_bytes()
    allowlist = yaml.safe_load((REPO / "content" / "parity-allowlist.yaml").read_text(encoding="utf-8"))
    assert all(e["reviewRecord"].startswith("content/reviews/") for e in allowlist["entries"])
