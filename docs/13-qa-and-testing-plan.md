# 13 · QA & Testing Plan

**Product:** Usool · **Status:** v2.0 · **Last updated:** 1 Dec 2026
**Owner:** `test-runner` agent (execution), orchestrator (quality bar), Josh (final sign-off)
**Reads with:** 04 PRD (acceptance criteria), ARCHITECTURE.md, 09 Content Spec, 11 UI Kit, AGENTS.md
**v2.0 change:** native iOS (SwiftUI) and FastAPI. Jest, Maestro, Storybook and TalkBack are replaced by Swift Testing, snapshot tests, XCUITest and pytest. Android testing moves to the later Android phase. Case IDs are unchanged except the Edge Function suite, now `API-1` to `API-9`.

---

## 1. What "works and feels right" means for Usool

A new Muslim is often nervous, sometimes alone, and about to perform an act of worship for the first time using our instructions. So quality has six pillars, in priority order:

| # | Pillar | The question we answer before shipping |
|---|---|---|
| 1 | **Religiously correct** | Is every word of Arabic, every ruling and every reference right, and attributed to the right school? |
| 2 | **Correct at prayer time** | Are prayer times, reminders and the qiblah right for this person, here, today, even offline? |
| 3 | **Private** | Does anything personal leave the phone? (It must not.) |
| 4 | **Accessible** | Can someone using VoiceOver or the largest text sizes learn to pray with it? |
| 5 | **Reliable and fast** | Does it open fast and never crash on an older iPhone? |
| 6 | **Feels right** | Does it feel calm, kind and trustworthy, never rushed, judgmental or gamified? |

---

## 2. The quality bar (`CONSTRAINTS.md`)

Written in G0 by the orchestrator with `test-runner` (constraint-driven-development). CI enforces everything marked **CI**. Lowering any number needs Josh's approval and an ADR.

| Dimension | Threshold | Enforced |
|---|---|---|
| Tests written first | Every PR's report names the failing test written before the change | Review |
| Domain logic coverage (`UsoolDomain`) | ≥ 95% lines | CI (`xccov`) |
| UI components (`UsoolUI`) | Every variant has a `#Preview` and a snapshot; ≥ 80% lines | CI |
| Overall app coverage | ≥ 70% lines | CI |
| API coverage (`api/app`) | ≥ 85% lines, ≥ 80% branches | CI (pytest-cov) |
| Content tools coverage (`tools/`) | ≥ 85% lines | CI |
| Disabled or skipped tests (`.disabled`, `XCTSkip`, `pytest.mark.skip`) | 0 | CI |
| New `// swiftlint:disable`, `# type: ignore`, `# noqa`, force unwraps outside tests | 0 without an approved exception comment linking an issue | CI |
| SwiftLint `--strict`, ruff, mypy `--strict` | 0 errors | CI |
| Content validation errors | 0 | CI |
| Stale ReviewRecords on `main` | 0 | CI |
| Em dashes in `content/` or `Localizable.xcstrings` | 0 | CI |
| Colour literals or system font sizes outside `UsoolDesign` | 0 | CI (SwiftLint custom rules) |
| Secrets in repo, history or the `.ipa` | 0 (gitleaks + strings scan) | CI |
| App download size | ≤ 40 MB (App Store Connect estimate, or `.ipa` thinned size) | CI on release builds |
| Launch to Opening first frame | ≤ 0.8 s on iPhone 11 class, release build | Perf job (`XCTApplicationLaunchMetric`) |
| Opening → Today interactive | ≤ 3.0 s | Perf job (signposts) |
| Lesson open | ≤ 300 ms | Perf job |
| Scroll (99 Names, longest lesson) | Hitch time ratio < 5 ms/s | Perf job (`XCTOSSignpostMetric.scrollDecelerationMetric`) |
| Prayer-time parity (device vs API) | ≤ 2 min for every prayer, every city in §4.5, compared as QA §4.5 defines: the API's whole-hour clock error removed first; ʿAsr exceptions only in the suite's named, pinned table of known API differences | CI (recorded fixtures) + nightly (live) |
| Qiblah bearing | ≤ 0.1° from reference values in §4.3 | CI |
| Crash-free sessions (beta, production) | ≥ 99.5% | Sentry alert |
| Accessibility audit (`performAccessibilityAudit()`) | 0 issues on every screen | CI |
| Snapshot regression vs approved baselines | 0 unapproved diffs | CI |

