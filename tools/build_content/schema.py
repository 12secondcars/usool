"""Usool content schema (PRD §5.1, Content Spec §2.2), as Pydantic v2 models.

This module is the single definition of the content contract. ``python -m build_content schema`` exports it
to ``content/content-schema.json``; the Swift ``Codable`` mirror in UsoolContent (G0-11) follows it.

Field names match PRD §5.1. Additions beyond the PRD sketch are marked ``# ext:`` and listed in
``SCHEMA_EXTENSIONS`` so the Codable mirror and the PRD can be brought in line.
"""

from __future__ import annotations

import json
import re
from typing import Annotated, Any, Literal

from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator
from pydantic.alias_generators import to_camel

SCHEMA_VERSION = "1.0.0"

SCHEMA_EXTENSIONS = (
    "Stage.kicker: the stage label used in lesson kickers (e.g. 'Ihsan · The heart')",
    "Stage.dimension may be null where the prototype gives no Islam/Iman/Ihsan mapping",
    "Lesson.wordChips: the chip labels shown under 'Words from this lesson' ({wordId, label})",
    "Lesson.nextLabel/next: next.lessonId may be null ('back to the path')",
    "Block heading.kicker: small label above a heading",
    "Block list.style 'numbered'; list.title",
    "Block phrase.title, phrase.translit/en may hold line breaks",
    "Block quran.title, quran.subtitle, quran.intro",
    "Block table.title",
    "Block steps.title; Step.label (e.g. 'Step 1 of 12 · Standing'), Step.phrases (more than one), Step.notes",
    "Block schoolDiff.title (the card's heading on its first topic)",
    "Block callout.title",
    "Block terms: {title?, items: [{term, ar?, gloss?, text?}]} for labelled cards and definition lists",
)

# --- enums -----------------------------------------------------------------------------------------------

SchoolId = Literal["hanafi", "maliki", "shafii", "hanbali"]
StartPoint = Literal["new", "months", "refresh"]
Dimension = Literal["islam", "iman", "ihsan"]
Template = Literal["article", "guide", "prayerSteps", "prayerReference", "prayerTimes", "zakat", "schools"]
# The prayer structure table's columns (prayer, units, first two, sittings): a `prayerReference` lesson has one.
STRUCTURE_TABLE_COLUMNS = 4
ListStyle = Literal["bullet", "check", "numbered"]
CalloutTone = Literal["note", "aid"]
StepTag = Literal["essential", "recommended"]
Posture = Literal["standing", "bowing", "prostration", "sitting"]
ReviewStatus = Literal["pending", "approved"]
FollowsSchool = Literal["hanafi", "maliki", "shafii", "hanbali", "all"]

ALL_SCHOOLS: tuple[SchoolId, ...] = ("hanafi", "maliki", "shafii", "hanbali")

# Structural rules live in the models. Word-count rules (reflect <= 25 words, key point <= 20, paragraph <= 80)
# are style rules checked by CT-8, because several prototype texts exceed them and extraction can't reword.
TITLE_MAX = 48
KEY_POINTS_MIN, KEY_POINTS_MAX = 3, 5
KEY_POINT_MAX_WORDS = 20
REFLECT_MAX_WORDS = 25
PARAGRAPH_MAX_WORDS = 80

_LESSON_ID = r"^[1-7]\.[0-9]{1,2}$"
_HASH = r"^sha256:[0-9a-f]{64}$"


def words(text: str) -> int:
    return len(text.split())


class Model(BaseModel):
    """Python attributes are snake_case; the JSON contract (PRD §5.1) is camelCase, through aliases.
    Dumps use the camelCase names by default so files and the pack always carry the contract's names."""

    model_config = ConfigDict(extra="forbid", frozen=True, populate_by_name=True, alias_generator=to_camel)

    def model_dump(self, **kwargs: Any) -> dict[str, Any]:
        kwargs.setdefault("by_alias", True)
        return super().model_dump(**kwargs)

    def model_dump_json(self, **kwargs: Any) -> str:
        kwargs.setdefault("by_alias", True)
        return super().model_dump_json(**kwargs)


