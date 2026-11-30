# 13 · QA & Testing Plan

**Product:** Usool · **Status:** v1.0 · **Last updated:** 29 Nov 2026
**Owner:** qa-automation agent (execution), orchestrator (quality bar), Josh (final sign-off)
**Reads with:** 04 PRD (acceptance criteria), ARCHITECTURE.md, 09 Content Spec, 11 UI Kit, AGENTS.md

---

## 1. What "works and feels right" means for Usool

A new Muslim is often nervous, sometimes alone, and about to perform an act of worship for the first time using our instructions. So quality has six pillars, in priority order:

| # | Pillar | The question we answer before shipping |
|---|---|---|
| 1 | **Religiously correct** | Is every word of Arabic, every ruling and every reference right, and attributed to the right school? |
| 2 | **Correct at prayer time** | Are prayer times, reminders and the qiblah right for this person, here, today, even offline? |
| 3 | **Private** | Does anything personal leave the phone? (It must not.) |
| 4 | **Accessible** | Can someone using VoiceOver, TalkBack or 200% text learn to pray with it? |
| 5 | **Reliable and fast** | Does it open fast and never crash on a cheap Android? |
| 6 | **Feels right** | Does it feel calm, kind and trustworthy, never rushed, judgmental or gamified? |

---

## 2. The quality bar (`CONSTRAINTS.md`)

Written in Phase 0 by the orchestrator (constraint-driven-development). CI enforces everything marked **CI**. Lowering any number needs Josh's approval and an ADR.

| Dimension | Threshold | Enforced |
|---|---|---|
| Domain logic coverage (`packages/domain`) | ≥ 95% lines, ≥ 90% branches | CI |
| UI components coverage (`packages/ui`) | ≥ 80% lines; every variant has a story | CI |
| Overall app coverage | ≥ 70% lines | CI |
| Skipped / focused tests (`.skip`, `.only`) | 0 | CI |
| New `@ts-ignore`, `eslint-disable`, `any` | 0 without an approved exception comment linking an issue | CI |
| Content validation errors | 0 | CI |
| Stale ReviewRecords on `main` | 0 | CI |
| Em dashes in `content/` or `i18n/` | 0 | CI |
| Raw hex outside design tokens | 0 | CI |
| Secrets in repo or JS bundle | 0 (gitleaks) | CI |
| Bundle (JS) size | ≤ 6 MB; app download ≤ 60 MB | CI |
| Cold start → Opening painted | ≤ 1.0 s (low-end Android, release build) | Perf job |
| Opening → Today interactive | ≤ 3.0 s | Perf job |
| Lesson open | ≤ 300 ms | Perf job |
| Scroll (99 Names, longest lesson) | ≥ 55 fps p90 on low-end Android | Perf job |
| Prayer-time parity (device vs API) | ≤ 2 min for every prayer, every city in §4.5 | CI (recorded fixtures) + nightly (live) |
| Qiblah bearing | ≤ 0.1° from reference values in §4.3 | CI |
| Crash-free sessions (beta, production) | ≥ 99.5% | Sentry alert |
| Accessibility: automated violations on Storybook web | 0 serious/critical | CI |
| Visual regression vs approved baselines | 0 unapproved diffs | CI |

---

## 3. Test levels

```
                 ┌──────────────────────────────┐
                 │  Human: scholar review,       │  per lesson, before launch
                 │  usability, field test, beta  │
                 ├──────────────────────────────┤
                 │  Device matrix (manual + E2E) │  before beta, before launch, each release
                 ├──────────────────────────────┤
                 │  E2E (Maestro), 8 journeys    │  every PR (smoke), nightly (full)
                 ├──────────────────────────────┤
                 │  Visual regression (Storybook)│  every PR
                 ├──────────────────────────────┤
                 │  Component + integration      │  every PR
                 ├──────────────────────────────┤
                 │  Content tests                │  every PR
                 ├──────────────────────────────┤
                 │  Unit (domain), static checks │  every PR, every save
                 └──────────────────────────────┘
```

---

## 4. Automated suites

Case IDs are stable; reference them in PRs and bug reports.