---

## 3. Test levels

```
                 ┌──────────────────────────────┐
                 │  Human: content approval,     │  per lesson, before launch
                 │  usability, field test, beta  │
                 ├──────────────────────────────┤
                 │  Device matrix (manual + UI)  │  before beta, before launch, each release
                 ├──────────────────────────────┤
                 │  XCUITest journeys (8)        │  every PR (smoke: E2E-1, 5, 7), nightly (full)
                 ├──────────────────────────────┤
                 │  Snapshot tests (UsoolUI +    │  every PR
                 │  screens)                     │
                 ├──────────────────────────────┤
                 │  API tests (pytest)           │  every PR
                 ├──────────────────────────────┤
                 │  Content tests (pytest)       │  every PR
                 ├──────────────────────────────┤
                 │  Unit (Swift Testing), static │  every PR, every save
                 └──────────────────────────────┘
```

**How tests are written:** test-first for every task. The failing test goes in the same PR as the change, and the PR report shows it failing before and passing after.

---

## 4. Automated suites

Case IDs are stable; reference them in PRs and bug reports.

### 4.1 Static checks (every PR)
- `ST-1` Swift 6 language mode with strict concurrency; build with zero warnings in `UsoolDomain`, `UsoolDesign` and `UsoolUI` (`-warnings-as-errors`).
- `ST-2` SwiftLint `--strict` including custom rules: no `Color(red:` or hex initialisers outside `UsoolDesign`, no `.font(.system(size:` outside `UsoolDesign`, no font size under 12, no `Text("literal")` with user-facing English outside previews and tests (strings must come from the String Catalog), no `print(`. Ruff and mypy `--strict` for `api/` and `tools/`.
- `ST-3` gitleaks on the diff and history, plus a strings scan of the built `.ipa` for the islamicapi key pattern and `api_key=`.
- `ST-4` Dependency review: a new Swift package or Python dependency requires an ADR reference in the PR; `pip-audit` clean.
- `ST-5` Package graph: `UsoolDomain` has no dependencies but Foundation; `UsoolUI` depends only on `UsoolDesign` (a script reads `Package.swift` files).

### 4.2 Content tests (`tools/build_content`, pytest, every PR)
| ID | Test |
|---|---|
| `CT-1` | Schema valid for every file (Pydantic) |
| `CT-2` | Counts: 7 stages, 49 lessons, 12 essential, 58 words (16/25/17), 99 Names, 3 tour profiles × 8 stops, 12 prayer steps, 9 wudu steps, 12 check-ins with 3 questions each |
| `CT-3` | Every `wordIds` entry exists; every `next.lessonId` exists; no orphan lessons; Path order is a single sequence per stage |
| `CT-4` | Every `quran` block's Arabic equals the pinned Uthmani snapshot for its reference, byte for byte |
| `CT-5` | Every `phrase` block with Arabic has transliteration and English |
| `CT-6` | Every `schoolDiff` covers all four schools exactly once |
| `CT-7` | Every lesson with a ruling has `followsSchool` set and the standard footer |
| `CT-8` | Style lint: no em dashes; "the Prophet" followed by ﷺ; banned placeholders (`[`, `TBD`, `Lorem`, `TODO` outside comments) |
| `CT-9` | Every lesson has a ReviewRecord whose `contentHash` matches the current file |
| `CT-10` | Each check-in's `answer` index is within range and its `why` text is non-empty |
| `CT-11` | Prototype parity: plain text of the 47 extracted lessons in the built pack equals the prototype text (whitespace-normalised), except changes listed in an allowlist with a ReviewRecord |
| `CT-12` | Content pack manifest SHA-256 matches the pack; schema version supported |
| `CT-13` | The Swift `Codable` models decode the real pack (Swift Testing, in `UsoolContent`), and `content-schema.json` matches the committed copy |

### 4.3 Domain unit tests (`UsoolDomain`, Swift Testing, every PR)

All tests inject `now`, `TimeZone` and `Calendar`. Parameterised `@Test(arguments:)` for tables.

