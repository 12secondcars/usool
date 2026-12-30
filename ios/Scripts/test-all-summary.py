#!/usr/bin/env python3
"""The one summary of `make test-all`: per suite wall time and counts, every failing test with its message, and every
audit finding. Reads the results table the script wrote and each suite's result bundle (xcresulttool).

    test-all-summary.py <results.tsv> <plan.json> <summary file>

Exit 1 if any suite failed, built nothing, or left no readable result bundle.
"""
import json, re, subprocess, sys
from pathlib import Path

rows = [line.rstrip("\n").split("\t") for line in Path(sys.argv[1]).read_text().splitlines() if line] if Path(sys.argv[1]).exists() else []
plan = json.loads(Path(sys.argv[2]).read_text())
out_path = Path(sys.argv[3])
names = {"ios": "Usool plan (make test-ios)", "ui": "UsoolUITests plan (make test-ui)", "a11y": "UsoolA11y plan (make test-a11y)"}

def summary(bundle):
    try:
        return json.loads(subprocess.check_output(["xcrun", "xcresulttool", "get", "test-results", "summary", "--path", bundle], stderr=subprocess.PIPE))
    except Exception as e:  # missing bundle, unreadable bundle
        return {"_error": str(e)}

# "<page> [<size>] section <n> of <m> (<position>): <message>" is how the audit words a finding (CatalogAuditTests).
finding = re.compile(r"^(?P<page>.+?) \[(?P<size>[^\]]+)\] section (?P<section>\d+) of \d+ \((?P<pos>[^)]*)\): (?P<msg>.*)$", re.S)
part = re.compile(r"\bpart (\d+)\b")

lines, failures, findings, bad = [], [], [], False
lines.append(f"{'suite':<34}{'wall time':>11}{'tests':>8}{'passed':>8}{'failed':>8}{'skipped':>9}  status")
ran = {r[0] for r in rows}
for suite in plan["suites"]:
    if suite not in ran:
        lines.append(f"{names[suite]:<34}{'-':>11}{'-':>8}{'-':>8}{'-':>8}{'-':>9}  NOT RUN"); bad = True; continue
    _, status, secs, bundle = next(r for r in rows if r[0] == suite)
    secs = int(secs)
    wall = f"{secs // 3600}h{secs % 3600 // 60:02d}m{secs % 60:02d}s" if secs >= 3600 else f"{secs // 60}m{secs % 60:02d}s"
    if not bundle:
        lines.append(f"{names[suite]:<34}{wall:>11}{'-':>8}{'-':>8}{'-':>8}{'-':>9}  {status.upper()}"); bad = True; continue
    s = summary(bundle)
    if "_error" in s:
        lines.append(f"{names[suite]:<34}{wall:>11}{'-':>8}{'-':>8}{'-':>8}{'-':>9}  NO READABLE RESULT BUNDLE ({status})"); bad = True; continue
    passed, failed, skipped = s.get("passedTests", 0), s.get("failedTests", 0), s.get("skippedTests", 0)
    total = s.get("totalTestCount", passed + failed + skipped + s.get("expectedFailures", 0))
    ok = status == "exit 0" and failed == 0
    bad |= not ok
    lines.append(f"{names[suite]:<34}{wall:>11}{total:>8}{passed:>8}{failed:>8}{skipped:>9}  {'ok' if ok else 'FAILED (' + status + ')'}")
    for f in s.get("testFailures", []):
        text = f.get("failureText", "")
        failures.append((suite, f.get("testIdentifierString") or f.get("testName", "?"), text))
        m = finding.match(text.strip())
        if m and suite == "a11y":
            p = part.search(m["msg"])
            cls = (f.get("testIdentifierString") or "").split("/")[-2] if "/" in (f.get("testIdentifierString") or "") else ""
            findings.append((cls, m["page"], m["size"], m["section"], p[1] if p else "-", m["msg"].strip()))
    if not s.get("testFailures") and failed:
        failures.append((suite, "(the bundle counts failures but lists none)", status))

if failures:
    lines += ["", f"FAILING TESTS ({len(failures)})"]
    for suite, test, msg in failures:
        lines.append(f"  [{suite}] {test}")
        lines += [f"      {l}" for l in (msg.strip().splitlines() or ["(no message)"])]
if findings:
    lines += ["", f"AUDIT FINDINGS ({len(findings)}): class | page | size | section | part | message"]
    lines += [f"  {c or '?'} | {p} | {z} | {sec} | {pt} | {m}" for c, p, z, sec, pt, m in findings]
lines += ["", "RESULT: " + ("FAILED" if bad else "all suites passed")]
text = "\n".join(lines) + "\n"
print("\n==== test-all summary ====\n" + text, end="")
out_path.parent.mkdir(parents=True, exist_ok=True)
out_path.write_text(text)
sys.exit(1 if bad else 0)
