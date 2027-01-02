# ADR 027: G0's `forbidden-code` no longer fails the G3 screens

## Status
Accepted (2 Jan 2027). Josh chose the change in chat on 2 Jan 2027 ("Drop the screen half", HUMAN-PENDING H-65), asked for this draft the same day, and approved it in chat ("Approve ADR 027"). The change lifts the `g0-complete` freeze on `tools/verify` (CONSTRAINTS.md §4). Merging this branch and moving the tag are his.

## Date
2 Jan 2027

## Context
`make verify-g3` reruns G2, G1 and G0 (`earlier-gates`). G0's `forbidden-code` has two halves:

1. Forbidden code anywhere in `ios/**/*.swift` and `api/**/*.py`: `import StoreKit`, `import FoundationModels`, `Clerk`, `SKPaymentQueue`, `LanguageModelSession` (CLAUDE.md §7: no payments, no AI chat, no account).
2. Every `: View` under `ios/Packages/UsoolFeatures/Sources`, reported as "feature screen before G3", apart from `Lesson/Renderer/` (ADR 022).

G3's own `screens` check requires `TodayView`, `PathView`, `CheckInView` and the rest. So the second half fails every screen G3 must build. At `cd9f9628` on `claude/usool-phase-g3-screens` it reported 23 lines, in 21 files (AppRootView, MainTabsView, TodayView, PathView, LessonView, PrayerView, QiblahView, SettingsView and the others). ADR 022 said this would happen: "G3 will hit `forbidden-code` again… That needs its own decision before G3 starts."

## Decision
**The screen half is removed.** `forbidden_code` keeps only the forbidden-code patterns, unchanged, over the same files. The `LESSON_RENDERER` exemption from ADR 022 goes with it, since nothing reads it now.

- Still fails: every forbidden pattern, in a feature screen, in the lesson renderer, in any other package, and in `api/`.
- Now passes: any SwiftUI view in `UsoolFeatures`.
- Alternative not chosen: keep the screen rule when `verify-g0` runs on its own, and skip it when a later gate reruns G0. A standalone `make verify-g0` would then fail for good after G3, with no way to pass it.

## Why the freeze is lifted
"No feature screens yet" was one of G0's exit criteria. It held when `g0-complete` was tagged, and the tag records that. Like the ADR 022 checks, the rule was written for the state of the repo at G0, and it contradicts what G3 is required to build. The forbidden-code half is a product guardrail for every phase, so it stays as it was.

## Evidence
On branch `gate-amendment/h65-forbidden-code`, based on `g0-complete` (a183b26f).

- The tests came first. `tools/verify/tests/test_g0_forbidden_code_g3.py` has 32 tests:
  - the G3 screens pass;
  - each of the 5 patterns fails in each of 5 screens, renderer included (25 tests);
  - each of the 5 patterns fails in another package (5 tests);
  - the API is still checked.

  Before the change, 21 of them failed with the "feature screen before G3" line: the screens test, plus 4 non-renderer screens × 5 patterns.
- One ADR 022 test, `test_a_feature_screen_outside_the_renderer_still_fails`, asserted the rule this ADR removes, so it was deleted. The other ADR 022 tests are unchanged and still pass, including "forbidden imports still fail inside the renderer".
- After the change: `uv run pytest` in `tools/` passes 534 tests, with coverage 93.01% (the minimum is 85%). ruff check and mypy are clean. `ruff format --check` flags `verify_g0.py:67`, which was already there at `g0-complete`; it was left alone.
- `forbidden_code` run against the G3 branch's tree returns no problems. The unchanged check reports 23 lines there.

Not run: the full `make verify-g0` to `verify-g3` with this change. They cannot pass before the tag moves, because `guardrails` (G0) and `frozen-gates` (G1 to G3) report the changed files.

## Consequences
- After approval, the merge and the tag move: G0's `forbidden-code` passes on the G3 branch. The other open G3 items are in HUMAN-PENDING (H-61, H-65).
- Nothing in G0 now stops a feature screen being written early. From G3 on, that is the intended state.
- The G3 branch has to merge this branch (or the tag's new commit) so that its `tools/verify` matches the tag again.