**Prayer selection**
| ID | Given | Expect |
|---|---|---|
| `PR-1` | Toronto, 29 Nov 2026, 13:00 local, school maliki | Next = ʿAsr 2:24 PM |
| `PR-2` | Same, school hanafi | Next = ʿAsr 3:01 PM; description shows standard 2:24 PM |
| `PR-3` | 18:30 local (after ʿIshaʾ 6:08 PM) | Next = tomorrow's Fajr |
| `PR-4` | 23:59:59 → 00:00:00 | Ticks and dhikr reset; next prayer unchanged (Fajr) |
| `PR-5` | Toronto, DST start (14 Mar 2027) and end (7 Nov 2027) | All times shift correctly; no duplicate or missing prayer |
| `PR-6` | Avoid windows, 29 Nov 2026 | Sunrise 7:29 to 7:44, Before noon 11:56 to 12:06, Sunset 4:28 to 4:43 |
| `PR-7` | Device time zone changes (Toronto → Vancouver) | Times recomputed for the new location and time zone; notifications plan rebuilt |
| `PR-8` | Iqaluit, 21 Jun 2027 | High-latitude rule applied; no undefined Fajr/ʿIshaʾ; UI shows rule note |
| `PR-9` | API payload missing a date | That date filled from device calculation, marked `source = device` |

**Notifications plan**
| ID | Given | Expect |
|---|---|---|
| `NT-1` | 12 days, all prayers on | Exactly 60 notifications, chronological, none in the past |
| `NT-2` | Fajr off, quiet hours 22:00 to 05:00 | No Fajr; none inside quiet hours |
| `NT-3` | Prefs unchanged | Diff = no changes (no churn) |
| `NT-4` | Location change | All future notifications replaced |
| `NT-5` | DST boundary within window | Correct local fire times |

**Qiblah** (reference values computed with the great-circle formula, Kaʿbah 21.4225 N, 39.8262 E, R = 6371 km)
| ID | City (lat, lon) | Bearing | Distance |
|---|---|---|---|
| `QB-1` | Toronto (43.6532, −79.3832) | **54.6°** | **10,496 km** (matches prototype) |
| `QB-2` | Montreal (45.5019, −73.5674) | 58.7° | 9,998 km |
| `QB-3` | Vancouver (49.2827, −123.1207) | 16.7° | 11,974 km |
| `QB-4` | Edmonton (53.5461, −113.4938) | 25.3° | 11,293 km |
| `QB-5` | Iqaluit (63.7467, −68.5170) | 64.3° | 8,738 km |
| `QB-6` | New York (40.7128, −74.0060) | 58.5° | 10,306 km |
| `QB-7` | Los Angeles (34.0522, −118.2437) | 23.9° | 13,424 km |
| `QB-8` | London (51.5072, −0.1276) | 119.0° | 4,794 km |
| `QB-9` | Cape Town (−33.9249, 18.4241) | 23.4° | 6,558 km |
| `QB-10` | Jakarta (−6.2088, 106.8456) | 295.2° | 7,920 km |
| `QB-11` | Sydney (−33.8688, 151.2093) | 277.5° | 13,236 km |
| `QB-12` | Medina (24.4686, 39.6142) | 176.3° | 339 km |
| `QB-13` | At the Kaʿbah (21.4225, 39.8262) | Defined (no NaN); UI says "You're at the Kaʿbah" | 0 km |
| `QB-14` | Toronto bearing 54.6°, heading 45° | "Turn right 10°", not aligned | Heading 52° → aligned (difference ≤ 5°) |
| `QB-15` | Heading 350° → 10° | Dial rotates +20°, not −340° | n/a |

**Zakat** (gold 14,223.36, silver 1,192.01 CAD)
| ID | Amount | Expect |
|---|---|---|
| `ZK-1` | 8,000 | "Above silver, below gold", $200.00 |
| `ZK-2` | 20,000 | "Above both nisab levels", $500.00 |
| `ZK-3` | 1,000 | "Below the nisab", $0.00 |
| `ZK-4` | 1,192.01 / 14,223.36 exactly | At-threshold counts as above (≥) |
| `ZK-5` | "", "abc", "-5", "1,000.50" | Empty/invalid → 0 and "Below the nisab"; locale separators parsed |

**Check-in reducer**
| ID | Sequence | Expect |
|---|---|---|
| `CI-1` | start → pick correct → next → pick wrong → next → pick correct → results | Score 2 of 3; verdicts "That's right." / "Not quite. Here's why:" |
| `CI-2` | Pick twice on one question | Second pick ignored |
| `CI-3` | Try again | index = 0, picked = nil, score = 0 |
| `CI-4` | Last question | Button label "See results" |

