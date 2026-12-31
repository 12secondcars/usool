#!/usr/bin/env python3
"""Checks which UsoolUIComponentTests suites a shard's result bundle holds.

    check-shard-suites.py present <suites file> <tests.json>   every listed suite has tests in the bundle
    check-shard-suites.py absent  <suites file> <tests.json>   none of the listed suites has tests in the bundle

<tests.json> is `xcrun xcresulttool get test-results tests --path <bundle>`. A suite is found by the type name in
the node's nodeIdentifierURL: test://com.apple.xcode/<project>/UsoolUIComponentTests/<Suite>/<test>. Only Test Case
nodes count, so an empty suite does not pass as "ran".
"""
import json
import sys
from pathlib import Path

TARGET = "UsoolUIComponentTests"


def suites_with_tests(tests: dict) -> set[str]:
    found: set[str] = set()

    def walk(node: dict) -> None:
        url = node.get("nodeIdentifierURL", "")
        if node.get("nodeType") == "Test Case":
            parts = url.removeprefix("test://com.apple.xcode/").split("/")
            if len(parts) > 3 and parts[1] == TARGET:
                found.add(parts[2])
        for child in node.get("children", []):
            walk(child)

    for node in tests.get("testNodes", []):
        walk(node)
    return found


def main() -> int:
    mode, suites_file, tests_file = sys.argv[1:4]
    wanted = [s for s in Path(suites_file).read_text(encoding="utf-8").split() if s]
    ran = suites_with_tests(json.loads(Path(tests_file).read_text(encoding="utf-8")))
    if mode == "present":
        bad = [s for s in wanted if s not in ran]
        what = "listed for this shard but ran no tests in it"
    else:
        bad = [s for s in wanted if s in ran]
        what = "belongs to another shard but ran here too"
    for s in bad:
        print(f"check-shard-suites: {s}: {what}", file=sys.stderr)
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