NonEmpty = Annotated[str, Field(min_length=1)]

# --- blocks ----------------------------------------------------------------------------------------------


class Heading(Model):
    type: Literal["heading"] = "heading"
    id: NonEmpty
    level: int = Field(ge=1, le=3)
    text: NonEmpty
    kicker: str | None = None  # ext


class Paragraph(Model):
    """Inline **bold** and *italic* only (09 §2.1)."""

    type: Literal["paragraph"] = "paragraph"
    id: NonEmpty
    text: NonEmpty


class ListBlock(Model):
    type: Literal["list"] = "list"
    id: NonEmpty
    style: ListStyle
    items: list[NonEmpty] = Field(min_length=1)
    title: str | None = None  # ext


class Phrase(Model):
    """Arabic + transliteration + English. Used as a block and inside steps."""

    ar: NonEmpty
    translit: str
    en: str
    source: str | None = None
    api_ref: str | None = None
    title: str | None = None  # ext


class PhraseBlock(Phrase):
    type: Literal["phrase"] = "phrase"
    id: NonEmpty


class Quran(Model):
    type: Literal["quran"] = "quran"
    id: NonEmpty
    ref: NonEmpty
    ar: NonEmpty
    translit: str | None = None
    en: str
    title: str | None = None  # ext
    subtitle: str | None = None  # ext
    intro: str | None = None  # ext


class Quote(Model):
    type: Literal["quote"] = "quote"
    id: NonEmpty
    text: NonEmpty
    ref: str


class Step(Model):
    n: int = Field(ge=1)
    title: NonEmpty
    count: str | None = None
    tag: StepTag | None = None
    body: str
    posture: Posture | None = None
    phrase: Phrase | None = None
    note: str | None = None
    label: str | None = None  # ext
    phrases: list[Phrase] | None = None  # ext: phrases after the first
    notes: list[str] | None = None  # ext: notes after the first


class Steps(Model):
    type: Literal["steps"] = "steps"
    id: NonEmpty
    steps: list[Step] = Field(min_length=1)
    title: str | None = None  # ext

    @model_validator(mode="after")
    def _numbered_in_order(self) -> Steps:
        numbers = [s.n for s in self.steps]
        if numbers != list(range(numbers[0], numbers[0] + len(numbers))):
            raise ValueError(f"steps must be numbered consecutively, got {numbers}")
        return self


class Checklist(Model):
    type: Literal["checklist"] = "checklist"
    id: NonEmpty
    title: NonEmpty
    items: list[NonEmpty] = Field(min_length=1)


class Table(Model):
    type: Literal["table"] = "table"
    id: NonEmpty
    columns: list[str] = Field(min_length=1)
    rows: list[list[str]] = Field(min_length=1)
    note: str | None = None
    title: str | None = None  # ext

    @model_validator(mode="after")
    def _rectangular(self) -> Table:
        for i, row in enumerate(self.rows):
            if len(row) != len(self.columns):
                raise ValueError(f"table row {i + 1} has {len(row)} cells, expected {len(self.columns)}")
        return self


class SchoolDiffRow(Model):
    schools: list[SchoolId] = Field(min_length=1)
    text: NonEmpty


class SchoolDiff(Model):
    type: Literal["schoolDiff"] = "schoolDiff"
    id: NonEmpty
    topic: NonEmpty
    rows: list[SchoolDiffRow] = Field(min_length=1)
    title: str | None = None  # ext

    @model_validator(mode="after")
    def _structure(self) -> SchoolDiff:
        if len(self.rows) > 4:
            raise ValueError(f"schoolDiff '{self.topic}' has {len(self.rows)} rows; at most 4")
        return self


class Callout(Model):
    type: Literal["callout"] = "callout"
    id: NonEmpty
    tone: CalloutTone
    text: NonEmpty
    title: str | None = None  # ext


class Imams(Model):
    type: Literal["imams"] = "imams"
    id: NonEmpty


class Nisab(Model):
    type: Literal["nisab"] = "nisab"
    id: NonEmpty


