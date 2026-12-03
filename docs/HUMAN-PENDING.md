# HUMAN-PENDING · what only Josh can do

**Owner:** orchestrator · **Status:** v2.0 (SwiftUI + FastAPI) · **Written:** 1 Dec 2026 · **Updated:** 1 Dec 2026 (G0 close-out) · **Replaces:** the v1.0 Expo list
**Reads with:** README "Decisions that need you", PRD §10 and §11, Roadmap §4 and §4.1 (launch gate, critical path), QA §9, §10, §12, `docs/backlog.md`

Agents never wait on these. While an item is open, work continues on the conservative default shown, and the item stays here until Josh closes it. "Needed by" is the latest date the item can close without moving a Roadmap date. Agents never see secret values: wherever a key is involved, Josh puts it in place himself.

Status: ⬜ open · 🟡 in progress · ✅ done (with date)

---

## A. This week (needed by 8 Dec 2026)

| ID | Item | Who | Needed by | Blocks | Meanwhile (conservative default) | Status |
|---|---|---|---|---|---|---|
| H-01 | **Write to Sandala and Dr. Asad Tarsin** asking permission or a partnership (Market §6). The answer is a launch-gate item, so the letter has to go out now | Josh | Send by 5 Dec 2026; answer by 22 Jan 2027 | Launch gate (G4-15) | Build continues. If refused or unanswered by 22 Jan, marketing drops the book's name (Market §6) or the app stays beta-only through Ramadan (Roadmap §4) | ⬜ |
| H-05 | **Enrol in the Apple Developer Program** and choose the bundle id and team (put them in `ios/Config/*.xcconfig` yourself) | Josh | Start now; done by 22 Dec 2026 | G0-02 signing settings, G3-27 TestFlight (beta 5 Jan) | Simulator builds only; placeholder bundle id | ⬜ |
| H-15 | **"Ask a teacher" leftovers in the prototype.** Josh's answer (1 Dec 2026): **drop** the Circle "Ask a teacher" section, the tour's two "Ask a teacher" tips and lesson 3.13's "Ask a teacher" button. Lesson prose that advises asking a teacher stays | Josh | Done | n/a | Applied in 09 §7.3, the backlog (G0-27, G0-28, G3-17) and Roadmap §7 | ✅ 1 Dec 2026 |
| H-15b | **Tour tip "Message or meet up with your mentor"** (Circle stop) promised in-app messaging, which the MVP doesn't have. Josh's answer (1 Dec 2026): **drop it**. Lesson prose that advises asking a teacher stays | Josh | Done | n/a | Applied in 09 §7.3, G0-28 and Roadmap §7 | ✅ 1 Dec 2026 |
| H-16 | **Approve two downloads:** Plus Jakarta Sans and Amiri font files (Google Fonts, SIL OFL), and the quranenc.com Uthmani text for the surahs the lessons quote (G0-29 script) | Josh | 5 Dec 2026 (Quran only) | G0-18 tokens and fonts, G0-29 Quran snapshot, CT-4 | System font in snapshots is not allowed, so G0-20 to G0-24 wait on fonts; CT-4 stays red | Fonts ✅ 1 Dec 2026 (in `ios/Usool/Resources/Fonts/`, see `SOURCES.md`); Quran download approved by Josh 2 Dec 2026; the snapshot is pinned when the G0-29 script runs |
| H-17 | **`accessibility-engineering` skill.** `swiftui-builder`'s definition names it, but it isn't in the installed agent-skills set. Name the skill you meant, or accept the substitute | Josh | 3 Dec 2026 | Nothing (substitute in use) | Packets use `frontend-ui-engineering` + `design:accessibility-review` | ⬜ |
| H-23 | **Confirm the conservative readings** logged on 1 Dec 2026 in Roadmap §7: prototype paths and generated `prototype/txt/`; ReviewRecord `status: pending \| approved`; UI Kit week-2 components built in G1 | Josh | 8 Dec 2026 | Nothing (defaults in use) | As logged | ⬜ |

## B. Before G0 closes (needed by 14 Dec 2026)