**Progress and Path**
| ID | Test |
|---|---|
| `PG-1` | Dimensions: Islam = Stages 3+6+7 ÷ 25; Iman = 1+2+5 ÷ 19; Ihsan = 4 ÷ 5 |
| `PG-2` | Continue lesson: in-progress first; else next in Essentials order (start `new`) or Path order |
| `PG-3` | Essentials filter returns exactly the 12 essential lessons, grouped by stage, stages without essentials hidden |
| `PG-4` | Stage badge states: none / partial / complete |
| `PG-5` | Tour profile for each start point returns the prototype's intro, continue card and three start lessons |

**Opening**
| ID | Test |
|---|---|
| `OP-1` | `shouldShow` on cold start: true; on resume < 30 min: false; resume ≥ 30 min: true |
| `OP-2` | Route after max(2.0 s, data ready), hard cap 3.0 s; tap advances after ≥ 0.5 s |

### 4.4 Component tests (`UsoolUI`, every PR)
For every component: a snapshot per variant and state (light appearance) at default text size and at AX3; interaction tests for behaviour (closures fire; disabled blocks interaction); accessibility checked in tests (label, traits such as `.isButton` and `.isSelected`, value, hint where needed); Arabic views carry `accessibilitySpeechLanguage = "ar"` and right-to-left layout. Snapshots use swift-snapshot-testing (pointfreeco) with a fixed device size, scale and locale.
Special cases: `AnswerOption` posts a VoiceOver announcement for correct/wrong; `DhikrCounter` wraps 10 → 0 and triggers `.sensoryFeedback`; `PrayerTick` toggles and exposes `.isSelected`; `QiblahDial` short-way rotation; `PhraseBlock` with Show Arabic off hides Arabic and shows the reveal link; `NotesLockGate` shows "Locked" until the injected authenticator succeeds.

### 4.5 Prayer-time parity (CI with recorded fixtures; nightly live)
Cities: Toronto, Montreal, Vancouver, Edmonton, Halifax, Iqaluit, New York, Chicago, Houston, London, Birmingham, Paris, Istanbul, Cairo, Riyadh, Makkah, Jakarta, Kuala Lumpur, Sydney, Cape Town, Lagos.
Dates: 29 Nov 2026 (prototype day), 21 Mar 2027, 21 Jun 2027, 21 Dec 2027, both 2027 DST boundaries for North American and European cities, and a Ramadan day (≈ 20 Feb 2027).
Methods: ISNA (2) for North America; Muslim World League elsewhere unless Josh decides otherwise; both ʿAsr schools.
Pass (restated 8 Dec 2026, Josh, H-36 (c)): where the API's sunrise, Zuhr and Maghrib are each 55 to 65 min from the device's, the same way, the API wrote that day a whole hour off the wall clock and its clocks are moved by exactly 60 min before comparing (the rule the app uses, `WholeHourShift`); the set of such city-days is pinned by name. Then the device is within ±2 min of the API for every prayer. The only exceptions are ʿAsr on the city-days named in the suite's table of known API differences, each with its gap pinned exactly and each allowed only while an independent sun model puts the device within 35 s of the true ʿAsr and the API more than a minute from it; entries are added only with Josh's approval. The recorded Toronto 29 Nov 2026 day equals the prototype exactly: Fajr 6:04, Sunrise 7:29, Zuhr 12:06, ʿAsr 2:24 (Hanafi 3:01), Maghrib 4:43, ʿIshaʾ 6:08.
Fixtures are recorded once from the live API by `backend-builder` (a script in `api/tests/fixtures/record.py`, run by Josh with the key) and committed as JSON; `formulas-engineer` reads them in Swift tests.

### 4.6 API tests (`api/tests`, pytest + respx, every PR)
| ID | Test |
|---|---|
| `API-1` | Valid request → response matches the Pydantic response model; upstream called once per uncached date |
| `API-2` | Second identical request → served from the Postgres cache, zero upstream calls |
| `API-3` | Invalid lat/lon/days/method/school → 422 with no upstream call |
| `API-4` | Upstream 5xx, timeout or a payload that fails the upstream Pydantic model → 502 with `Retry-After`; no cache write; Sentry event without the query |
| `API-5` | Rate limit: 61st request in a minute from one IP → 429 (slowapi) |
| `API-6` | Logs contain no query string, coordinates, IP or API key (caplog assertions) |
| `API-7` | `report-content` rejects > 1000 chars and bodies over 8 KB, strips HTML, stores no IP |
| `API-8` | RLS: with the `anon` key, every table returns zero rows and every insert fails; the server role can do what the routes need (runs against `supabase start`) |
| `API-9` | `/directory` returns only active partners verified within 12 months; no request parameter accepts a location |

