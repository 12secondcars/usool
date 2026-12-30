#!/usr/bin/env python3
"""Decides what `make test-all` runs. Prints JSON: {"suites": [...], "classes": {suite: ["Target/Class", ...]}}.

    test-all-plan.py "<SUITES>" "<ONLY>"

A word of ONLY that is a suite name (ios, ui, a11y) selects that whole suite. Any other word is a test class, or
Target/Class, and limits the suite it belongs to: a class in ios/UsoolUITests belongs to a11y if UsoolA11y.xctestplan
selects it and to ui otherwise; any other class belongs to ios, in the test target whose sources declare it.
"""
import json, re, sys
from pathlib import Path

ORDER = ["ios", "ui", "a11y"]
root = Path(__file__).resolve().parent.parent.parent
words = lambda s: [w for w in re.split(r"[\s,]+", s) if w]
suites, only = words(sys.argv[1]), words(sys.argv[2])
bad = [s for s in suites if s not in ORDER]
if bad:
    sys.exit(f"test-all: unknown suite {bad} in SUITES (use ios, ui, a11y)")

audit = set(json.loads((root / "ios/UsoolA11y.xctestplan").read_text())["testTargets"][0].get("selectedTests", []))
ui_classes = {m for f in (root / "ios/UsoolUITests").glob("*.swift")
              for m in re.findall(r"^\s*(?:final\s+)?class\s+(\w+)\s*:", f.read_text(encoding="utf-8"), re.M)}

def package_target(cls: str):
    pat = re.compile(rf"^\s*(?:@\w+(?:\([^)]*\))?\s+)*(?:(?:final|public|private|fileprivate)\s+)*(?:struct|class|enum)\s+{re.escape(cls)}\b", re.M)
    for f in sorted(root.glob("ios/**/*.swift")):
        parts = f.relative_to(root).parts
        if "Tests" in parts and pat.search(f.read_text(encoding="utf-8")):
            return parts[parts.index("Tests") + 1]
    return None

whole, classes = set(), {}
for w in only:
    if w in ORDER:
        whole.add(w); continue
    if "/" in w:
        target, cls = w.split("/", 1)
    else:
        cls, target = w, None
    if target == "UsoolUITests" or cls in ui_classes:
        suite, target = ("a11y" if cls in audit else "ui"), "UsoolUITests"
    else:
        suite, target = "ios", target or package_target(cls)
        if target is None:
            sys.exit(f"test-all: cannot find a test class named {cls} (write it as Target/Class)")
    classes.setdefault(suite, []).append(f"{target}/{cls}")
# A suite named as a whole is not limited by classes of the same suite.
for s in whole:
    classes.pop(s, None)
chosen = [s for s in ORDER if s in suites and (not only or s in whole or s in classes)]
json.dump({"suites": chosen, "classes": {s: classes[s] for s in chosen if s in classes}}, sys.stdout)