| ID | Item | Who | Needed by | Blocks | Meanwhile | Status |
|---|---|---|---|---|---|---|
| H-02 | ~~Confirm the scholar reviewer(s)~~ **Removed by Josh on 1 Dec 2026:** there is no separate scholar review. Content is source-checked by `code-reviewer` against 09 §6.1 and approved by Josh (H-03a, H-03b) | Josh | Closed | n/a | n/a | ✅ 1 Dec 2026 |
| H-06 | **Pick the API host** (ADR 014: Railway preferred, Fly.io fallback) | Josh | 14 Dec 2026 (PRD §11 Q6) | G1-27 staging, G3-28, G4-13 | API runs locally and in CI against `mock_upstream` | ⬜ |
| H-07 | **Check islamicapi.com's terms** allow server-side caching for many users | Josh | 14 Dec 2026 (PRD §11 Q2) | Cache TTLs in G1-22, G1-23 | Cache as designed (400 days, 12 h); revisit if the terms say otherwise | ⬜ |
| H-12a | **Shortlist 15 GTA masjids and convert programs**, ISNA Canada first (Growth §3.1, Dec wk 1) | Josh | 7 Dec 2026 | Partner pipeline, H-12b | n/a | ⬜ |
| H-20 | **Approve CONSTRAINTS.md numbers and what each verify gate checks.** The gates were frozen at the `g0-complete` tag on 1 Dec 2026 because the G0 goal asked for the tag; the numbers are QA §2's, unchanged. Read `CONSTRAINTS.md` and the check list printed by `make verify-g0` … `verify-g4`. Any change after the tag follows CONSTRAINTS.md §4 (ADR + your approval) | Josh | 12 Dec 2026 | Changing a number or a gate check | Numbers copied from QA §2; gates frozen as written | ⬜ |
| H-21 | **Branch protection on `main`:** require `gitleaks` and `guardrails`, plus review; don't require path-filtered jobs (they'd block PRs that don't touch their folders) | Josh | 14 Dec 2026 | Keeping `main` green | Orchestrator merges only with green CI | ⬜ |
| H-25 | **CI Xcode version.** `ios.yml` selects `Xcode_26.6` on `macos-26`; the project was built locally with Xcode 27.2 (ADR 017). Pick the CI Xcode (or a runner image that has 27.x) and confirm the first `ios` run on GitHub is green; nothing in G0 was run on GitHub Actions, only locally | Josh | 14 Dec 2026 | Green `ios` CI on `main` | Local `make` targets are the evidence | ⬜ |
| H-26 | **Retention periods and privacy label calls** drafted in `docs/privacy.md`: Sentry 90 days, PostHog 12 months, content reports 90 days after resolution; Precise Location declared (2 dp ≈ 1 km is finer than Apple's coarse); drop the PostHog `school` property if it counts as religious belief. Required-reason codes there are unverified against Apple's docs | Josh (code-reviewer re-checks at G4-07) | 14 Dec 2026 | G4-07 privacy label | Conservative defaults as drafted | ⬜ |
| H-27 | **Content found during extraction (G0-27/28), for your review packets.** `TODO(content)`: 8 word chips with no Words entry (islam, Fiqh, Ijmaʿ, Qiyas, Samad, Tafsir, Hijri, Ummah); 7.8's closing Arabic line has no transliteration; 4 "the Prophet" without ﷺ in prototype text (1.4, 3.11, 5.2 quote, 5.4); 5 reflects and 6 paragraphs over the 09 §2.2 word limits; stage dimension unmapped for stages 1, 5, 6, 7; 3.6, 3.7, 3.9 have no Next button. All kept verbatim (no wording changes in G0); CT-5 and CT-8 report them. Also check the 15 entries in `content/parity-allowlist.yaml` (header chrome, live data moved to fixtures, your H-15/H-15b drops) and `tools/extract_prototype/report.md` | Josh (code-reviewer prepares packets) | 22 Dec 2026 | G1 content pass (49 lessons), H-03a | Text stays exactly as the prototype has it | ⬜ |
| H-28 | **Accessibility audit exceptions and Latin ligatures.** Josh's answers (2 Dec 2026): (1) the catalog audit keeps an exact list of 7 audit findings judged false positives, each with its reason and snapshot evidence, in `ios/UsoolUITests/CatalogAuditTests.swift`: the five tab labels (capped at AX1 by 03 §8, Large Content Viewer), the Arabic takbir (Amiri's Allah ligature; no clipping at AX5) and one tracked kicker (no clipping at AX3/AX5). Any other finding fails, and a listed one that stops occurring fails too. (2) Latin ligatures are off so transliterations keep the dotted i (PRD §9 deviation 14); text snapshots re-recorded | Josh | 2 Dec 2026 | G0-25 | As decided | ✅ 2 Dec 2026 |