### 4.1 Static checks (every PR)
- `ST-1` TypeScript strict, zero errors.
- `ST-2` ESLint incl. module boundaries, no raw hex, no font size < 12, no inline UI strings (must use i18n), no `console.log`.
- `ST-3` gitleaks on diff and on the built bundle (search for the islamicapi key pattern and `api_key=`).
- `ST-4` Dependency audit; new dependency requires ADR reference in the PR.

### 4.2 Content tests (`packages/content`, every PR)
| ID | Test |
|---|---|
| `CT-1` | Schema valid for every file (Zod) |
| `CT-2` | Counts: 7 stages, 49 lessons, 12 essential, 58 words (16/25/17), 99 Names, 3 tour profiles × 8 stops, 12 prayer steps, 9 wudu steps, 12 check-ins with 3 questions each |
| `CT-3` | Every `wordIds` entry exists; every `next.lessonId` exists; no orphan lessons; Path order is a single sequence per stage |
| `CT-4` | Every `quran` block's Arabic equals the pinned Uthmani snapshot for its reference, byte for byte |
| `CT-5` | Every `phrase` block with Arabic has transliteration and English |
| `CT-6` | Every `schoolDiff` covers all four schools exactly once |
| `CT-7` | Every lesson with a ruling has `followsSchool` set and the standard footer |
| `CT-8` | Style lint: no em dashes; "the Prophet" followed by ﷺ; banned placeholders (`[`, `TBD`, `Lorem`, `TODO` outside comments) |
| `CT-9` | Every lesson has a ReviewRecord whose `contentHash` matches the current file |
| `CT-10` | Each check-in's `answer` index is within range and its `why` text is non-empty |
| `CT-11` | Prototype parity: rendered plain text of the 47 extracted lessons equals the prototype text (whitespace-normalised), except changes listed in an allowlist with a ReviewRecord |
| `CT-12` | Content pack manifest SHA-256 matches pack; schema version supported |

### 4.3 Domain unit tests (`packages/domain`, every PR)

**Prayer selection**
| ID | Given | Expect |
|---|---|---|
| `PR-1` | Toronto, 29 Nov 2026, 13:00 local, school maliki | Next = ʿAsr 2:24 PM |
| `PR-2` | Same, school hanafi | Next = ʿAsr 3:01 PM; description shows standard 2:24 PM |
| `PR-3` | 18:30 local (after ʿIshaʾ 6:08 PM) | Next = tomorrow's Fajr |
| `PR-4` | 23:59:59 → 00:00:00 | Ticks and dhikr reset; next prayer unchanged (Fajr) |
| `PR-5` | Toronto, DST start (14 Mar 2027) and end (7 Nov 2027) | All times shift correctly; no duplicate or missing prayer |
| `PR-6` | Avoid windows, 29 Nov 2026 | Sunrise 7:29–7:44, Before noon 11:56–12:06, Sunset 4:28–4:43 |
| `PR-7` | Device timezone changes (Toronto → Vancouver) | Times recomputed for new location/timezone; notifications plan rebuilt |
| `PR-8` | Iqaluit, 21 Jun 2027 | High-latitude rule applied; no undefined Fajr/ʿIshaʾ; UI shows rule note |
| `PR-9` | API payload missing a date | That date filled from device calculation, marked `source=device` |

**Notifications plan**
| ID | Given | Expect |
|---|---|---|
| `NT-1` | 12 days, all prayers on | Exactly 60 notifications, chronological, none in the past |
| `NT-2` | Fajr off, quiet hours 22:00–05:00 | No Fajr; none inside quiet hours |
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
| `CI-3` | Try again | i = 0, picked = null, score = 0 |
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

### 4.4 Component tests (`packages/ui`, every PR)
For every component: renders each variant; interaction callbacks fire; disabled state blocks interaction; accessibility props present (`accessibilityRole`, `accessibilityLabel`, `accessibilityState`); text scaling at 200% doesn't truncate (layout snapshot); Arabic elements carry `ar` language and right-to-left direction.
Special cases: `AnswerOption` announces correct/wrong; `DhikrCounter` wraps 10 → 0 and fires haptic; `PrayerTick` toggles and exposes checked state; `QiblahDial` short-way rotation; `PhraseBlock` with Show Arabic off hides Arabic and shows the reveal link.