class ZakatCalculator(Model):
    type: Literal["zakatCalculator"] = "zakatCalculator"
    id: NonEmpty


class Recipients(Model):
    type: Literal["recipients"] = "recipients"
    id: NonEmpty
    items: list[NonEmpty] = Field(min_length=1)
    title: str | None = None  # ext


class Link(Model):
    type: Literal["link"] = "link"
    id: NonEmpty
    label: NonEmpty
    to: NonEmpty


class Term(Model):
    term: NonEmpty
    ar: str | None = None
    gloss: str | None = None
    text: str | None = None


class Terms(Model):  # ext
    type: Literal["terms"] = "terms"
    id: NonEmpty
    items: list[Term] = Field(min_length=1)
    title: str | None = None
    numbered: bool = False


Block = Annotated[
    Heading
    | Paragraph
    | ListBlock
    | PhraseBlock
    | Quran
    | Quote
    | Steps
    | Checklist
    | Table
    | SchoolDiff
    | Callout
    | Imams
    | Nisab
    | ZakatCalculator
    | Recipients
    | Link
    | Terms,
    Field(discriminator="type"),
]

# --- lessons, stages, review -------------------------------------------------------------------------------


class NextLink(Model):
    lesson_id: str | None = Field(default=None, pattern=_LESSON_ID)
    label: NonEmpty


class WordChip(Model):  # ext
    # null or absent: the chip's word has no Words entry yet (reported, TODO(content)). Optional because the pack
    # writes null by leaving the key out (ADR 015).
    word_id: str | None = None
    label: NonEmpty


class ReviewRecord(Model):
    lesson_id: str = Field(pattern=_LESSON_ID)
    content_hash: str = Field(pattern=_HASH)
    status: ReviewStatus
    sources: list[str]
    reviewed_by: list[str]
    reviewed_at: str | None = None
    source_checked_by: str | None = None
    schools_covered: list[SchoolId] | None = None
    notes: str | None = None

    @model_validator(mode="after")
    def _approval_is_complete(self) -> ReviewRecord:
        if self.status == "approved" and (not self.reviewed_by or not self.reviewed_at):
            raise ValueError("an approved ReviewRecord needs reviewedBy and reviewedAt")
        if self.status == "pending" and self.reviewed_by:
            raise ValueError("a pending ReviewRecord has no reviewers yet")
        return self


class LessonFields(Model):
    """Everything a lesson file states (front matter + body). The pack's Lesson adds review and version."""

    id: str = Field(pattern=_LESSON_ID)
    stage_id: str = Field(pattern=r"^[1-7]$")
    order: int = Field(ge=1)
    slug: str = Field(pattern=r"^[a-z0-9]+(?:-[a-z0-9]+)*$")
    title: NonEmpty
    path_title: str | None = None
    minutes: int = Field(ge=1)
    essential: bool
    template: Template
    intro: str | None = None
    blocks: list[Block]
    key_points: list[NonEmpty] | None = None
    word_ids: list[NonEmpty] | None = None
    word_chips: list[WordChip] | None = None  # ext
    reflect: str | None = None
    check_in_id: str | None = None
    next: NextLink | None = None
    follows_school: FollowsSchool

    @field_validator("title")
    @classmethod
    def _title_length(cls, v: str) -> str:
        if len(v) > TITLE_MAX:
            raise ValueError(f"title is {len(v)} characters; at most {TITLE_MAX}")
        return v

    @field_validator("key_points")
    @classmethod
    def _key_points(cls, v: list[str] | None) -> list[str] | None:
        if v is not None and not KEY_POINTS_MIN <= len(v) <= KEY_POINTS_MAX:
            raise ValueError(f"key points: {len(v)} items; expected {KEY_POINTS_MIN} to {KEY_POINTS_MAX}")
        return v

    @model_validator(mode="after")
    def _ids(self) -> LessonFields:
        if self.id.split(".")[0] != self.stage_id:
            raise ValueError(f"lesson {self.id} is not in stage {self.stage_id}")
        if int(self.id.split(".")[1]) != self.order:
            raise ValueError(f"lesson {self.id} has order {self.order}")
        ids = [b.id for b in self.blocks]
        if len(ids) != len(set(ids)):
            raise ValueError("block ids must be unique within a lesson")
        if self.word_chips is not None and [c.word_id for c in self.word_chips if c.word_id] != (self.word_ids or []):
            raise ValueError("wordChips must list the same words as wordIds, in order")
        if self.template == "prayerReference" and not any(
            isinstance(b, Table) and len(b.columns) == STRUCTURE_TABLE_COLUMNS for b in self.blocks
        ):
            columns = STRUCTURE_TABLE_COLUMNS
            raise ValueError(f"a prayerReference lesson needs the {columns}-column prayer structure table")
        return self