## C. During G1 (needed by 31 Dec 2026)

| ID | Item | Who | Needed by | Blocks | Meanwhile | Status |
|---|---|---|---|---|---|---|
| H-04 | **Default calculation method outside North America** (Muslim World League?) and the **high-latitude rule** for northern Canada | Josh (formulas-engineer prepares the options) | 22 Dec 2026 (PRD §11 Q3, Q4) | G1-05, G1-07 final expectations | ISNA in North America, MWL elsewhere; Adhan Swift's recommended high-latitude rule for the method | ⬜ |
| H-08 | **Run the fixture recorder with the islamicapi.com key** in your own shell: `cd api && ISLAMICAPI_KEY=<your key> uv run python -m tests.fixtures.record` (ready since 2 Dec 2026; `--dry-run` needs no key and prints the request count; `--only prayer\|fasting\|nisab\|asma\|dua` limits it). It records prayer times for the QA §4.5 city and date set, asma-ul-husna and the duʿaʾ entries into `api/tests/fixtures/islamicapi/`. Then run `make test-api` and `make secrets-scan` and commit the output; the script strips the key | Josh | 17 Dec 2026 | G1-07 parity, G1-20 mock, G1-31 source check | Domain tests use the Toronto prototype snapshot only | ⬜ |
| H-09 | **Create the Supabase staging and production projects** and put `ISLAMICAPI_KEY` and the database credentials into the API host's environment | Josh | 22 Dec 2026 | G1-27, G3-28, G4-13 | Local `supabase start` only | ⬜ |
| H-10 | **Create the App Store Connect record** and an App Store Connect API key for fastlane (stored as a CI secret by you) | Josh | 22 Dec 2026 | G3-27 TestFlight beta (5 Jan) | No TestFlight | ⬜ |
| H-29 | **The frozen G0 gate contradicts G1 in three places** (found 2 Dec 2026): `content-extracted` needs exactly 47 files in `content/lessons/` while G1 needs 49; `forbidden-code` fails any `: View` under `UsoolFeatures/Sources`, where the G1 lesson renderer lives; `package-graph` (ST-5) fails any remote Swift package, so ADR 020 vendors Adhan Swift and the OpenAPI runtime. `verify-g1` reruns the whole G0 gate, so `GATE G1: PASS` needs either a CONSTRAINTS.md §4 amendment to `tools/verify/verify_g0.py` (ADR, your approval, `g0-complete` tag moved by you) or acceptance that `earlier-gates` stays red | Josh | 8 Dec 2026 | `GATE G1: PASS` | Gates untouched; work continues; vendoring per ADR 020 | ⬜ |
| H-03a | **Approve the 12 Essential lessons and their check-ins** from code-reviewer's review packets (G1-33, ready by 22 Dec): mark each row ✓ / change / question (09 §6.3) | Josh | 5 Jan 2027 (QA §12.1, beta) | Beta exit criteria | Beta testers see pending content; the beta note says so | ⬜ |

## D. Before beta and during G2 and G3 (needed by 8 Jan 2027)

