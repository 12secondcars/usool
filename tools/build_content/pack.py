"""Build the content pack and its manifest (ARCHITECTURE §5.4), deterministically.

Same content in, same bytes out: keys sorted, no timestamps, compact separators, UTF-8 (Arabic unescaped).
"""

from __future__ import annotations

import hashlib
import json
import shutil
from pathlib import Path

from .loader import Content, load_content
from .render import plain
from .schema import SCHEMA_VERSION, ContentPack, Lesson, Manifest

CONTENT_VERSION = "0.1.0"
MIN_APP_VERSION = "1.0.0"
PACK = "content-pack.json"
MANIFEST = "manifest.json"
APP_RESOURCES = Path("ios") / "Usool" / "Resources"


def sha256(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def _json(value: object) -> bytes:
    return json.dumps(value, ensure_ascii=False, sort_keys=True, separators=(",", ":")).encode("utf-8")


def pack_bytes(content: Content) -> tuple[bytes, Manifest]:
    missing = [
        name
        for name, value in (
            ("stages.yaml", content.stages),
            ("words.yaml", content.words),
            ("names.yaml", content.names),
            ("tour.yaml", content.tour),
            ("heart.yaml", content.heart),
            ("schools-compared.yaml", content.compared),
            ("imams.yaml", content.imams),
        )
        if value is None
    ]
    if missing:
        raise ValueError(f"can't build the pack without {', '.join(missing)}")
    assert content.stages and content.words and content.names and content.tour  # narrowed above
    assert content.heart and content.compared and content.imams
    lessons = []
    for lesson_id, lesson in content.lessons.items():
        review = content.reviews.get(lesson_id)
        if review is None:
            raise ValueError(f"lesson {lesson_id} has no ReviewRecord")
        lessons.append(Lesson(**lesson.model_dump(), review=review, content_version=CONTENT_VERSION))
    pack = ContentPack(
        version=CONTENT_VERSION,
        schema_version=SCHEMA_VERSION,
        stages=content.stages.stages,
        lessons=lessons,
        words=content.words.words,
        names=content.names.names,
        check_ins=content.check_ins,
        tour=content.tour,
        heart=content.heart,
        schools_compared=content.compared,
        imams=content.imams.imams,
    )
    data = _json(pack.model_dump(mode="json", exclude_none=True))
    manifest = Manifest(
        version=CONTENT_VERSION,
        sha256=sha256(data),
        schema_version=SCHEMA_VERSION,
        lesson_count=len(lessons),
        min_app_version=MIN_APP_VERSION,
    )
    return data, manifest


def manifest_bytes(manifest: Manifest) -> bytes:
    return json.dumps(manifest.model_dump(), indent=2, sort_keys=True).encode("utf-8") + b"\n"


def read_built(root: Path) -> tuple[bytes, Manifest] | None:
    build = root / "content" / "build"
    if not (build / PACK).exists() or not (build / MANIFEST).exists():
        return None
    manifest = Manifest.model_validate_json((build / MANIFEST).read_bytes())
    return (build / PACK).read_bytes(), manifest


def build(root: Path) -> str:
    content = load_content(root)
    data, manifest = pack_bytes(content)
    out = root / "content" / "build"
    out.mkdir(parents=True, exist_ok=True)
    (out / PACK).write_bytes(data)
    (out / MANIFEST).write_bytes(manifest_bytes(manifest))
    lines = [
        f"built content/build/{PACK} ({len(data):,} bytes, {manifest.lesson_count} lessons) sha256 {manifest.sha256}"
    ]
    resources = root / APP_RESOURCES
    if resources.is_dir():
        shutil.copyfile(out / PACK, resources / PACK)
        shutil.copyfile(out / MANIFEST, resources / MANIFEST)
        lines.append(f"copied {PACK} and {MANIFEST} into {APP_RESOURCES}")
    else:
        lines.append(f"{APP_RESOURCES} doesn't exist; nothing copied")
    if content.quran_unresolved:
        lines.append(
            f"WARNING: {len(content.quran_unresolved)} quran blocks carry the snapshot placeholder instead of Arabic "
            "(CT-4 is BLOCKED until Josh approves the Quran download, H-16); do not ship this pack"
        )
    return "\n".join(lines)


def review_packet(root: Path, lesson_id: str) -> str:
    """A Markdown table of every Arabic block, reference and ruling in one lesson, for Josh (09 §6.3)."""
    content = load_content(root)
    lesson = content.lessons.get(lesson_id)
    if lesson is None:
        return f"no lesson {lesson_id}"
    review = content.reviews.get(lesson_id)
    rows = ["| Block | Kind | Text | Source / reference | ✓ / change / question |", "|---|---|---|---|---|"]
    for block in lesson.blocks:
        if block.type in ("phrase", "quran"):
            ref = getattr(block, "ref", None) or getattr(block, "source", None) or ""
            rows.append(f"| {block.id} | {block.type} | {block.ar} / {plain(block.en)} | {ref} | |")
        elif block.type == "quote":
            rows.append(f"| {block.id} | quote | {plain(block.text)} | {block.ref} | |")
        elif block.type == "schoolDiff":
            for row in block.rows:
                rows.append(f"| {block.id} | ruling: {block.topic} | {plain(row.text)} | {', '.join(row.schools)} | |")
        elif block.type == "steps":
            for step in block.steps:
                if step.phrase:
                    rows.append(
                        f"| {block.id} | step {step.n} phrase | {step.phrase.ar} / {plain(step.phrase.en)} | | |"
                    )
    head = [
        f"# Review packet · lesson {lesson_id} · {lesson.title}",
        "",
        f"ReviewRecord: {review.status if review else 'missing'} · contentHash {content.lesson_hashes[lesson_id]}",
        "",
    ]
    return "\n".join(head + rows) + "\n"
