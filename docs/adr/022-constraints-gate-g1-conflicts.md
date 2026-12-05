# ADR 022: Three frozen gate checks amended so that G1 can pass them

## Status
Proposed. Drafted at Josh's request on 5 Dec 2026 ("Yes, draft them"). A request to draft is not approval. The changes lift the `g0-complete` freeze on `tools/verify`, so under CONSTRAINTS.md §4 Josh approves this ADR in writing, merges the branch by hand and moves the tag. Until he does, nothing here is in force.

## Date
5 Dec 2026

## Context
`make verify-g1` reruns the whole G0 gate (`earlier-gates`). Two G0 checks were written for the state of the repo at G0 and contradict what G1 is required to build. One G1 check looks for a coverage entry that Xcode never writes. All three are recorded under H-29 in `docs/HUMAN-PENDING.md`. No threshold in CONSTRAINTS.md changes.

| Check | What it did | Why G1 cannot pass it |
|---|---|---|
| `content-extracted` (G0) | Required exactly 47 files in `content/lessons/` | G1 requires 49 lessons (`content-49`). Lessons 1.1 and 1.2 have no prototype frame and are written from `docs/09` §4. `git diff --name-status g0-complete -- content/lessons` shows exactly two added files, `1.1.md` and `1.2.md` |
| `forbidden-code` (G0) | Failed every `: View` under `ios/Packages/UsoolFeatures/Sources` as "feature screen before G3" | G1-45 and G1-48 put the lesson renderer in `UsoolFeatures/Lesson/Renderer`, and a SwiftUI renderer is made of views. It has 12 such lines |
| `domain-coverage` (G1) | Looked for an `xccov` target named `UsoolDomain` | Xcode links a static package's sources into its test bundle, so the report only has `UsoolDomainTests`. test-runner found no legitimate build arrangement that produces a `UsoolDomain` target |

## Decision

**1. `content-extracted` counts extracted lessons, not all lessons.** Files named `1.1.md` and `1.2.md` are left out of the count. The other files must still number exactly 47.

- Still fails: 46 or 48 extracted lessons, with or without the two spec lessons. Under the old check a tree with 45 extracted lessons plus 1.1 and 1.2 passed (47 files). It now fails.
- Now passes: 47 extracted lessons alone (G0), and 47 plus 1.1 and 1.2 (G1). That both spec lessons exist is enforced by `content-49`, not by this check.

**2. `forbidden-code` leaves out one directory.** Lines under `ios/Packages/UsoolFeatures/Sources/UsoolFeatures/Lesson/Renderer/` are not reported as feature screens.

- Still fails: a `: View` anywhere else under `UsoolFeatures/Sources`, including `Lesson/LessonView.swift` and a sibling directory such as `Lesson/RendererExtras/`.
- Unchanged: the first half of the check (StoreKit, Foundation Models, Clerk and the rest) still applies everywhere, the renderer directory included.

**3. `domain-coverage` falls back to the package's own source files.** `coverage.at_least` first looks for a target of that name, as before. When there is none, it sums `coveredLines` and `executableLines` over every file in the report whose path contains `/ios/Packages/<package>/Sources/`. A file that appears in two bundles is counted once. The 95% threshold is unchanged.

- This is stricter than reading the `UsoolDomainTests` bundle, which also counts the test files (they are nearly 100% covered and would lift the number).
- A package with no source files in the report still fails with "no coverage entry".
- `ui-coverage` (G2) is not affected: the report has a `UsoolUI` target, so the first lookup still answers.

## Why the freeze is lifted
G0's exit criteria were "47 lessons extracted from the prototype" and "no feature screens yet". Both still hold and are still checked. The checks encoded them as "47 files in total" and "no view of any kind in `UsoolFeatures`", which G1's own required deliverables break. The coverage check never could have passed for a static package. None of the three changes lets work through that the criteria were meant to stop.

## Evidence
Run on 5 Dec 2026 in a separate worktree on this branch.

| Check | Before (gate run at `0b7274d`) | After |
|---|---|---|
| `content-extracted` | `49 lesson files, expected 47 extracted` | PASS |
| `forbidden-code` | 12 lines, `feature screen before G3` | PASS |
| `domain-coverage` | `UsoolDomain: no coverage entry in build/coverage/coverage.json` | PASS: 904 of 908 lines (99.56%) in 18 source files, from the 4 Dec 2026 `make test-ios` report |

The "after" results come from the gates run in their light mode (heavy checks report "not run") and from calling each check directly. Eleven new tests in `tools/verify/tests` were written before the change (seven for the two G0 checks, four for the coverage fallback). Seven of them failed first and pass now. The other four pin what must keep failing or keep being left out, and passed throughout. `ruff check` and `mypy --strict` are clean, and the tools suite passes (495 tests, 92.82% coverage).

Not run: the full `make verify-g0` and `make verify-g1` with these changes. They cannot pass before the tag moves, because `guardrails` (G0) and `frozen-gates` (G1) report the three changed files.

## Consequences
- After the merge and the tag move, the expected results are `GATE G0: PASS (29/29)` and `GATE G1: FAIL (18/19)`. `prayer-parity` still needs the recorded fixtures (H-08). These are expectations until the full gates are rerun.
- **G3 will hit `forbidden-code` again.** `verify_g3` requires the screens (`TodayView`, `PathView` and the rest) and reruns G2, G1 and G0, where every one of them is a "feature screen before G3". That needs its own decision before G3 starts. It is not settled here.
- The exemption is a directory. Anything placed in `Lesson/Renderer/` escapes the screen check, so reviewers should keep that directory to the renderer.
- This ADR and ADR 021 together cover all the open gate items of H-29. ST-5 was handled by vendoring (ADR 020).