### 4.7 Local data tests (`UsoolData`, Swift Testing with an in-memory container)
`DB-1` fresh install creates all 10 models · `DB-2` every migration stage upgrades from every previous released schema with data preserved (stores written by the previous app version are committed as fixtures) · `DB-3` a failed migration leaves the old store intact and the app reads content read-only · `DB-4` Export my data produces valid JSON with all user models and nothing else · `DB-5` Reset deletes all user models and settings except the analytics choice.

### 4.8 E2E journeys (XCUITest; smoke on every PR, full nightly on iPhone 17 and the smallest supported simulator)

The UI test target launches the app with launch arguments that swap `UsoolPlatform` live implementations for mocks: a fixed clock, a mock location (Toronto), a scripted heading stream, a mock notification center that records requests, a mock authenticator, and a local API base URL served by `mock_upstream`.

| ID | Journey | Key assertions |
|---|---|---|
| `E2E-1` | **First run, just took shahadah:** fresh install → Opening auto-advances → Welcome (new, unsure, intention) → tour (8 stops) → Today → allow location (mocked Toronto) | Opening shown 2 to 3 s; Path defaults to Essentials; Continue = Wudu; next prayer card correct |
| `E2E-2` | **Learn and do:** Today → Continue → Wudu (scroll to end) → Next → … → How to pray → step 12 → "pray now" bridge (mock time inside ʿAsr) → Large steps → finish → mark ʿAsr | Lessons completed; ʿAsr tick filled; "May God accept it from you." |
| `E2E-3` | **Check-in:** open 2.1 → Check your understanding → answer 3 → results → Try again | Matches CI-1 to CI-4 behaviour |
| `E2E-4` | **Qiblah:** Prayer tab → qiblah card → compass (mock heading stream 0 → 60°) | "Turn right" → "You're facing the qiblah" at 50° to 59°; manual dial works with the heading mock off |
| `E2E-5` | **Offline:** network mock offline after first run → terminate → relaunch → Today, Path, lesson, Words, Names, Prayer | Everything renders; times show "Calculated on your phone" only where the cache is missing |
| `E2E-6` | **Settings:** change school to Hanafi → Today ʿAsr updates; turn off Fajr reminder → recorded schedule updated; turn on notes lock (mock Face ID success) → note shows "Locked" after backgrounding; Reset progress → Welcome on next launch | |
| `E2E-7` | **Returning user:** 2nd launch → Opening → Today (no Welcome) | |
| `E2E-8` | **Deep link:** `usool://lesson/3.3` and `usool://words/islam/wudu` | Correct screen, word highlighted |

Every journey calls `XCUIApplication().performAccessibilityAudit()` on each new screen it reaches.

### 4.9 Snapshot regression (every PR)
- Every `UsoolUI` component variant and every screen state, on iPhone 17 (402 pt) and iPhone SE 3rd generation (375 pt), at default text and AX3; screens also at AX5 from G4.
- **Prototype fidelity baselines:** for each screen, a reference image exported from the prototype frame. The first app snapshot is compared side by side by the orchestrator and approved as the baseline; after that, any pixel diff above the tolerance (0.1%) fails CI until a design-approved re-record.
- Snapshots are recorded on one pinned simulator runtime in CI so fonts and rendering don't drift between machines. Locally the runtime is the Makefile's `SIM_RUNTIME` (iOS 26.5); every simulator target (`make test-ios`, `test-ui`, `test-a11y`, `snapshots`) runs on a temporary simulator made for that run and deleted afterwards, takes a lock so two runs never share `build/`, and refuses to start when memory is short. `IOS_WORKERS` and `UI_WORKERS` (simulators at once) both default to 1; on the 16 GB Mac a second simulator thrashes. The Xcode differs between the two: this Mac has Xcode 27.3 (27C47), CI has Xcode 26.6, both with the same iOS 26.5 runtime, so only a CI run proves Xcode 26.6.

---

## 5. Device matrix

