"""G0-10: the content schema (PRD §5.1, Content Spec §2.2)."""

from pathlib import Path
from typing import Any

import pytest
import yaml
from pydantic import TypeAdapter, ValidationError

from build_content import schema
from build_content.lessonfile import LessonFileError, dumps, loads, parse_lesson
from build_content.schema import Block, LessonFields, ReviewRecord

FIXTURES = Path(__file__).parent / "fixtures" / "schema"
REPO = Path(__file__).resolve().parents[3]
BLOCKS = TypeAdapter(Block)
VALID_BLOCKS = yaml.safe_load((FIXTURES / "valid-blocks.yaml").read_text(encoding="utf-8"))
HASH = "sha256:" + "0" * 64


def lesson(**overrides: Any) -> dict[str, Any]:
    base: dict[str, Any] = {
        "id": "2.1",
        "stageId": "2",
        "order": 1,
        "slug": "the-testimony-of-faith",
        "title": "The testimony of faith",
        "minutes": 6,
        "essential": True,
        "template": "article",
        "blocks": [],
        "followsSchool": "all",
    }
    base.update(overrides)
    return base


def test_every_prd_block_type_has_a_valid_fixture() -> None:
    prd_types = {
        "heading", "paragraph", "list", "phrase", "quran", "quote", "steps", "checklist", "table",
        "schoolDiff", "callout", "imams", "nisab", "zakatCalculator", "recipients", "link",
    }  # fmt: skip
    assert prd_types <= {b["type"] for b in VALID_BLOCKS}


@pytest.mark.parametrize("block", VALID_BLOCKS, ids=lambda b: f"{b['type']}-{b['id']}")
def test_valid_block_fixtures_pass(block: dict[str, Any]) -> None:
    assert BLOCKS.validate_python(block).type == block["type"]


def _names(model: type[schema.Model]) -> set[str]:
    return {field.alias or name for name, field in model.model_fields.items()}


def test_prd_field_names_are_present() -> None:
    lesson_fields = _names(schema.Lesson)
    for name in [
        "id",
        "stageId",
        "order",
        "slug",
        "title",
        "pathTitle",
        "minutes",
        "essential",
        "template",
        "intro",
        "blocks",
        "keyPoints",
        "wordIds",
        "reflect",
        "checkInId",
        "next",
        "followsSchool",
        "review",
        "contentVersion",
    ]:
        assert name in lesson_fields, name
    assert {"id", "num", "dimLabel", "title", "about", "dimension", "lessonIds"} <= _names(schema.Stage)
    assert {"n", "title", "count", "tag", "body", "posture", "phrase", "note"} <= _names(schema.Step)
    assert {"id", "translit", "en", "ar", "definition", "set"} <= _names(schema.Word)
    assert {"n", "translit", "ar", "en", "meaning"} <= _names(schema.DivineName)
    assert {"id", "lessonId", "questions", "passMessage", "next"} <= _names(schema.CheckIn)
    assert {"sources", "reviewedBy", "reviewedAt", "notes", "status", "contentHash"} <= _names(schema.ReviewRecord)
    assert {"version", "sha256", "schemaVersion", "lessonCount", "minAppVersion"} <= _names(schema.Manifest)


INVALID: list[tuple[str, dict[str, Any], str]] = [
    ("title over 48", lesson(title="x" * 49), "at most 48"),
    ("two key points", lesson(keyPoints=["One point.", "Two points."]), "expected 3 to 5"),
    ("six key points", lesson(keyPoints=["P."] * 6), "expected 3 to 5"),
    ("lesson in wrong stage", lesson(stageId="3"), "not in stage"),
    ("order mismatch", lesson(order=2), "has order"),
    ("unknown field", lesson(colour="red"), "Extra inputs"),
    ("bad school", lesson(followsSchool="zahiri"), "followsSchool"),
    (
        "duplicate block ids",
        lesson(blocks=[{"type": "imams", "id": "b1"}, {"type": "nisab", "id": "b1"}]),
        "unique",
    ),
    (
        "chips differ from words",
        lesson(wordIds=["iman"], wordChips=[{"wordId": "allah", "label": "Allah · God"}]),
        "wordChips",
    ),
]


@pytest.mark.parametrize(("name", "data", "message"), INVALID, ids=[i[0] for i in INVALID])
def test_invalid_lessons_fail_with_a_clear_message(name: str, data: dict[str, Any], message: str) -> None:
    with pytest.raises(ValidationError, match=message):
        LessonFields.model_validate(data)


INVALID_BLOCKS: list[tuple[str, dict[str, Any], str]] = [
    ("unknown type", {"type": "video", "id": "b1"}, "does not match any of the expected tags"),
    ("empty paragraph", {"type": "paragraph", "id": "b1", "text": ""}, "at least 1 character"),
    ("heading level 4", {"type": "heading", "id": "b1", "level": 4, "text": "x"}, "less than or equal to 3"),
    ("ragged table", {"type": "table", "id": "b1", "columns": ["a", "b"], "rows": [["1"]]}, "expected 2"),
    (
        "five school rows",
        {"type": "schoolDiff", "id": "b1", "topic": "t", "rows": [{"schools": ["hanafi"], "text": "x"}] * 5},
        "at most 4",
    ),
    (
        "bad school id",
        {"type": "schoolDiff", "id": "b1", "topic": "t", "rows": [{"schools": ["x"], "text": "y"}]},
        "schools",
    ),
    (
        "steps out of order",
        {
            "type": "steps",
            "id": "b1",
            "steps": [{"n": 1, "title": "a", "body": ""}, {"n": 3, "title": "b", "body": ""}],
        },
        "consecutively",
    ),
    ("bad tone", {"type": "callout", "id": "b1", "tone": "warning", "text": "x"}, "tone"),
]