### 4.5 Prayer-time parity (CI with recorded fixtures; nightly live)
Cities: Toronto, Montreal, Vancouver, Edmonton, Halifax, Iqaluit, New York, Chicago, Houston, London, Birmingham, Paris, Istanbul, Cairo, Riyadh, Makkah, Jakarta, Kuala Lumpur, Sydney, Cape Town, Lagos.
Dates: 29 Nov 2026 (prototype day), 21 Mar 2027, 21 Jun 2027, 21 Dec 2027, both 2027 DST boundaries for North American and European cities, and a Ramadan day (≈ 20 Feb 2027).
Methods: ISNA (2) for North America; Muslim World League elsewhere unless the scholar decides otherwise; both ʿAsr schools.
Pass: device (adhan) within ±2 min of API for every prayer; Toronto 29 Nov 2026 equals the prototype exactly: Fajr 6:04, Sunrise 7:29, Zuhr 12:06, ʿAsr 2:24 (Hanafi 3:01), Maghrib 4:43, ʿIshaʾ 6:08.

### 4.6 Edge Function tests (`supabase/functions`, every PR)
| ID | Test |
|---|---|
| `EF-1` | Valid request → normalised schema; upstream called once per uncached date |
| `EF-2` | Second identical request → served from cache, zero upstream calls |
| `EF-3` | Invalid lat/lon/days/method/school → 400 with no upstream call |
| `EF-4` | Upstream 5xx/timeout → 502 with retry-after; no cache write |
| `EF-5` | Rate limit: 61st request/min from one IP → 429 |
| `EF-6` | Logs contain no query string, coordinates or API key |
| `EF-7` | `report-content` rejects > 1000 chars, strips HTML, stores no IP |
| `EF-8` | RLS: anon can read `partner_orgs` (active only), `teacher_services`, `app_config`; cannot read caches or reports |

### 4.7 Local database tests
`DB-1` fresh install creates all 11 tables · `DB-2` every migration upgrades from every previous released schema with data preserved · `DB-3` failed migration leaves the old schema intact · `DB-4` Export my data produces valid JSON with all user tables and nothing else · `DB-5` Reset clears all user tables.

### 4.8 E2E journeys (Maestro; smoke on every PR, full nightly on iOS simulator + Android emulator)

| ID | Journey | Key assertions |
|---|---|---|
| `E2E-1` | **First run, just took shahadah:** install → Opening auto-advances → Welcome (new, unsure, intention) → tour (8 stops) → Today → allow location (mocked Toronto) | Opening shown 2–3 s; Path defaults to Essentials; Continue = Wudu; next prayer card correct |
| `E2E-2` | **Learn and do:** Today → Continue → Wudu (scroll to end) → Next → … → How to pray → step 12 → "pray now" bridge (mock time inside ʿAsr) → Large steps → finish → mark ʿAsr | Lessons completed; ʿAsr tick filled; "May God accept it from you." |
| `E2E-3` | **Check-in:** open 2.1 → Check your understanding → answer 3 → results → Try again | Matches CI-1..4 behaviour |
| `E2E-4` | **Qiblah:** Prayer tab → qiblah card → compass (mock heading stream 0→60°) | "Turn right" → "You're facing the qiblah" at 50–59°; manual dial works with sensor off |
| `E2E-5` | **Offline:** airplane mode after first run → kill → relaunch → Today, Path, lesson, Words, Names, Prayer | Everything renders; times show "Calculated on your phone" only where cache missing |
| `E2E-6` | **Settings:** change school to Hanafi → Today ʿAsr updates; turn off Fajr reminder → schedule updated; Reset progress → Welcome on next launch | |
| `E2E-7` | **Returning user:** 2nd launch → Opening → Today (no Welcome) | |
| `E2E-8` | **Deep link:** `usool://lesson/3.3` and `/words/islam#wudu` | Correct screen, word highlighted |

### 4.9 Visual regression (every PR)
- Storybook web build captured with Playwright for every story, at 390 pt and 375 pt widths, 100% and 200% text.
- **Prototype fidelity baselines:** for each screen, a reference screenshot exported from the prototype frame. The first app screenshot is compared side by side by the design-system agent and approved as the baseline; after that, diffs > 0.1% fail CI until approved.

---

## 5. Device and platform matrix

