"""`python -m app.export_openapi` writes api/openapi.json. The OpenAPI document is the public contract."""

import json
from pathlib import Path

from app.main import create_app

OPENAPI_PATH = Path(__file__).resolve().parent.parent / "openapi.json"


def render_openapi() -> str:
    """Deterministic: sorted keys, two-space indent, trailing newline."""
    return json.dumps(create_app().openapi(), indent=2, sort_keys=True, ensure_ascii=False) + "\n"


def main() -> None:
    OPENAPI_PATH.write_text(render_openapi())


if __name__ == "__main__":
    main()
