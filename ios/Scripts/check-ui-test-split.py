#!/usr/bin/env python3
"""Fails when a test class in ios/UsoolUITests runs in neither `make test-ui` nor `make test-a11y`, or in both.

The audit is the classes in UsoolA11y.xctestplan `selectedTests`. UsoolUITests.xctestplan skips exactly those, so
every other class runs under `make test-ui`. This check keeps the two lists equal and says which classes are where.
It also checks that the audit plan gives each test a time limit (see below).
"""
import json
import re
import sys
from pathlib import Path

ios = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent
sources = sorted((ios / "UsoolUITests").glob("*.swift"))
decl = re.compile(r"^\s*(?:final\s+)?class\s+(\w+)\s*:\s*(\w+)", re.M)
parents = {m[1]: m[2] for f in sources for m in decl.finditer(f.read_text(encoding="utf-8"))}


def is_test(name: str) -> bool:
    seen = set()
    while name in parents and name not in seen:
        seen.add(name)
        name = parents[name]
    return name == "XCTestCase"


def plan(name: str) -> dict:
    return json.loads((ios / f"{name}.xctestplan").read_text(encoding="utf-8"))


def plan_target(name: str) -> dict:
    return plan(name)["testTargets"][0]


classes = {c for c in parents if is_test(c)}
audit = set(plan_target("UsoolA11y").get("selectedTests", []))
skipped = set(plan_target("UsoolUITests").get("skippedTests", []))
ui_selected = plan_target("UsoolUITests").get("selectedTests")
problems = []
if ui_selected is not None:
    problems.append("UsoolUITests.xctestplan must not use selectedTests (it runs everything but the audit)")
problems += [f"{c}: selected by UsoolA11y but not a test class in UsoolUITests" for c in sorted(audit - classes)]
problems += [f"{c}: in the audit but not skipped by test-ui, so it runs in both" for c in sorted(audit - skipped)]
problems += [f"{c}: skipped by test-ui but not in the audit, so it runs in neither" for c in sorted(skipped - audit)]
# The audit is every subclass of CatalogAuditTests (the shard classes): one source of truth in the Swift files.
shards = {c for c in classes if parents.get(c) == "CatalogAuditTests"}
problems += [f"{c}: a CatalogAuditTests shard missing from UsoolA11y.xctestplan, so it runs in neither" for c in sorted(shards - audit)]
problems += [f"{c}: in UsoolA11y.xctestplan but not a CatalogAuditTests shard" for c in sorted(audit - shards)]
# Two shard classes with the same (size, shard) audit the same pages twice and leave another pair unaudited. Read
# both overrides from source; a class whose overrides cannot be read this way is reported, not skipped.
pairs: dict[tuple[str, str], list[str]] = {}
body = re.compile(r"class\s+(\w+)\s*:\s*CatalogAuditTests\s*\{(.*?)^\}", re.M | re.S)
for f in sources:
    for m in body.finditer(f.read_text(encoding="utf-8")):
        shard = re.search(r"class var shard: Int \{\s*(\d+)\s*\}", m[2])
        size = re.search(r"class var size: CatalogAuditTextSize \{\s*\.(\w+)\s*\}", m[2])
        if not (shard and size):
            problems.append(f"{m[1]}: cannot read its (size, shard) from source; write them as `{{ 3 }}` and `{{ .standard }}`")
            continue
        pairs.setdefault((size[1], shard[1]), []).append(m[1])
problems += [f"{', '.join(v)}: the same (size {k[0]}, shard {k[1]}), so that pair is audited twice" for k, v in sorted(pairs.items()) if len(v) > 1]
# Each audit class is one test of up to about 13 minutes on the GitHub runners. A stuck app launch held one for the
# whole 150 minute job (run 52915853200); with a time limit Xcode fails that test and goes on with the next. XCTest
# rounds the limit up to whole minutes, so it is written as one.
options = plan("UsoolA11y").get("defaultOptions", {})
allowance = options.get("defaultTestExecutionTimeAllowance")
if options.get("testTimeoutsEnabled") is not True:
    problems.append("UsoolA11y.xctestplan: testTimeoutsEnabled must be true, so a stuck audit test fails")
if not isinstance(allowance, int) or allowance <= 0 or allowance % 60:
    problems.append(f"UsoolA11y.xctestplan: defaultTestExecutionTimeAllowance must be whole minutes in seconds, not {allowance!r}")
if problems:
    print("UI test split is broken:\n  " + "\n  ".join(problems))
    sys.exit(1)
print(f"UI test split ok: {len(classes) - len(audit)} classes in make test-ui, {len(audit)} audit classes in make test-a11y, none in both or neither.")
