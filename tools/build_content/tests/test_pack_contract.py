"""CT-13 (Python half): the content pack meets ``content/content-schema.json``, key for key.

The tools environment has no JSON Schema validator, so this walks the pack against the schema structurally:
every key a schema object lists in ``required`` is present, no key outside ``properties`` appears where
``additionalProperties`` is false, and every value has the JSON type its schema names. ``$ref``, ``anyOf``
(the branch matching the value's JSON type) and ``oneOf`` with a discriminator (blocks) are followed.
Formats, patterns, enums and lengths are left to Pydantic, which validates every model while the pack is built.
"""

from __future__ import annotations

import json
from pathlib import Path
from typing import Any

import pytest

from build_content import pack
from build_content.loader import load_content

REPO = Path(__file__).resolve().parents[3]
SCHEMA_PATH = REPO / "content" / "content-schema.json"
APP_PACK = REPO / pack.APP_RESOURCES / pack.PACK

_JSON_TYPES: tuple[tuple[type, str], ...] = (
    (bool, "boolean"),
    (int, "integer"),
    (float, "number"),
    (str, "string"),
    (list, "array"),
    (dict, "object"),
)


def _json_type(value: object) -> str:
    if value is None:
        return "null"
    for python_type, name in _JSON_TYPES:  # bool before int: bool is a subclass of int
        if isinstance(value, python_type):
            return name
    raise TypeError(f"not a JSON value: {type(value).__name__}")


def _accepts(expected: str | None, actual: str) -> bool:
    """JSON Schema type ``number`` includes integers."""
    return expected == actual or (expected == "number" and actual == "integer")


class SchemaWalk:
    """Collects every place the value breaks the schema's structure, as ``path: problem`` lines."""

    def __init__(self, schema: dict[str, Any]) -> None:
        self.defs: dict[str, dict[str, Any]] = schema["$defs"]
        self.problems: list[str] = []
        self.visited: set[str] = set()

    def _resolve(self, node: dict[str, Any]) -> dict[str, Any]:
        while "$ref" in node:
            name = str(node["$ref"]).rsplit("/", 1)[-1]
            self.visited.add(name)
            node = self.defs[name]
        return node

    def _type_of(self, node: dict[str, Any]) -> str | None:
        node = self._resolve(node)
        if "type" in node:
            return str(node["type"])
        return "object" if "properties" in node or "oneOf" in node else None

    def check(self, value: Any, node: dict[str, Any], path: str = "$") -> None:
        node = self._resolve(node)
        actual = _json_type(value)
        if "anyOf" in node:
            branches = [branch for branch in node["anyOf"] if _accepts(self._type_of(branch), actual)]
            if not branches:
                self.problems.append(f"{path}: {actual} matches no anyOf branch")
                return
            self.check(value, branches[0], path)
            return
        if "oneOf" in node:
            mapping: dict[str, str] = node["discriminator"]["mapping"]
            prop: str = node["discriminator"]["propertyName"]
            tag = value.get(prop) if isinstance(value, dict) else None
            if not isinstance(tag, str) or tag not in mapping:
                self.problems.append(f"{path}: {prop}={tag!r} is not one of the schema's block types")
                return
            self.check(value, {"$ref": mapping[tag]}, path)
            return
        expected = self._type_of(node)
        if expected is not None and not _accepts(expected, actual):
            self.problems.append(f"{path}: expected {expected}, found {actual}")
            return
        if isinstance(value, dict):
            properties: dict[str, dict[str, Any]] = node.get("properties", {})
            for key in node.get("required", []):
                if key not in value:
                    self.problems.append(f"{path}: missing required key '{key}'")
            if node.get("additionalProperties") is False:
                for key in sorted(set(value) - set(properties)):
                    self.problems.append(f"{path}: key '{key}' is not in the schema")
            for key, item in value.items():
                if key in properties:
                    self.check(item, properties[key], f"{path}.{key}")
        elif isinstance(value, list) and "items" in node:
            for index, item in enumerate(value):
                self.check(item, node["items"], f"{path}[{index}]")


def _schema() -> dict[str, Any]:
    loaded: dict[str, Any] = json.loads(SCHEMA_PATH.read_text(encoding="utf-8"))
    return loaded


def _walk(value: Any, def_name: str | None = None) -> SchemaWalk:
    schema = _schema()
    walk = SchemaWalk(schema)
    walk.check(value, {"$ref": schema["$ref"]} if def_name is None else {"$ref": f"#/$defs/{def_name}"})
    return walk


def _built_pack() -> Any:
    data, _ = pack.pack_bytes(load_content(REPO))
    return json.loads(data)


def _app_pack() -> Any:
    return json.loads(APP_PACK.read_bytes())


@pytest.mark.parametrize("source", [_built_pack, _app_pack], ids=["built-from-content", "bundled-in-app"])
def test_ct13_the_pack_has_every_key_the_schema_requires_and_no_other(source: Any) -> None:
    """CT-13: a pack Swift decodes is a pack the schema accepts. Null values are left out of the pack
    (``exclude_none``), so a nullable key has to be optional in the schema, not required."""
    walk = _walk(source())
    assert walk.problems == []
    assert {"ContentPack", "Stage", "Lesson", "WordChip", "ReviewRecord", "Word", "CheckIn"} <= walk.visited


def test_the_walk_finds_a_missing_key_an_unknown_key_and_a_wrong_type() -> None:
    """The walk is not vacuous: each kind of break it looks for is reported, with its path."""
    stage = {"id": "1", "num": "1", "dimLabel": "d", "title": "t", "kicker": "k", "about": "a", "extra": True}
    problems = _walk(stage, "Stage").problems
    assert "$: missing required key 'lessonIds'" in problems
    assert "$: key 'extra' is not in the schema" in problems
    assert "$.num: expected integer, found string" in problems


def test_the_walk_follows_nullable_branches_and_block_discriminators() -> None:
    step = {"n": 1, "title": "t", "body": "b", "phrase": {"ar": "x"}}
    assert _walk({"type": "steps", "id": "s", "steps": [step]}, "Steps").problems == [
        "$.steps[0].phrase: missing required key 'translit'",
        "$.steps[0].phrase: missing required key 'en'",
    ]
    assert _walk({**step, "phrase": None}, "Step").problems == []

    schema = _schema()
    block_node = schema["$defs"]["Lesson"]["properties"]["blocks"]["items"]
    walk = SchemaWalk(schema)
    walk.check({"type": "paragraph", "id": "p"}, block_node)
    walk.check({"type": "unknown", "id": "u"}, block_node)
    assert walk.problems == [
        "$: missing required key 'text'",
        "$: type='unknown' is not one of the schema's block types",
    ]
