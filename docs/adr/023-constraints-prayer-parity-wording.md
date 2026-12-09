# ADR 023: The prayer-time parity constraint says what the restated test checks

## Status
Accepted (9 Dec 2026). Drafted by the orchestrator. Josh approved it in chat the same day ("Approve, apply it"). The change lifts the `g0-complete` freeze on one row of `CONSTRAINTS.md` (CONSTRAINTS.md §4). On his instruction the orchestrator applied the wording and moved the tag.

## Date
9 Dec 2026

## Context
`CONSTRAINTS.md` §1 has this row: "Prayer-time parity (device vs API) | ≤ 2 min for every prayer, every city in §4.5". QA §4.5 defines the comparison, and the parity suite (G1-07, `ios/Packages/UsoolPlatform/Tests/UsoolPlatformTests/Parity/`) enforces it.

On 7 Dec 2026 Josh recorded the real islamicapi.com responses (H-08). They showed that the device cannot be within 2 minutes of the API on every city-day, because on some days the API is the one that is off:

1. **Whole-hour days.** On clock-change days the API gives the whole day in the offset that applied at midnight, and for Vancouver and Edmonton in winter it uses PST and MST where current zone data keeps one offset all year. Its clocks are then 60 minutes off the wall clock. Josh decided the app shows the device's day on such days (H-36 (a), 7 Dec 2026).
2. **ʿAsr at high latitude.** Against an independent ephemeris, on five recorded city-days the API's ʿAsr is 2.6 to 6.1 minutes from the true sun and the device's is within about 30 seconds.

On 8 Dec 2026 Josh approved restating the parity test (H-36 (c), in chat: "Yes, restate it"): remove the API's whole-hour error before comparing, and list the ʿAsr city-days where the API is measurably off by name with each gap pinned. QA §4.5 carries the restated rule since commit `db1b729`. The number, 2 minutes, did not change.

The wording of the `CONSTRAINTS.md` row no longer describes what the test does. Its "Enforced by" cell also names "UsoolDomain parity tests"; the suite is in UsoolPlatform.

## Decision
Reword the row. No number changes.

| | Old | New |
|---|---|---|
| Limit | ≤ 2 min for every prayer, every city in §4.5 | ≤ 2 min for every prayer, every city in §4.5, compared as QA §4.5 defines: the API's whole-hour clock error removed first; ʿAsr exceptions only in the suite's named, pinned table of known API differences |
| Enforced by | `ios.yml` (UsoolDomain parity tests); `tools/verify/verify_g1.py` | `ios.yml` (UsoolPlatform parity suite); `tools/verify/verify_g1.py` |

The same rewording goes into the copy of this row in QA §2 (`docs/13-qa-and-testing-plan.md`), which the `constraints` check requires to carry the same limit.

## Why the freeze is lifted
The row would otherwise state a rule the project no longer applies, in the one file that is meant to be the contract. Nothing is loosened by this edit: the test was restated on Josh's approval on 8 Dec 2026, and this ADR only makes the contract say the same thing.

## Evidence
- The restated suite passes with zero issues in the full gates at `8f01949`: `GATE G1: PASS (19/19)`, `GATE G0: PASS (29/29)`, 801 iOS tests passed, 0 failed, 0 skipped.
- After the whole-hour move, Fajr, sunrise, Zuhr, Maghrib and ʿIshaʾ are within 2 minutes on all 258 recordings with no exception.
- The ʿAsr table has seven entries on five city-days (Iqaluit 2026-11-29 both schools, 2027-02-20 school 1, 2027-03-14 school 1, 2027-11-07 both schools; Paris 2027-10-31 school 1). Each is accepted by the suite only while an independent sun model puts the device within 35 seconds of the true ʿAsr and the API more than a minute from it. Each gap is pinned exactly; a missing, changed, stale or unknown entry fails by name.
- The whole-hour days are pinned by name for the zone data the run has: 28 city-days where Vancouver and Edmonton keep daylight time all year (macOS zone data 2026c), 24 where they move to standard time in winter (the iOS 26.5 simulator).
- Two fresh-context doubt reviews judged the restatement: "an honest restatement, not a weakening".

## Consequences
- `g0-complete` moves to the commit that applies this wording, so `frozen-gates` compares against the reworded row from then on. The tag message records the move. Nothing under `tools/verify/` changes.
- Adding an entry to the ʿAsr table needs Josh's approval each time. The in-test judge makes an entry safe for the device; it does not make it approved.
- The pinned whole-hour days depend on the platform's zone data. A third state (one city changed without the other) fails the suite by name with the zone data version.
