"""Read and write lesson files (content/lessons/<id>.md, Content Spec §2.1).

Format: YAML front matter, then the body. In the body:
- ``# ``, ``## ``, ``### `` lines are headings; ``- `` lines form a bullet list;
- other runs of non-blank lines are paragraphs (inline **bold** and *italic* only);
- ``:::<type>`` ... ``:::`` is a structured block whose body is YAML (the block's fields without ``type``/``id``);
- ``:::keypoints`` holds the key points as a YAML list.

Block ids are positional (``b1``, ``b2``, ...), assigned when the file is read.
Writing then reading a lesson gives back exactly the same data (tested).
"""

from __future__ import annotations

import re
from typing import Any

import yaml

from .schema import LessonFields

FRONT_KEYS = (
    "id",
    "stage",
    "order",
    "slug",
    "title",
    "pathTitle",
    "minutes",
    "essential",
    "template",
    "followsSchool",
    "intro",
    "words",
    "reflect",
    "checkInId",
    "next",
)

_DIRECTIVE = re.compile(r"^:::([a-zA-Z]+)\s*$")
_HEADING = re.compile(r"^(#{1,3}) (\S.*)$")
_SPECIAL_START = ("#", "- ", ":::", "<!--")


class LessonFileError(ValueError):
    pass


class _Dumper(yaml.SafeDumper):
    pass


def _str_representer(dumper: yaml.SafeDumper, data: str) -> yaml.ScalarNode:
    style = "|" if "\n" in data and not data.endswith((" ", "\n")) and "\n " not in data else None
    return dumper.represent_scalar("tag:yaml.org,2002:str", data, style=style)


_Dumper.add_representer(str, _str_representer)


def dump_yaml(data: Any) -> str:
    return str(yaml.dump(data, Dumper=_Dumper, allow_unicode=True, sort_keys=False, width=1_000_000))


def _plain_line(text: str) -> bool:
    return (
        bool(text)
        and text == text.strip()
        and "\n" not in text
        and not text.startswith(_SPECIAL_START)
        and _DIRECTIVE.match(text) is None
    )


def _plain_paragraph(text: str) -> bool:
    lines = text.split("\n")
    return all(_plain_line(line) for line in lines) and not lines[0].startswith(_SPECIAL_START)


def _block_to_md(block: dict[str, Any]) -> str:
    kind = block["type"]
    fields = {k: v for k, v in block.items() if k not in ("type", "id") and v is not None}
    if kind == "paragraph" and _plain_paragraph(fields["text"]) and "\n- " not in "\n" + fields["text"]:
        return str(fields["text"])
    if kind == "heading" and set(fields) == {"level", "text"} and _plain_line(fields["text"]):
        return "#" * int(fields["level"]) + " " + str(fields["text"])
    if (
        kind == "list"
        and set(fields) == {"style", "items"}
        and fields["style"] == "bullet"
        and all(_plain_line(i) for i in fields["items"])
    ):
        return "\n".join("- " + item for item in fields["items"])
    body = dump_yaml(fields) if fields else ""
    return f":::{kind}\n{body}:::"


def _chip(chip: dict[str, Any]) -> dict[str, Any]:
    return {"id": chip["wordId"], "label": chip["label"]} if chip.get("wordId") else {"label": chip["label"]}


def dumps(lesson: dict[str, Any]) -> str:
    """Serialise a lesson (LessonFields-shaped dict) to the authoring format."""
    front: dict[str, Any] = {}
    renames = {"stage": "stageId"}
    for key in FRONT_KEYS:
        if key == "words":
            chips = lesson.get("wordChips")
            value: Any = [_chip(c) for c in chips] if chips else lesson.get("wordIds")
        else:
            value = lesson.get(renames.get(key, key))
        if value is not None:
            front[key] = value
    parts = ["---\n" + dump_yaml(front) + "---"]
    for block in lesson["blocks"]:
        parts.append(_block_to_md(block))
    if lesson.get("keyPoints"):
        parts.append(":::keypoints\n" + dump_yaml(lesson["keyPoints"]) + ":::")
    return "\n\n".join(parts) + "\n"


def loads(text: str) -> dict[str, Any]:
    """Parse the authoring format into a LessonFields-shaped dict (not yet validated)."""
    if not text.startswith("---\n"):
        raise LessonFileError("lesson file must start with '---' front matter")
    end = text.find("\n---\n", 4)
    if end < 0:
        raise LessonFileError("front matter is not closed with '---'")
    front = yaml.safe_load(text[4 : end + 1]) or {}
    if not isinstance(front, dict):
        raise LessonFileError("front matter must be a mapping")
    unknown = set(front) - set(FRONT_KEYS)
    if unknown:
        raise LessonFileError(f"unknown front matter keys: {sorted(unknown)}")
    lesson: dict[str, Any] = {}
    for key, value in front.items():
        if key == "stage":
            lesson["stageId"] = value
        elif key == "words":
            if value and isinstance(value[0], dict):
                lesson["wordIds"] = [w["id"] for w in value if w.get("id")]
                lesson["wordChips"] = [{"wordId": w.get("id"), "label": w["label"]} for w in value]
            else:
                lesson["wordIds"] = value
        else:
            lesson[key] = value
    blocks, key_points = _parse_body(text[end + 5 :])
    lesson["blocks"] = blocks
    if key_points is not None:
        lesson["keyPoints"] = key_points
    return lesson


def _parse_body(body: str) -> tuple[list[dict[str, Any]], list[str] | None]:
    lines = body.split("\n")
    blocks: list[dict[str, Any]] = []
    key_points: list[str] | None = None
    i = 0
    while i < len(lines):
        line = lines[i]
        if not line.strip():
            i += 1
            continue
        directive = _DIRECTIVE.match(line)
        if directive:
            close = i + 1
            while close < len(lines) and lines[close] != ":::":
                close += 1
            if close >= len(lines):
                raise LessonFileError(f"directive :::{directive.group(1)} on line {i + 1} is not closed")
            data = yaml.safe_load("\n".join(lines[i + 1 : close])) if close > i + 1 else None
            kind = directive.group(1)
            if kind == "keypoints":
                key_points = data
            else:
                fields = data or {}
                if not isinstance(fields, dict):
                    raise LessonFileError(f":::{kind} on line {i + 1} must hold a YAML mapping")
                blocks.append({"type": kind, "id": "", **fields})
            i = close + 1
            continue
        run: list[str] = []
        while i < len(lines) and lines[i].strip() and not _DIRECTIVE.match(lines[i]):
            run.append(lines[i])
            i += 1
        heading = _HEADING.match(run[0])
        if heading and len(run) == 1:
            blocks.append({"type": "heading", "id": "", "level": len(heading.group(1)), "text": heading.group(2)})
        elif all(r.startswith("- ") for r in run):
            blocks.append({"type": "list", "id": "", "style": "bullet", "items": [r[2:] for r in run]})
        else:
            blocks.append({"type": "paragraph", "id": "", "text": "\n".join(run)})
    for n, block in enumerate(blocks, start=1):
        block["id"] = f"b{n}"
    return blocks, key_points


def parse_lesson(text: str) -> LessonFields:
    return LessonFields.model_validate(loads(text))
