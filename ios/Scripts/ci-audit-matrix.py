#!/usr/bin/env python3
"""The CI matrix for the catalog accessibility audit, generated from ios/UsoolA11y.xctestplan.

    ci-audit-matrix.py            prints {"include": [{"name": ..., "only": "ClassA,ClassB,..."}, ...]}

The plan is the single source of truth: every class it selects is grouped by its text size (the name up to
"Shard<N>Tests"), each group is split into two halves in shard order, and each half is one CI job. Before printing,
the script checks that the jobs together hold every selected class exactly once, and exits 1 if not, so a class cannot be
dropped or run twice. `--check-count N` also requires exactly N classes (the workflow passes 36).
"""
import json
import re
import sys
from pathlib import Path

root = Path(__file__).resolve().parent.parent.parent
classes = json.loads((root / "ios/UsoolA11y.xctestplan").read_text())["testTargets"][0]["selectedTests"]
if len(set(classes)) != len(classes):
    sys.exit("ci-audit-matrix: UsoolA11y.xctestplan lists a class twice")

pat = re.compile(r"^(?P<group>.+?)Shard(?P<n>\d+)Tests$")
groups: dict[str, list[tuple[int, str]]] = {}
for c in classes:
    m = pat.match(c)
    if not m:
        sys.exit(f"ci-audit-matrix: {c} does not look like <Group>Shard<N>Tests")
    groups.setdefault(m["group"], []).append((int(m["n"]), c))

include = []
for group, items in sorted(groups.items()):
    items.sort()
    half = (len(items) + 1) // 2
    for label, part in (("a", items[:half]), ("b", items[half:])):
        if part:
            include.append({"name": f"{group.removeprefix('CatalogAudit')} {part[0][0]}-{part[-1][0]}",
                            "only": ",".join(c for _, c in part)})

covered = [c for job in include for c in job["only"].split(",")]
if sorted(covered) != sorted(classes):
    sys.exit("ci-audit-matrix: the jobs do not cover the plan's classes exactly once")
if "--check-count" in sys.argv:
    want = int(sys.argv[sys.argv.index("--check-count") + 1])
    if len(covered) != want:
        sys.exit(f"ci-audit-matrix: {len(covered)} classes in the plan, expected {want}")
print(json.dumps({"include": include}))
