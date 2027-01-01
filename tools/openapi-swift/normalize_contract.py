"""Prepare api/openapi.json for the Swift OpenAPI Generator 1.14.4 (stdlib only).

FastAPI writes an optional query parameter typed `date | None` as
`anyOf: [{type: string, format: date}, {type: null}]`. The generator cannot read the `null`
member of a parameter schema, logs "Schema null is not supported" and silently drops the whole
parameter, so `from` would be missing from the client. A query parameter that is not
`required` is already optional, so the `null` member says nothing extra. This script collapses
that case into the remaining member.

The generator does the same to a component property typed `X | None` (for example
`PartnerOrg.jumuah` and `contactUrl`): it drops the property, so the client could never read a
partner's Friday prayer time or contact link. A property not in its schema's `required` list is
already optional, so its `null` member is collapsed the same way; required properties are left
alone. It touches nothing else and never edits api/openapi.json.

Usage: python3 normalize_contract.py <contract.json> <output.json>
"""

import json
import sys
from pathlib import Path
from typing import Any

JSONObject = dict[str, Any]


def collapse_null(schema: JSONObject) -> JSONObject:
    members = schema.get("anyOf")
    if not members:
        return schema
    kept = [m for m in members if m.get("type") != "null"]
    if len(kept) != 1 or len(kept) == len(members):
        return schema
    siblings = {k: v for k, v in schema.items() if k != "anyOf"}
    return {**kept[0], **siblings}


def normalize(contract: JSONObject) -> JSONObject:
    for path_item in contract.get("paths", {}).values():
        for operation in path_item.values():
            if not isinstance(operation, dict):
                continue
            for parameter in operation.get("parameters", []):
                if parameter.get("in") == "query" and not parameter.get("required", False):
                    parameter["schema"] = collapse_null(parameter.get("schema", {}))
    for schema in contract.get("components", {}).get("schemas", {}).values():
        required = set(schema.get("required", []))
        properties = schema.get("properties", {})
        for name, property_schema in properties.items():
            if name not in required:
                properties[name] = collapse_null(property_schema)
    return contract


def main(argv: list[str]) -> int:
    source, destination = Path(argv[1]), Path(argv[2])
    contract = normalize(json.loads(source.read_text(encoding="utf-8")))
    destination.parent.mkdir(parents=True, exist_ok=True)
    destination.write_text(json.dumps(contract, indent=2, sort_keys=True, ensure_ascii=False) + "\n", encoding="utf-8")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