| ID | Item | Who | Needed by | Blocks | Meanwhile | Status |
|---|---|---|---|---|---|---|
| H-11 | **Sentry and PostHog projects.** Put the DSN and key into CI secrets and a git-ignored `.xcconfig` yourself | Josh | 1 Jan 2027 | G2-24 live transports, G4-07 SP-4 evidence | Analytics and crash reporting ship disabled (no keys) | ⬜ |
| H-12b | **Partner directory rows**, each confirmed in writing by the organisation (09 §7.8), with Friday prayer and new-Muslim circle times; **3 to 5 partners recruit 30 to 50 beta testers** with iPhones on iOS 26 (Growth §3.1) | Josh | 5 Jan 2027 | G3-17 Near you, G3-28 staging seed, beta | Circle shows its empty states; no example partner ever reaches staging or production | ⬜ |
| H-13 | **Domain `usool.app`** (or another) and hosting for the Apple app-site-association file (`/l/`, `/p/` links) | Josh | 8 Jan 2027 | G3-21 universal links, partner QR codes | `usool://` links only | ⬜ |
| H-14a | **Founder gate on public copy:** Opening dedication as rendered (G2-15, G3-02) and the About section | Josh | 5 Jan 2027 | G3-02 merge | Text from 09 §7.1, byte for byte | ⬜ |
| H-18a | **Real-iPhone checks before beta:** VoiceOver run of A11Y-1 to A11Y-6 and the first-prayer field test on 2 devices (QA §12.1) | Josh (test-runner prepares scripts) | 5 Jan 2027 | Beta exit | Simulator evidence only | ⬜ |

## E. Launch gate (needed by 22 Jan 2027)

| ID | Item | Who | Needed by | Blocks | Meanwhile | Status |
|---|---|---|---|---|---|---|
| H-03b | **Approve all 49 lessons, 58 words, 99 Names, 12 check-ins, the Heart page and both Schools compared pages** from the review packets | Josh | 22 Jan 2027 | Launch gate (CT-9 at launch, PRD §10 item 3) | Beta only | ⬜ |
| H-19a | **Arabic proofread on device** by a fluent reader (Amiri shaping, vowel marks, line breaks at default and AX5, two iPhone widths) and **recitation check** of al-Fatihah, al-Ikhlas, the tashahhud and the Abrahamic prayer by a teacher (QA §9 items 3, 4) | Josh arranges | 22 Jan 2027 (start 2 Jan) | Launch gate | n/a | ⬜ |
| H-19b | **8 moderated usability sessions** with new Muslims and **3 coordinator sessions** (Onboarding §8) | Josh | 22 Jan 2027 | Launch gate (QA §12.2) | n/a | ⬜ |
| H-19c | **Prayer-time sanity check:** app times against two Toronto masjids' timetables for one week (QA §9 item 5) | Josh | 15 Jan 2027 | G4-15 report | n/a | ⬜ |
| H-19d | **Tone audit** (Josh + one convert read every UI string and lesson intro) and **fidelity sign-off** (QA §10, §12.2) | Josh | 22 Jan 2027 | Launch gate | n/a | ⬜ |
| H-18b | **Real-iPhone launch checks:** VoiceOver A11Y-1 to A11Y-6 re-run on the release candidate; privacy proxy run SP-2 to SP-5; founder walkthrough at a real prayer time (Opening → Welcome → wudu → prayer → mark prayed) (PRD §10 item 7) | Josh (test-runner prepares the proxy setup) | 22 Jan 2027 | Launch gate | n/a | ⬜ |
| H-14b | **Approve the App Store listing**: name, subtitle, description, keywords, screenshots, preview video (Growth §3.2) | Josh | 20 Jan 2027 | G4-12, App Review (allow a week before ≈ 29 Jan) | Drafts from Growth §3.2 | ⬜ |
| H-24 | **Go / no-go decision** on the launch-readiness report | Josh | 22 Jan 2027 | Public launch ≈ 29 Jan; featuring nomination needs ≥ 2 weeks' notice | n/a | ⬜ |

## F. Later

| ID | Item | Who | Needed by | Status |
|---|---|---|---|---|
| H-22 | Registered charity for an optional "Share the reward" link outside the app (PRD §11 Q7, Roadmap §6.2) | Josh | Phase 2 | ⬜ |