| Device | OS | Why |
|---|---|---|
| iPhone 17 | iOS 26 latest | Current flagship size (402 pt) |
| iPhone 15 | iOS 26 | Closest to the prototype's 390 pt frames |
| iPhone SE (3rd generation) | iOS 26 | Smallest width 375 pt, Touch ID, small battery |
| iPhone 11 or iPhone SE (2nd generation) | iOS 26 | Oldest supported hardware; performance budget device |
| One iPhone with a known poor magnetometer reading (or a case with a magnet) | any | Compass failure paths |

Run per release: E2E-1 to E2E-8 on all; manual exploratory 30 min per device; text size at AX5; Bold Text on; Reduce Motion on; Dark system appearance (app stays light, no broken colours); Low Power Mode; low storage; Face ID enrolled and not enrolled.

---

## 6. Accessibility testing

**Automated:** `performAccessibilityAudit()` in every XCUITest journey with 0 issues (contrast, element detection, hit region, clipped text, Dynamic Type, traits); accessibility values checked in component tests; snapshots at AX3 and AX5.

**Component catalog audit:** `make test-a11y` runs the system accessibility audit on every section of every catalog page at the default size, AX3 and AX5 (36 shard classes, about 2 hours on one simulator), with only the approved exceptions allowed and a stale exception a failure. It has its own target, test plan (`UsoolA11y`) and result bundle (`build/A11yResults.xcresult`); `make test-ui` runs every other UI test (journeys, harness and pure tests) and `make test-ui` and `make lint` fail if a test class is in neither or in both (`ios/Scripts/check-ui-test-split.py`). The a11y-audit job in `.github/workflows/ios.yml` and `make ci` run it.

**One build, every suite:** `make test-all` takes the run lock and one temporary simulator, builds once (`build-for-testing`), then runs the `Usool`, `UsoolUITests` and `UsoolA11y` plans on that build one after the other, keeps going after a failing suite, and prints one summary (also `build/test-all-summary.txt`): per suite the wall time and counts, every failing test with its message, every audit finding (class, page, size, section, part, message). It writes the same result bundles and `build/coverage/coverage.json` as the single targets, which stay as they are for the gates. `SUITES="ios ui a11y"` picks suites; `ONLY="ClassA,ClassB"` reruns just those classes (a suite name in `ONLY` selects the whole suite). Scripts: `ios/Scripts/test-all.sh`, `test-all-plan.py`, `test-all-summary.py`.

**Manual scripts** (in `docs/a11y-scripts.md`, run with VoiceOver on a real iPhone before beta and before launch):

| Script | Pass when a VoiceOver user can… |
|---|---|
| A11Y-1 First run | Hear the dedication, complete Welcome, skip or finish the tour, reach Today |
| A11Y-2 Prayer times | Hear the next prayer and all five times, mark a prayer, undo it |
| A11Y-3 Wudu | Navigate the 9 steps by heading (rotor), hear Essential/Recommended, hear the duʿaʾ in Arabic then transliteration and meaning |
| A11Y-4 Prayer walkthrough | Move step to step, hear the posture, Arabic, transliteration, English; use Large steps |
| A11Y-5 Qiblah | Get turn instructions by voice without seeing the dial; hear "You're facing the qiblah" |
| A11Y-6 Check-in | Answer questions and hear the verdict and explanation |

Plus: AX5 text on every screen (no truncation, no overlap, no horizontal scroll); Full Keyboard Access and Switch Control focus order; colour contrast spot-check with the token table; Reduce Motion (Opening bar static, dial without animation, no toast slide); Voice Control can reach every button by its visible label.

---

## 7. Security and privacy testing