class Lesson(LessonFields):
    review: ReviewRecord
    content_version: NonEmpty


class Stage(Model):
    id: str = Field(pattern=r"^[1-7]$")
    num: int = Field(ge=1, le=7)
    dim_label: NonEmpty
    title: NonEmpty
    kicker: NonEmpty  # ext
    about: NonEmpty
    dimension: Dimension | None = None  # optional: the pack writes null by leaving the key out (ADR 015)
    lesson_ids: list[str] = Field(min_length=1)

    @model_validator(mode="after")
    def _lessons_in_stage(self) -> Stage:
        if str(self.num) != self.id:
            raise ValueError(f"stage {self.id} has num {self.num}")
        for i, lesson_id in enumerate(self.lesson_ids, start=1):
            if lesson_id != f"{self.id}.{i}":
                raise ValueError(f"stage {self.id}: lesson {i} is {lesson_id}, expected {self.id}.{i}")
        return self


class PendingLesson(Model):
    id: str = Field(pattern=_LESSON_ID)
    title: NonEmpty
    reason: NonEmpty


class StagesFile(Model):
    stages: list[Stage]
    pending: list[PendingLesson]


class Word(Model):
    id: str = Field(pattern=r"^[a-z0-9-]+$")
    translit: NonEmpty
    en: NonEmpty
    ar: NonEmpty
    definition: NonEmpty
    set: Dimension


class WordsFile(Model):
    words: list[Word]


class DivineName(Model):
    n: int = Field(ge=1, le=99)
    translit: NonEmpty
    ar: NonEmpty
    en: NonEmpty
    meaning: NonEmpty


class NamesFile(Model):
    source: NonEmpty
    names: list[DivineName]

    @model_validator(mode="after")
    def _numbered(self) -> NamesFile:
        if [n.n for n in self.names] != list(range(1, len(self.names) + 1)):
            raise ValueError("names must be numbered 1..N in order")
        return self


class Question(Model):
    topic: NonEmpty
    prompt: NonEmpty
    options: list[NonEmpty] = Field(min_length=2)
    answer: int = Field(ge=0)
    why: str


class CheckIn(Model):
    id: NonEmpty
    lesson_id: str = Field(pattern=_LESSON_ID)
    questions: list[Question] = Field(min_length=1)
    pass_message: NonEmpty
    next: NextLink | None = None


class TourStart(Model):
    route: NonEmpty
    title: NonEmpty


class TourProfile(Model):
    """Fields exactly as the prototype's PROFILES (TourBody), plus its id."""

    id: StartPoint
    intro_kicker: NonEmpty
    intro_tag: NonEmpty
    intro_body: NonEmpty
    cont_kicker: NonEmpty
    cont_title: NonEmpty
    cont_pct: int
    ess: bool
    stage_num: NonEmpty
    stage_title: NonEmpty
    stage_pct: int
    first_done: bool
    row1: NonEmpty
    row2: NonEmpty
    ess_tag: bool
    path_tip: NonEmpty
    finish_body: NonEmpty
    start_label: NonEmpty
    starts: list[TourStart] = Field(min_length=1)


class TourStop(Model):
    """A tour stop. ``{profile.<field>}`` in a string means the profile's value; ``{lessonCount}`` is derived."""

    key: NonEmpty
    tab: str
    kicker: NonEmpty
    title: NonEmpty
    body: NonEmpty
    tips: list[NonEmpty]