@pytest.mark.parametrize(("name", "data", "message"), INVALID_BLOCKS, ids=[i[0] for i in INVALID_BLOCKS])
def test_invalid_blocks_fail(name: str, data: dict[str, Any], message: str) -> None:
    with pytest.raises(ValidationError, match=message):
        BLOCKS.validate_python(data)


def test_review_record_rules() -> None:
    pending = ReviewRecord.model_validate(
        dict(lessonId="2.1", contentHash=HASH, status="pending", sources=[], reviewedBy=[])
    )
    assert pending.status == "pending"
    with pytest.raises(ValidationError, match="needs reviewedBy"):
        ReviewRecord.model_validate(
            dict(lessonId="2.1", contentHash=HASH, status="approved", sources=[], reviewedBy=[])
        )
    with pytest.raises(ValidationError, match="no reviewers"):
        ReviewRecord.model_validate(
            dict(lessonId="2.1", contentHash=HASH, status="pending", sources=[], reviewedBy=["Josh"])
        )
    with pytest.raises(ValidationError, match="pattern"):
        ReviewRecord.model_validate(
            dict(lessonId="2.1", contentHash="md5:x", status="pending", sources=[], reviewedBy=[])
        )


def test_stage_lessons_must_be_in_order() -> None:
    fields = {"id": "1", "num": 1, "dimLabel": "d", "title": "t", "kicker": "k", "about": "a", "dimension": None}
    schema.Stage.model_validate({**fields, "lessonIds": ["1.1", "1.2"]})
    with pytest.raises(ValidationError, match="expected 1.2"):
        schema.Stage.model_validate({**fields, "lessonIds": ["1.1", "1.3"]})


def test_json_schema_is_deterministic_and_matches_the_committed_file() -> None:
    first = schema.json_schema_text()
    assert first == schema.json_schema_text()
    committed = REPO / "content" / "content-schema.json"
    assert committed.read_text(encoding="utf-8") == first, "run `make content-schema` and commit the result"


# --- lesson file format ---------------------------------------------------------------------------------


def test_lesson_file_fixture_parses() -> None:
    data = loads((FIXTURES / "lesson.md").read_text(encoding="utf-8"))
    assert data["stageId"] == "9"
    assert data["wordIds"] == ["shahadah"]
    assert [b["type"] for b in data["blocks"]] == ["heading", "paragraph", "quran"]
    assert [b["id"] for b in data["blocks"]] == ["b1", "b2", "b3"]
    assert len(data["keyPoints"]) == 3


def test_lesson_file_round_trips_every_block_type() -> None:
    blocks = [dict(b, id="") for b in VALID_BLOCKS]
    data = lesson(blocks=blocks, intro="Intro.", reflect="Why?", keyPoints=["a b", "c d", "e f"])
    data["blocks"] = [dict(b, id=f"b{i}") for i, b in enumerate(blocks, start=1)]
    data["blocks"].append({"type": "paragraph", "id": f"b{len(blocks) + 1}", "text": "- not a list\nsecond line"})
    data["blocks"].append({"type": "paragraph", "id": f"b{len(blocks) + 2}", "text": "## not a heading"})
    data["blocks"].append({"type": "list", "id": f"b{len(blocks) + 3}", "style": "bullet", "items": ["a", "b"]})
    data["blocks"].append({"type": "phrase", "id": f"b{len(blocks) + 4}", "ar": "ا", "translit": "a\nb", "en": "c"})
    model = LessonFields.model_validate(data)
    text = dumps(model.model_dump(exclude_none=True))
    assert parse_lesson(text) == model
    assert dumps(parse_lesson(text).model_dump(exclude_none=True)) == text


@pytest.mark.parametrize(
    ("text", "message"),
    [
        ("no front matter", "must start"),
        ("---\nid: x\n", "not closed"),
        ("---\n- a\n---\n", "mapping"),
        ("---\ncolour: red\n---\n", "unknown front matter"),
        ("---\nid: x\n---\n:::steps\nsteps: []\n", "not closed"),
        ("---\nid: x\n---\n:::steps\n- a\n:::\n", "YAML mapping"),
    ],
)
def test_lesson_file_errors(text: str, message: str) -> None:
    with pytest.raises(LessonFileError, match=message):
        loads(text)


STRUCTURE_TABLE = {
    "type": "table",
    "id": "b1",
    "columns": ["Prayer", "Units", "First two", "Sittings"],
    "rows": [["Fajr", "2", "Aloud", "Final sitting after unit 2"]],
}


def test_a_prayer_reference_lesson_carries_the_structure_table() -> None:
    """H-61 (a): the `prayerReference` template (PRD §6.9) is the lesson drawn around the prayer structure table."""
    fields = LessonFields.model_validate(lesson(template="prayerReference", blocks=[STRUCTURE_TABLE]))
    assert fields.template == "prayerReference"


def test_a_prayer_reference_lesson_without_the_structure_table_is_refused() -> None:
    three_columns = {**STRUCTURE_TABLE, "columns": ["Prayer", "Units", "Sittings"], "rows": [["Fajr", "2", "One"]]}
    with pytest.raises(ValidationError, match="prayerReference"):
        LessonFields.model_validate(lesson(template="prayerReference", blocks=[three_columns]))