| ID | Test | Method |
|---|---|---|
| `SP-1` | No secrets in the `.ipa` | Unzip release builds; scan the binary strings and resources |
| `SP-2` | Network traffic contains only rounded coordinates (2 dp) to `/prayer-times` and `/fasting`, no device IDs, no intention or reflection text; `/directory` gets no location | Run all journeys through a TLS-intercepting proxy on a test device; inspect every request |
| `SP-3` | Analytics off by default; nothing sent to PostHog before opt-in, and nothing queued is sent after opt-out | Automated: `UsoolPlatformTests` `AnalyticsConsentTests` (the client against `RecordingRequestSender`; a build without a project token gets a client that never sends). Manual, once a live sender exists (H-41 (12)): proxy log on fresh install |
| `SP-4` | After opt-in, events match the schema in 10 Onboarding §6 exactly (`school` not sent, H-41 (6)); no IP property, GeoIP off, no person profile, no `identify` call; one random id, replaced on reset | Automated: `UsoolPlatformTests` `AnalyticsEventSchemaTests`, and `AnalyticsBatchTests` (including `optOutDuringFlush`, `resetDuringFlush`, `failureDropsRestOfFlush`, `versionPattern`). Manual, once a live sender exists: PostHog live events view + proxy, and the project's IP setting set to discard (H-41 (4), H-11) |
| `SP-5` | Sentry events contain no intention, reflection text, coordinates, time zone, installation id or device name; only declared-shape fields leave the phone (ADR 026 §3.2) | Automated: `UsoolPlatformTests` Crash suites (`CrashScrubberTests`, `CrashScrubberShapeTests`, `CrashScrubberLocationTests`, `CrashScrubberImageTests`, `CrashScrubberBackstopTests`: planted text and coordinates in every field, a near miss in every registered context key, backstop and registry mutations turn tests red). Manual, once a live reporter exists (H-41 (2), (3)): trigger a test crash on a screen with notes, then inspect the event JSON in Sentry and the proxy log |
| `SP-6` | API abuse: fuzz inputs, oversize bodies, rate limit | Automated (API suite + Schemathesis against openapi.json) + manual |
| `SP-7` | Store declarations match observed behaviour | Compare SP-2 to SP-5 with the privacy label and `PrivacyInfo.xcprivacy` |
| `SP-8` | Location permission is When In Use only; no background modes for location; purpose strings match Content Spec §7.5 | Inspect Info.plist and entitlements |
| `SP-9` | Notes lock: notes are not readable in the app switcher snapshot or by VoiceOver while locked; the store file uses complete file protection | Platform part, automated: `UsoolPlatformTests` `BiometricsTests` (only a successful evaluation unlocks: `successOnly`, `cancellation`, `failuresAndUnavailable`, `noErrorUnlocks`; `emptyReason`, `otherPreflightFailure`). Gate and snapshot: unit test of `NotesLockGate` (G2-21, not built yet). File protection: `UsoolDataTests` `FileProtectionTests` (`realFileSystem` on a device, H-32). Manual on device |

---

## 8. Performance testing

Measured on iPhone 11 class hardware (or the oldest available) and iPhone SE with release builds, 5 runs each, median reported, using XCTest metrics in a dedicated performance test plan:
- Launch to Opening first frame (`XCTApplicationLaunchMetric`); Opening to Today interactive (signpost); warm start.
- Lesson open time for the longest lesson (5.4) and the prayer walkthrough.
- Scroll hitches: 99 Names, Words, 5.4, Schools compared.
- Memory after 10 minutes of navigation (no growth > 20%; `XCTMemoryMetric`).
- Energy: qiblah screen with the heading running for 5 minutes (Xcode Organizer energy report and Instruments; < 2% battery on reference devices).
- Notifications rescheduling time (< 1 s).

Budgets in §2. A PR that regresses a budget by > 10% is blocked.

---

## 9. Religious content QA (human)

1. **Content approval of every lesson** before launch: `code-reviewer`'s source check, then Josh's approval (Content Spec §6.3). There is no separate scholar review (decision log, 1 Dec 2026). Launch gate: 49/49 approved.
2. **Four-school source check:** `code-reviewer` checks each school's rows on every `schoolDiff` and both Schools compared pages against that school's sources in Content Spec §6.1.
3. **Arabic proofread on device:** a fluent reader checks every Arabic block as rendered (Amiri shaping, vowel marks, line breaks at default and AX5 text) on two iPhones of different widths. Rendering bugs can change meaning even when the source text is right.
4. **Recitation check:** transliteration of al-Fatihah, al-Ikhlas, the tashahhud and the Abrahamic prayer read aloud by a teacher against the Arabic.
5. **Prayer-time sanity:** compare app times with two local masjids' published timetables for one week (Toronto) and note systematic differences (they may use different methods; document, don't "fix" silently).
6. **Content reports** after launch: triaged within 72 h; ruling questions escalated to Josh; corrections shipped as a verified content pack within 24 h of approval.

---

## 10. "Feels right" review

Things automated tests can't catch, checked by people:

