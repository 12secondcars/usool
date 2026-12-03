"""Where recordings live and how they are named. Shared by the recorder (writes) and the mock (reads).

A recording is `{"request": {"path", "params"}, "response": <upstream body>}`. `params` never holds the key.
Only Josh's recorder run (H-08) writes into `api/tests/fixtures/islamicapi/`. Nothing synthetic is ever put there.
"""

import json
import re
from collections.abc import Mapping
from pathlib import Path
from typing import Any

DEFAULT_FIXTURE_DIR = Path(__file__).resolve().parent.parent / "tests" / "fixtures" / "islamicapi"
_UNSAFE = re.compile(r"[^A-Za-z0-9._=-]+")


def fixture_filename(path: str, params: Mapping[str, str]) -> str:
    """Deterministic, readable, key-free: `prayer-time__date=2026-11-29__lat=43.65__...json`."""
    endpoint = path.rstrip("/").rsplit("/", 1)[-1]
    parts = [f"{name}={value}" for name, value in sorted(params.items()) if name != "api_key"]
    return _UNSAFE.sub("_", "__".join([endpoint, *parts])) + ".json"


def load_recorded(directory: Path, path: str, params: Mapping[str, str]) -> Any | None:
    """The recorded upstream body for exactly these parameters, or None."""
    candidate = directory / fixture_filename(path, params)
    if not candidate.is_file():
        return None
    return json.loads(candidate.read_text())["response"]
