# ADR 024: The G2 gate's `components-80` check reads Code, Preview and Test

## Status
Accepted (14 Dec 2026). Drafted by the orchestrator. Josh chose the columns in chat on 14 Dec 2026 ("Code, Preview, Test", HUMAN-PENDING H-38) and approved this ADR in chat the same day ("Approve, apply it"). The change lifts the `g0-complete` freeze on `tools/verify` (CONSTRAINTS.md §4). On his instruction the orchestrator applied the change `test-runner` prepared on `agent/test-runner/G2-GATE` (`e4f892c`, applied as `3c30758`) and moved the tag.

## Date
14 Dec 2026

## Context
`make verify-g2` runs the check `components-80` (`components_done` in `tools/verify/verify_g2.py`). It splits every row of the docs/11 tracker on `|` and requires ✅ in `cells[2:6]`. A tracker row has eight cells: Component, Variants, Proto, Code, Preview, Test, A11y, Notes. So `cells[2:6]` is Proto, Code, Preview and Test. The check's own failure message says "not Code+Preview+Test+A11y", which would be `cells[3:7]`. The slice and the message disagree by one column.

Two effects follow.

1. **Proto is required, and 15 rows cannot honestly have it.** Proto means "exists in the Claude Design prototype" (11 §1). Twelve components are marked NEW because they are not in the prototype (`SettingsList`, `LessonCompleteToast`, `PermissionPrompt`, `PlacePicker`, `EmptyState`, `ErrorInline`, `OfflineBanner`, `Skeleton`, `Toast`, `ConfirmSheet`, `ReportIssueSheet`, `NotesLockGate`). Three read ⚠️ for a known prototype issue (`LessonTopBar`, `MentorCard`, `NearYouList`). As written, the gate can only print `GATE G2: PASS` if the tracker says something untrue about those rows.
2. **A11y is not read at all.** The backlog phase summary and H-37 name A11y ✅ on every row as the G2 exit. The G2 goal in `BUILD-PROMPT.md` says A11y may be 🟡 until the G4 device checks. The script enforces neither.

No threshold in CONSTRAINTS.md is involved.

## Decision
`components-80` requires ✅ in Code, Preview and Test (`cells[3:6]`), and its failure message names those three columns.

```diff
-        if not all("✅" in c for c in cells[2:6]):
-            problems.append(f"not Code+Preview+Test+A11y ✅: {cells[0]}")
+        if not all("✅" in c for c in cells[3:6]):
+            problems.append(f"not Code+Preview+Test ✅: {cells[0]}")
```

- Still fails: any row with ⬜ or 🟡 in Code, in Preview or in Test, by component name; a tracker with fewer than 80 rows.
- Now passes: a built and tested component whose Proto cell reads `⬜ NEW` or `⚠️`, and a row whose A11y cell is 🟡.
- Unchanged: the row matching, the count of 80, and every other G2 check. The catalog accessibility audit still gates G2 through `a11y-audit` (`make test-ui`) and `catalog-audit`.

The A11y column keeps its definition in 11 §1 (VoiceOver, AX5, Reduce Motion, the catalog audit, a checklist approved by `test-runner`), as Josh decided under H-37 on 13 Dec 2026. Its cells stay 🟡 until that work is done. It is checked at G4, not by the G2 gate. The backlog phase summary line for G2 is reworded to match when this ADR is applied.

## Why the freeze is lifted
The check cannot pass on an honest tracker, and it does not check what its message says it checks. The amendment removes a requirement that was never intended (Proto) and does not add the one the message names (A11y), on Josh's decision. What G2 is meant to prove about each component, that it is built, previewed and tested, is still required of all rows.

## Evidence
Prepared by `test-runner` on 14 Dec 2026 and rechecked by the orchestrator.

- `tools/verify/tests/test_g2_amended_check.py` was written first: 8 cases, all failing against the old code. After the change the verify test suite gives `87 passed`. `ruff` and `mypy --strict` are clean for `tools/`.
- Cases: 80 rows with Code, Preview and Test ✅ pass whatever Proto and A11y say; a row with ⬜ or 🟡 in Code, Preview or Test is named (six cases); 79 rows are reported.
- On the real tracker at `b1d6796` the amended check names exactly the 48 rows that are not built yet and none of the 33 built rows. `LessonTopBar` (⚠️ Proto, built) is no longer named. The old check names 15 rows that could never clear.
- `git diff --stat g0-complete -- tools/verify CONSTRAINTS.md` on the branch shows two files: `tools/verify/verify_g2.py` (2 lines changed) and the new test. CONSTRAINTS.md is unchanged.

## Consequences
- `g0-complete` moves to the commit that applies this change, so `frozen-gates` compares against the amended check from then on. The tag message records the move.
- G2 can close with A11y cells at 🟡. The VoiceOver pass on all 81 rows remains owed before launch (H-37, G4).
- A row could reach G2 exit with a wrong Proto cell and the gate would not notice. Proto is a record of where to copy from, checked in review, not a gate.

## Alternatives considered
- **Code, Preview, Test and A11y (`cells[3:7]`).** Matches the failure message, the backlog summary and H-37's "Blocks" cell. It would hold G2 open until a VoiceOver pass on a real iPhone for all 81 rows. Josh chose not to gate G2 on it.
- **Keep the script and write ✅ under Proto for new components.** Makes the tracker say something untrue. Rejected.
