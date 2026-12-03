"""Copy Josh's recorded prayer-time fixtures to where the Swift parity suite reads them (G1-07, H-08).

    cd tools && uv run python -m copy_prayer_fixtures             # copy
    cd tools && uv run python -m copy_prayer_fixtures --dry-run   # only say what would change

From api/tests/fixtures/islamicapi/ (written only by api/tests/fixtures/record.py, which Josh runs with the key)
to ios/Packages/UsoolDomain/Tests/UsoolDomainTests/Fixtures/islamicapi/ (the folder `make verify-g1` looks for).

Only `prayer-time__*.json` recordings are copied, byte for byte. Each is checked first: the recorder's shape for
/api/v1/prayer-time/, the name the recorder gives those parameters, no key and no mark of the synthetic mock. If any
file fails, nothing is copied. The target folder is made only when there are real recordings to put in it, and
prayer-time files no longer in the source are removed from it, so it always mirrors the recordings.
"""

import argparse
import json
import re
import shutil
import sys
from collections.abc import Sequence
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any

REPO = Path(__file__).resolve().parents[2]
SOURCE = REPO / "api" / "tests" / "fixtures" / "islamicapi"
TARGET = REPO / "ios" / "Packages" / "UsoolDomain" / "Tests" / "UsoolDomainTests" / "Fixtures" / "islamicapi"
PRAYER_TIME = "/api/v1/prayer-time/"
PATTERN = "prayer-time__*.json"
PARAMS = frozenset({"date", "lat", "lon", "method", "school"})

# The marks api/tests/fixtures/guard.py refuses. That is a separate uv project, so they are repeated, not imported.
LEAKS = (
    re.compile(r"api[_-]?key", re.IGNORECASE),
    re.compile(r"ISLAMICAPI_KEY"),
    re.compile(r"[?&;]key=", re.IGNORECASE),
    re.compile(r"bearer\s+[A-Za-z0-9._~+/=-]{16,}", re.IGNORECASE),
)
SYNTHETIC = ("_mock", "NOT A RECORDING", "SYNTHETIC TEST PAYLOAD")
_UNSAFE = re.compile(r"[^A-Za-z0-9._=-]+")


def expected_name(params: dict[str, str]) -> str:
    """The name api/mock_upstream/fixtures.py `fixture_filename` gives a prayer-time recording."""
    parts = [f"{name}={value}" for name, value in sorted(params.items()) if name != "api_key"]
    return _UNSAFE.sub("_", "__".join(["prayer-time", *parts])) + ".json"


def problems_with(file: Path) -> list[str]:
    """Why this file is not one of Josh's prayer-time recordings, or nothing."""
    text = file.read_text(encoding="utf-8", errors="replace")
    problems = [f"{file.name}: carries the synthetic mark {mark!r}" for mark in SYNTHETIC if mark in text]
    if any(pattern.search(text) for pattern in LEAKS):
        problems.append(f"{file.name}: looks like it holds a key")
    try:
        data: Any = json.loads(text)
    except ValueError:
        return [*problems, f"{file.name}: not JSON"]
    request = data.get("request") if isinstance(data, dict) else None
    params = request.get("params") if isinstance(request, dict) else None
    if (
        not isinstance(request, dict)
        or request.get("path") != PRAYER_TIME
        or not isinstance(params, dict)
        or set(params) != PARAMS
        or not all(isinstance(value, str) for value in params.values())
        or not isinstance(data.get("response"), dict)
    ):
        return [*problems, f"{file.name}: not a prayer-time recording in the recorder's shape"]
    if expected_name(params) != file.name:
        problems.append(f"{file.name}: the recorder would have named it {expected_name(params)}")
    return problems


@dataclass
class Result:
    copied: list[str] = field(default_factory=list)
    removed: list[str] = field(default_factory=list)
    problems: list[str] = field(default_factory=list)


def copy_recordings(source: Path, target: Path, *, dry_run: bool = False) -> Result:
    files = sorted(source.glob(PATTERN)) if source.is_dir() else []
    result = Result()
    if not files:
        result.problems.append(f"no prayer-time recordings in {source} yet (H-08 records them): nothing copied")
        return result
    for file in files:
        result.problems += problems_with(file)
    if result.problems:
        return result
    names = {file.name for file in files}
    stale = sorted(old for old in target.glob(PATTERN) if old.name not in names) if target.is_dir() else []
    result.copied = [file.name for file in files]
    result.removed = [old.name for old in stale]
    if dry_run:
        return result
    target.mkdir(parents=True, exist_ok=True)
    for old in stale:
        old.unlink()
    for file in files:
        shutil.copyfile(file, target / file.name)
    return result


def main(argv: Sequence[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--source", type=Path, default=SOURCE, help="the recorder's output folder")
    parser.add_argument("--target", type=Path, default=TARGET, help="the Swift parity suite's folder")
    parser.add_argument("--dry-run", action="store_true", help="say what would change; change nothing")
    args = parser.parse_args(argv)
    result = copy_recordings(args.source, args.target, dry_run=args.dry_run)
    for problem in result.problems:
        print(f"problem: {problem}", file=sys.stderr)
    if result.problems:
        return 1
    copied, removed = ("would copy", "would remove") if args.dry_run else ("copied", "removed")
    print(f"{copied} {len(result.copied)} prayer-time recordings to {args.target}")
    if result.removed:
        print(f"{removed} {len(result.removed)} that are no longer recorded")
    return 0
