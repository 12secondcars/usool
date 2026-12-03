"""Load content/ into validated models, collecting every schema error (CT-1) instead of stopping at the first."""

from __future__ import annotations

import hashlib
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any

import yaml
from pydantic import BaseModel, ValidationError

from . import quran, schema
from .lessonfile import LessonFileError, loads


@dataclass
class Content:
    root: Path
    files: int = 0
    errors: list[str] = field(default_factory=list)
    stages: schema.StagesFile | None = None
    lessons: dict[str, schema.LessonFields] = field(default_factory=dict)
    lesson_hashes: dict[str, str] = field(default_factory=dict)
    words: schema.WordsFile | None = None
    names: schema.NamesFile | None = None
    tour: schema.TourFile | None = None
    heart: schema.HeartFile | None = None
    compared: schema.SchoolsComparedFile | None = None
    imams: schema.ImamsFile | None = None
    allowlist: schema.Allowlist | None = None
    check_ins: list[schema.CheckIn] = field(default_factory=list)
    reviews: dict[str, schema.ReviewRecord] = field(default_factory=dict)
    snapshot: quran.QuranSnapshot | None = None
    snapshot_problem: str | None = None
    quran_unresolved: list[tuple[str, str]] = field(
        default_factory=list
    )  # (lesson id, block id) without snapshot Arabic
    quran_spans: dict[tuple[str, str], quran.Span] = field(default_factory=dict)  # part-verse blocks
    superseded: list[str] = field(default_factory=list)  # check-in files replaced by a content/checkins/ file

    @property
    def content_dir(self) -> Path:
        return self.root / "content"


def file_hash(data: bytes) -> str:
    return "sha256:" + hashlib.sha256(data).hexdigest()


def _yaml(path: Path) -> Any:
    return yaml.safe_load(path.read_text(encoding="utf-8"))


def _load[T: BaseModel](content: Content, path: Path, model: type[T]) -> T | None:
    if not path.exists():
        content.errors.append(f"{path.relative_to(content.root)}: missing")
        return None
    content.files += 1
    try:
        return model.model_validate(_yaml(path))
    except (ValidationError, yaml.YAMLError) as error:
        content.errors.append(f"{path.relative_to(content.root)}: {_first_error(error)}")
        return None


def _first_error(error: Exception) -> str:
    if isinstance(error, ValidationError):
        first = error.errors()[0]
        where = ".".join(str(p) for p in first["loc"])
        return f"{where}: {first['msg']} ({error.error_count()} error(s))"
    return str(error).splitlines()[0]


def load_content(root: Path) -> Content:
    content = Content(root=root)
    base = content.content_dir
    content.stages = _load(content, base / "stages.yaml", schema.StagesFile)
    content.words = _load(content, base / "words.yaml", schema.WordsFile)
    content.names = _load(content, base / "names.yaml", schema.NamesFile)
    content.tour = _load(content, base / "tour.yaml", schema.TourFile)
    content.heart = _load(content, base / "heart.yaml", schema.HeartFile)
    content.compared = _load(content, base / "schools-compared.yaml", schema.SchoolsComparedFile)
    content.imams = _load(content, base / "imams.yaml", schema.ImamsFile)
    content.allowlist = _load(content, base / "parity-allowlist.yaml", schema.Allowlist)
    content.snapshot, content.snapshot_problem = quran.load_snapshot(root)
    for path in sorted((base / "checkins").glob("*.yaml")):
        check_in = _load(content, path, schema.CheckIn)
        if check_in:
            content.check_ins.append(check_in)
    # A prototype quiz file (content/quiz-<id>.yaml) is replaced by content/checkins/<id>.yaml when the spec
    # version exists (09 §5.1 redistributes the 1.3 questions). The old file stays on disk, read-only.
    have = {c.id for c in content.check_ins}
    for path in sorted(base.glob("quiz-*.yaml")):
        check_in = _load(content, path, schema.CheckIn)
        if check_in and check_in.id in have:
            content.superseded.append(path.relative_to(root).as_posix())
        elif check_in:
            content.check_ins.append(check_in)
    for path in sorted((base / "lessons").glob("*.md"), key=lambda p: tuple(int(x) for x in p.stem.split("."))):
        content.files += 1
        raw = path.read_bytes()
        try:
            data = loads(raw.decode("utf-8"))
            spans: dict[str, quran.Span] = {}
            for block_id in quran.fill_quran_blocks(data, content.snapshot, spans):
                content.quran_unresolved.append((str(data.get("id")), block_id))
            lesson = schema.LessonFields.model_validate(data)
            for block_id, span in spans.items():
                content.quran_spans[(lesson.id, block_id)] = span
        except (ValidationError, LessonFileError, yaml.YAMLError) as error:
            content.errors.append(f"{path.relative_to(root)}: {_first_error(error)}")
            continue
        if lesson.id != path.stem:
            content.errors.append(f"{path.relative_to(root)}: id {lesson.id} doesn't match the file name")
            continue
        content.lessons[lesson.id] = lesson
        content.lesson_hashes[lesson.id] = file_hash(raw)
    for path in sorted((base / "reviews").glob("*.yaml")):
        record = _load(content, path, schema.ReviewRecord)
        if record:
            content.reviews[record.lesson_id] = record
    return content