| Device | OS | Why |
|---|---|---|
| iPhone 15 | latest iOS | Design width 390 pt |
| iPhone SE (3rd gen) | iOS 17 | Smallest width 375 pt, Touch ID, small battery |
| iPhone 12 mini or older supported model | iOS 16 | Oldest supported iOS |
| Pixel 7 | latest Android | Reference Android |
| Samsung Galaxy A14 (or similar ≈3 GB RAM) | Android 13/14 | Low-end performance budget device |
| Older Android | Android 9 | Oldest supported |
| One device with a known poor magnetometer | any | Compass failure paths |

Run per release: E2E-1..8 on all; manual exploratory 30 min per device; text size at max; Reduce Motion on; Dark system theme (app stays light, no broken colours); low-power mode; low storage.

---

## 6. Accessibility testing

**Automated:** axe-core on the Storybook web build (`browser-testing-with-devtools`, Chrome DevTools MCP) with 0 serious/critical violations; RN accessibility props checked in component tests.

**Manual scripts** (in `docs/a11y-scripts.md`, run by the accessibility agent with VoiceOver on iOS and TalkBack on Android, before beta and before launch):

| Script | Pass when a screen-reader user can… |
|---|---|
| A11Y-1 First run | Hear the dedication, complete Welcome, skip or finish the tour, reach Today |
| A11Y-2 Prayer times | Hear the next prayer and all five times, mark a prayer, undo it |
| A11Y-3 Wudu | Navigate the 9 steps by heading, hear Essential/Recommended, hear the duʿaʾ in Arabic then transliteration and meaning |
| A11Y-4 Prayer walkthrough | Move step to step, hear the posture, Arabic, transliteration, English; use Large steps |
| A11Y-5 Qiblah | Get turn instructions by voice without seeing the dial; hear "You're facing the qiblah" |
| A11Y-6 Check-in | Answer questions and hear the verdict and explanation |

Plus: 200% text on every screen (no truncation, no overlap, no horizontal scroll); Switch Control / keyboard focus order with visible 3 pt blue focus ring; colour contrast spot-check with the token table; Reduce Motion (Opening bar static, dial without animation, no toast slide).

---

## 7. Security and privacy testing

| ID | Test | Method |
|---|---|---|
| `SP-1` | No secrets in IPA/APK | Unzip release builds; scan JS bundle and native resources |
| `SP-2` | Network traffic contains only rounded coordinates (2 dp), no device IDs, no intention/reflection text | Run all E2E journeys through a TLS-intercepting proxy on a test device; inspect every request |
| `SP-3` | Analytics off by default; nothing sent to PostHog before opt-in | Proxy log on fresh install |
| `SP-4` | After opt-in, events match the schema in 10 Onboarding §6 exactly; no `$ip`, no person profile | PostHog live events view |
| `SP-5` | Sentry events contain no intention, reflection, coordinates | Trigger test crash on a screen with notes |
| `SP-6` | Edge Function abuse: fuzz inputs, oversize bodies, rate limit | Automated (EF suite) + manual |
| `SP-7` | Store declarations match observed behaviour | Compare SP-2..5 with privacy label and Data safety form |
| `SP-8` | Location permission is "when in use" only; no background location entitlement | Inspect manifest/Info.plist |

---

## 8. Performance testing

Measured on the low-end Android and iPhone SE with release builds, 5 runs each, median reported:
- Cold start to Opening painted; Opening to Today interactive; warm start.
- Lesson open time for the longest lesson (5.4) and the prayer walkthrough.
- Scroll fps: 99 Names, Words, 5.4, Schools compared.
- Memory after 10 minutes of navigation (no growth > 20%).
- Battery: qiblah screen with compass on for 5 minutes (< 2% on reference devices).
- Notifications rescheduling time (< 1 s).

Budgets in §2. A PR that regresses a budget by > 10% is blocked by the performance agent.

---

## 9. Religious content QA (human)