class TourFile(Model):
    profiles: list[TourProfile]
    stops: list[TourStop]


class HeartState(Model):
    when: NonEmpty
    title: NonEmpty
    text: NonEmpty
    ar: NonEmpty
    translit: NonEmpty
    en: NonEmpty


class HeartItem(Model):
    name: NonEmpty
    gloss: str | None = None
    text: NonEmpty
    remedy: str | None = None


class HeartSection(Model):
    kicker: NonEmpty
    title: NonEmpty
    intro: NonEmpty
    items: list[HeartItem]


class HeartFile(Model):
    kicker: NonEmpty
    title: NonEmpty
    intro: NonEmpty
    states_kicker: NonEmpty
    states_title: NonEmpty
    states_intro: NonEmpty
    states: list[HeartState]
    vices: HeartSection
    virtues: HeartSection
    character: HeartSection
    link: Link


class CompareIssue(Model):
    topic: NonEmpty
    rows: list[SchoolDiffRow] = Field(min_length=1)


class CompareGroup(Model):
    title: NonEmpty
    issues: list[CompareIssue]


class ComparePart(Model):
    part: int = Field(ge=1)
    kicker: NonEmpty
    title: NonEmpty
    intro: NonEmpty
    groups: list[CompareGroup]
    footer: NonEmpty
    link: Link


class SchoolsComparedFile(Model):
    parts: list[ComparePart]


class Imam(Model):
    school: SchoolId
    school_name: NonEmpty
    ar: NonEmpty
    name: NonEmpty
    dates: NonEmpty
    text: NonEmpty


class ImamsFile(Model):
    imams: list[Imam]


class AllowlistEntry(Model):
    """A known difference between a lesson and its prototype frame (CT-11)."""

    lesson_id: str = Field(pattern=_LESSON_ID)
    kind: Literal["removed", "replaced", "relocated"]
    prototype: list[NonEmpty] = Field(min_length=1)
    content: list[str] = Field(default_factory=list)
    reason: NonEmpty
    decision: str | None = None
    review_record: str


class Allowlist(Model):
    entries: list[AllowlistEntry]


class Manifest(Model):
    version: NonEmpty
    sha256: str = Field(pattern=r"^[0-9a-f]{64}$")
    schema_version: NonEmpty
    lesson_count: int = Field(ge=0)
    min_app_version: NonEmpty


class ContentPack(Model):
    version: NonEmpty
    schema_version: NonEmpty
    stages: list[Stage]
    lessons: list[Lesson]
    words: list[Word]
    names: list[DivineName]
    check_ins: list[CheckIn]
    tour: TourFile
    heart: HeartFile
    schools_compared: SchoolsComparedFile
    imams: list[Imam]


# --- export ----------------------------------------------------------------------------------------------

EXPORTED: tuple[type[BaseModel], ...] = (
    ContentPack,
    Manifest,
    ReviewRecord,
    StagesFile,
    WordsFile,
    NamesFile,
    TourFile,
    HeartFile,
    SchoolsComparedFile,
    ImamsFile,
    CheckIn,
    Allowlist,
    LessonFields,
)


def json_schema() -> dict[str, Any]:
    """One JSON Schema document with every exported model under ``$defs`` (deterministic)."""
    defs: dict[str, Any] = {}
    for model in EXPORTED:
        schema = model.model_json_schema(by_alias=True, ref_template="#/$defs/{model}")
        defs.update(schema.pop("$defs", {}))
        defs[model.__name__] = schema
    return {
        "$schema": "https://json-schema.org/draft/2020-12/schema",
        "$id": "https://usool.app/content-schema.json",
        "title": "Usool content",
        "schemaVersion": SCHEMA_VERSION,
        "$ref": "#/$defs/ContentPack",
        "$defs": dict(sorted(defs.items())),
    }


def json_schema_text() -> str:
    return json.dumps(json_schema(), indent=2, sort_keys=True, ensure_ascii=False) + "\n"


SLUG_RE = re.compile(r"[^a-z0-9]+")