| Check | How | Pass |
|---|---|---|
| **Tone audit** | Josh + one convert read every string in `Localizable.xcstrings` and every lesson intro | No line feels preachy, judgmental, salesy or rushed; no guilt language |
| **First-prayer field test** | On each reference device, a tester prays a real prayer at its real time using only the app: wudu guide at the sink, Large steps on the floor, qiblah with the compass | Completed without help; screen stayed awake; nothing confusing |
| **Opening timing** | 20 cold launches per device | Dedication readable every time; never feels like a delay (2 to 3 s) |
| **Haptics and motion** | Hands-on review | Compass haptic once per alignment; no other surprise vibration; Reduce Motion respected |
| **Moments** | Mark first prayer, finish a check-in 3/3 and 1/3, complete Essentials | Messages appear once, read warmly, never repeat annoyingly |
| **Notification feel** | One week with reminders on | Arrive on time, never doubled, never at night inside quiet hours, copy calm |
| **Usability sessions** | 8 new Muslims (Onboarding §8) | All reach step 12 of the walkthrough unaided; nobody reports feeling judged |
| **Fidelity** | Side by side with the prototype frames | Same hierarchy, spacing, colours and copy, except PRD §9 deviations |

---

## 11. Bugs

### 11.1 Severity
| Level | Definition | Examples | Response |
|---|---|---|---|
| **P0** | Religious inaccuracy, wrong prayer time or qiblah, privacy leak, crash on launch, data loss | Wrong vowel in al-Fatihah; ʿAsr an hour off; coordinates sent unrounded | Stop the line; fix within 24 h (content via a verified pack; code via an expedited App Review request) |
| **P1** | Core journey broken or inaccessible | Can't mark a prayer; VoiceOver can't reach step 5 | Fix before the next build |
| **P2** | Feature degraded, workaround exists | Names jump-to doesn't scroll exactly | Fix this release |
| **P3** | Cosmetic | 2 pt misalignment | Backlog |

### 11.2 Bug report template
```markdown
**ID / Title:**  **Severity:** P0 to P3  **Case ID:** (e.g. PR-2, E2E-4)
**Device / iOS / app version / content version:**
**Steps:** 1… 2… 3…
**Expected:**   **Actual:**
**Evidence:** screenshot / video / log (no personal data)
**Prototype frame (if UI):**
**Failing test that reproduces it:** (test-runner adds this)
```

---

## 12. Release testing

### 12.1 Before closed beta (5 Jan 2027)
- [ ] All CI suites green; P0 = 0, P1 = 0
- [ ] E2E-1 to E2E-8 on the device matrix (simulators) and one real iPhone
- [ ] A11Y-1 to A11Y-6 with VoiceOver
- [ ] SP-1 to SP-5
- [ ] Essentials lessons (12) approved
- [ ] First-prayer field test on 2 devices

### 12.2 Launch gate (22 Jan 2027)
- [ ] Everything in 12.1, re-run on the release candidate
- [ ] 49/49 lessons, 58 words, 99 Names, 12 check-ins approved (CT-9 green)
- [ ] Performance budgets met on the oldest supported iPhone
- [ ] SP-1 to SP-9; App Store privacy label and privacy manifest final
- [ ] Usability: 8 sessions done, all P1 findings fixed
- [ ] Beta: crash-free ≥ 99.5%, activation measured, all beta P0/P1 closed
- [ ] Tone audit and fidelity review signed by Josh
- [ ] Rollback plan tested: previous build ready to re-submit, content pack rollback to the bundled pack, API rollback to the previous container image

### 12.3 Every release after launch
Full CI + nightly journeys green · regression on 3 devices (iPhone SE, iPhone 15, oldest supported) · any lesson changed has a fresh ReviewRecord · changelog reviewed for user-facing copy.

---

## 13. Closed beta

- **Who:** 30 to 50 testers through 3+ GTA convert-care partners; 5 born-Muslim reviewers.
- **How:** TestFlight (external testing group, a public link per partner); analytics opt-in encouraged but not required. Testers need an iPhone on iOS 26.
- **Feedback:** in-app "Report an issue", TestFlight screenshot feedback, a short form after day 3 and day 14 ("What confused you? What helped most? Did anything make you feel bad?"), and a WhatsApp group run by a partner coordinator (not by the app).
- **Exit:** activation ≥ 50% among opted-in testers; no open P0/P1; at least 10 testers have prayed with the walkthrough.

---

## 14. After launch

- Daily for the first two weeks: Sentry crash-free rate, API error rate, API/device drift events, content reports.
- Weekly: activation funnel, North Star (Weekly Practising Learners), notification opt-outs, App Store reviews (reply to every review in the first month).
- Monthly: prayer-time parity spot check in 5 cities; re-verify partner directory entries older than 12 months.