1. **Scholar review of every lesson** before launch (Content Spec §6.3). Launch gate: 49/49 signed.
2. **Four-school review:** at least one reviewer per school checks that school's rows on every `schoolDiff` and both Schools compared pages, or one reviewer trained across the four schools signs all with sources.
3. **Arabic proofread on device:** a fluent reader checks every Arabic block as rendered (font shaping, vowel marks, line breaks at 100% and 200% text) on one iPhone and one Android. Rendering bugs can change meaning even when the source text is right.
4. **Recitation check:** transliteration of al-Fatihah, al-Ikhlas, the tashahhud and the Abrahamic prayer read aloud by a teacher against the Arabic.
5. **Prayer-time sanity:** compare app times with two local masjids' published timetables for one week (Toronto) and note systematic differences (they may use different methods; document, don't "fix" silently).
6. **Content reports** after launch: triaged within 72 h; ruling questions escalated to the scholar; corrections shipped OTA within 24 h of approval.

---

## 10. "Feels right" review

Things automated tests can't catch, checked by people:

| Check | How | Pass |
|---|---|---|
| **Tone audit** | Josh + one convert read every string in `en.json` and every lesson intro | No line feels preachy, judgmental, salesy or rushed; no guilt language |
| **First-prayer field test** | On each reference device, a tester prays a real prayer at its real time using only the app: wudu guide at the sink, Large steps on the floor, qiblah with the compass | Completed without help; screen stayed awake; nothing confusing |
| **Opening timing** | 20 cold launches per device | Dedication readable every time; never feels like a delay (2–3 s) |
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
| **P0** | Religious inaccuracy, wrong prayer time or qiblah, privacy leak, crash on launch, data loss | Wrong vowel in al-Fatihah; ʿAsr an hour off; coordinates sent unrounded | Stop the line; fix or roll back within 24 h (content via OTA) |
| **P1** | Core journey broken or inaccessible | Can't mark a prayer; VoiceOver can't reach step 5 | Fix before next build |
| **P2** | Feature degraded, workaround exists | Names jump-to doesn't scroll exactly | Fix this release |
| **P3** | Cosmetic | 2 pt misalignment | Backlog |

### 11.2 Bug report template
```markdown
**ID / Title:**  **Severity:** P0–P3  **Case ID:** (e.g. PR-2, E2E-4)
**Device / OS / app version / content version:**
**Steps:** 1… 2… 3…
**Expected:**   **Actual:**
**Evidence:** screenshot / video / log (no personal data)
**Prototype frame (if UI):**
```

---

## 12. Release testing

### 12.1 Before closed beta (5 Jan 2027)
- [ ] All CI suites green; P0 = 0, P1 = 0
- [ ] E2E-1..8 on the full device matrix
- [ ] A11Y-1..6 on iOS and Android
- [ ] SP-1..5
- [ ] Essentials lessons (12) scholar-signed
- [ ] First-prayer field test on 2 devices

### 12.2 Launch gate (22 Jan 2027)
- [ ] Everything in 12.1, re-run on the release candidate
- [ ] 49/49 lessons, 58 words, 99 Names, 12 check-ins scholar-signed (CT-9 green)
- [ ] Performance budgets met on the low-end Android
- [ ] SP-1..8; store privacy declarations final
- [ ] Usability: 8 sessions done, all P1 findings fixed
- [ ] Beta: crash-free ≥ 99.5%, activation measured, all beta P0/P1 closed
- [ ] Tone audit and fidelity review signed by Josh
- [ ] Rollback plan tested (EAS Update rollback; previous build in store review ready)

### 12.3 Every release after launch
Full CI + E2E nightly green · regression on 3 devices (iPhone SE, Pixel, low-end Android) · any lesson changed has a fresh ReviewRecord · changelog reviewed for user-facing copy.

---

## 13. Closed beta

- **Who:** 30–50 testers through 3+ GTA convert-care partners; 5 born-Muslim reviewers; 1 scholar.
- **How:** TestFlight and Play internal testing; analytics opt-in encouraged but not required.
- **Feedback:** in-app "Report an issue", a short form after day 3 and day 14 ("What confused you? What helped most? Did anything make you feel bad?"), and a WhatsApp group run by a partner coordinator (not by the app).
- **Exit:** activation ≥ 50% among opted-in testers; no open P0/P1; at least 10 testers have prayed with the walkthrough.

---

## 14. After launch

- Daily for the first two weeks: Sentry crash-free, Edge Function error rate, API/device drift events, content reports.
- Weekly: activation funnel, North Star (Weekly Practising Learners), notification opt-outs, store reviews (reply to every review in the first month).
- Monthly: prayer-time parity spot check in 5 cities; re-verify partner directory entries older than 12 months.
