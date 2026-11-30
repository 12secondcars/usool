# HUMAN-PENDING · what only Josh or a scholar can do

**Owner:** orchestrator (kept current by docs-keeper) · **Created:** 30 Nov 2026 · **Reads with:** README "Decisions that need you", PRD §10 and §11, Roadmap §4 and §4.1, QA Plan §9, §10, §12, BUILD-PROMPT.md §1

Agents never wait on these. When an item is open, work continues on the conservative default shown, and the item stays here until Josh (or the scholar) closes it. Dates are the latest date the item can close without moving a Roadmap date.

Status: ⬜ open · 🟡 in progress · ✅ done (with date)

---

## A. Before G0 starts (needed by Tue 1 Dec 2026)

| ID | What | Who | Needed by | Why / source | If not done | Status |
|---|---|---|---|---|---|---|
| H-01 | **iOS only, or iOS + Android?** Decided: **iOS only** for the MVP. Code stays Expo cross-platform; Android is a later phase | Josh | 1 Dec 2026 | Kickoff prompt vs PRD §2, Roadmap §7, QA §5 | Gates, E2E, perf (budget device: iPhone SE 3rd gen) and store work are iOS only; docs updated in G0-34 | ✅ 30 Nov 2026 |
| H-02 | **Install the toolchain on this Mac.** Not installed today: Homebrew, Node (LTS), pnpm, Docker (or OrbStack) for local Supabase, Supabase CLI, Maestro. Installed: Xcode 27.2 with the iOS 26.5 simulator, git, gh | Josh (needs your password) | 1 Dec 2026 | Every G0 task runs `pnpm`; G0-23 needs Docker; G3-29 needs Maestro | G0 cannot start; only the document tasks (ADRs, CONSTRAINTS.md, acceptance criteria, threat model) can run | ⬜ |
| H-03 | **Where the code lives.** Decided: private GitHub repo `12secondcars/usool`; PRs, Actions CI and the bug board (Issues) live there | Josh | 1 Dec 2026 | AGENTS.md §3; G0-09 | n/a | ✅ 30 Nov 2026 |
| H-22 | **Add the secret-protection rules** in `.claude/settings.json` from BUILD-PROMPT.md §1 step 6 (deny reading `.env*`, `*.pem`, `supabase secrets list`, `git push --force`) | Josh | 1 Dec 2026 | Permission settings are yours to change, so I haven't written them | Agents still follow the rule "never read .env files"; nothing enforces it | ⬜ |
| H-25 | **Orchestrator model.** AGENTS.md assumes Fable 5.2 runs the orchestrator; this setup session ran on Opus 5.5. To run the phases on Fable 5.2, start the session with `claude --model claude-fable-5-2` | Josh | 1 Dec 2026 | AGENTS.md §1.3 | Phases run on whichever model the session uses; sub-agents use the models in `.claude/agents/*.md` | ⬜ |

## B. Decisions from the README and PRD §11

| ID | What | Who | Needed by | Source | Default while open | Status |
|---|---|---|---|---|---|---|
| H-08 | **Write to Sandala and Dr. Asad Tarsin** asking for permission or a partnership | Josh | Letter sent by 14 Dec 2026 (Roadmap Phase 0 exit; Roadmap says start on day one); answer by 22 Jan 2027 (launch gate) | README #1, Market §6, Roadmap §4 launch gate, PRD §10.6 | All lesson text stays original wording. Book attribution in About (docs/09 §7.9) and store copy is held as "final after the Sandala decision". If refused: keep topic order, drop the book's name from marketing, rewrite closely mirrored framing | ⬜ |
| H-04 | **Name the scholar reviewer(s) and which schools each covers** (one per school, or one trained across all four, QA §9.2) | Josh | 14 Dec 2026 | README #2, PRD §11 Q1, Roadmap §4.1 critical path | Review packets are prepared (G1-34, G1-41, G1-42) and wait. Every ReviewRecord stays `pending`. `{reviewer}` in About stays unfilled | ⬜ |
| H-18 | **Check islamicapi.com's terms allow server-side caching** for many users (400-day prayer-time cache, 12 h nisab cache) | Josh | 14 Dec 2026 | README #3, PRD §11 Q2 | Edge Functions are built with the cache (G1-21, G1-23); caching can be shortened by config before launch if the terms require it | ⬜ |
| H-06 | **Default calculation method outside North America** (Muslim World League?) | Scholar, with prayer-sensors' notes | 22 Dec 2026 | PRD §11 Q3, QA §4.5 | ISNA (2) in North America, MWL elsewhere, as QA §4.5 assumes | ⬜ |
| H-07 | **High-latitude rule for northern Canada** (adhan offers several; the API's behaviour needs confirming) | Scholar, with prayer-sensors' notes | 22 Dec 2026 | PRD §11 Q4, QA PR-8 | adhan's recommended rule for the latitude, shown with a rule note; recorded in Roadmap §7 by G1-05 | ⬜ |
| H-20 | **Shortlist 15 GTA masjids and convert programs to approach** (ISNA Canada first) | Josh | 7 Dec 2026 (Growth §3.1, Dec week 1) | README #4, Growth §3.1 | No effect on the build | ⬜ |
| H-23 | **Registered charity for "Share the reward"** | Josh | Phase 2 (Feb 2027) | PRD §11 Q5, Roadmap §6.2 | The donation line in Settings → About is hidden | ⬜ |

## C. Accounts, secrets and data only Josh can provide

| ID | What | Who | Needed by | Why | If late | Status |
|---|---|---|---|---|---|---|
| H-05 | **Supabase staging project** with the islamicapi.com key stored as the secret `ISLAMICAPI_KEY` (agents never see it) | Josh | 15 Dec 2026 | G1-08 records the parity fixtures through the staging Edge Function so the key never leaves Supabase; G4-14 nightly live parity | G1 `prayer-parity` check fails; everything else in G1 runs against the mock | ⬜ |
| H-09 | **Apple Developer Program membership** (US$99/yr). Organisation enrolment needs a D-U-N-S number and can take weeks; individual enrolment is faster | Josh | 22 Dec 2026 (for a TestFlight build before beta on 5 Jan) | G3-37 beta build, G4-11, store listing | Beta slips; G4 `release` check fails | ⬜ |
| H-10 | **Expo account (EAS) and the App Store Connect app record** (bundle id, name "Usool") | Josh | 22 Dec 2026 | G3-37, G4-11 | As H-09 | ⬜ |
| H-11 | **Sentry and PostHog projects**, DSN and key put in `.env.local` / EAS secrets by you | Josh | 15 Dec 2026 | G1-38, G1-39 (both work disabled without keys), G4-08, G4-14 | Crash and analytics code ships disabled; SP-4 can't be shown | ⬜ |
| H-12 | **Partner data, verified in writing** (names, Jumuʿah times, new-Muslim circles, contact links) for `partner_orgs` | Josh | 5 Jan 2027 for beta partners; 22 Jan 2027 for launch | docs/09 §7.8: no partner is listed until it confirms in writing; PRD §6.16 | Circle shows the empty states from docs/09 §7.7 | ⬜ |
| H-21 | **"Ask a teacher" services list** (name, schools covered, URL) for `teacher_services` | Josh | 5 Jan 2027 | PRD §6.16 | The Ask a teacher sheet shows its empty state | ⬜ |
| H-13 | **Domain `usool.app`** (or another) for universal/app links and the partner links `/l/`, `/p/` | Josh | 1 Jan 2027 | PRD §4.2 deep links; G3-01 | `usool://` links only; partner QR codes wait | ⬜ |
| H-14 | **Host a privacy policy URL** (text drafted in G4-09) and a support email | Josh | 15 Jan 2027 | Required for App Store submission | Store submission blocked | ⬜ |
| H-24 | ~~Google Play developer account~~ Not needed: iOS only (H-01) | n/a | n/a | n/a | n/a | ✅ 30 Nov 2026 |

## D. Launch gate and human QA (Roadmap §4, PRD §10, QA §9, §10, §12)

| ID | What | Who | Needed by | Source | Status |
|---|---|---|---|---|---|
| H-26 | **Scholar sign-off on the 12 Essential lessons and their check-ins** | Scholar | 5 Jan 2027 (before closed beta) | QA §12.1 | ⬜ |
| H-27 | **Scholar sign-off on all 49 lessons, 58 Words, 99 Names, 12 check-ins** (CT-9 green) | Scholar; Josh records it with the BUILD-PROMPT §4 prompt | 22 Jan 2027 | PRD §10.3, QA §12.2, Roadmap launch gate | ⬜ |
| H-28 | **Four-school coverage of every `schoolDiff` and both Schools compared pages** | Scholar(s) | 22 Jan 2027 | QA §9.2 | ⬜ |
| H-29 | **Arabic proofread on device** by a fluent reader (iPhone, 100% and 200% text) | Fluent reader arranged by Josh | 22 Jan 2027 | QA §9.3 | ⬜ |
| H-30 | **Recitation check** of al-Fatihah, al-Ikhlas, tashahhud and the Abrahamic prayer transliteration | A teacher arranged by Josh | 22 Jan 2027 | QA §9.4 | ⬜ |
| H-31 | **Prayer-time sanity check**: app vs two Toronto masjids' timetables for one week | Josh | 22 Jan 2027 (run during beta) | QA §9.5 | ⬜ |
| H-19 | **Physical-device runs**: device matrix E2E, VoiceOver scripts A11Y-1 to A11Y-6, performance on the iPhone SE (3rd gen) and qiblah battery, SP-2 proxy run, magnetometer failure paths. Agents can prepare and automate up to the simulator; the device runs need hands and phones (iPhone SE 3rd gen, iPhone 15, an iPhone on iOS 16, and one with a poor magnetometer if available) | Josh (with the accessibility and QA agents' scripts) | 5 Jan 2027 (beta set), 22 Jan 2027 (release candidate) | QA §5, §6, §8, §12 | ⬜ |
| H-32 | **First-prayer field test** on 2 devices: wudu guide at the sink, Large steps on the floor, qiblah with the compass | Josh + a tester | 5 Jan 2027 | QA §10, §12.1 | ⬜ |
| H-33 | **Closed beta**: 3 to 5 partners recruit 30 to 50 new Muslims plus 5 born-Muslim reviewers | Josh | 5 Jan 2027 | Roadmap §4 (1b), Growth §3.1 | ⬜ |
| H-34 | **8 moderated usability sessions** with new Muslims; all P1 findings fixed | Josh | 22 Jan 2027 | Onboarding §8, QA §10, §12.2 | ⬜ |
| H-35 | **Tone audit and fidelity review sign-off** (every string in `en.json` and every lesson intro, read by Josh + one convert) | Josh | 22 Jan 2027 | QA §10, §12.2 | ⬜ |
| H-36 | **Founder gate approvals**: Opening rendering, About copy, store listing text, featuring "Your story" | Josh | 15 Jan 2027 | AGENTS.md §3.4, docs/12 §3.2, §3.5 | ⬜ |
| H-16 | **Submit the Apple featuring nomination** in App Store Connect (draft from G4-12) | Josh | 15 Jan 2027 at the latest | Growth §3.5 (at least two weeks before ≈29 Jan launch) | ⬜ |
| H-37 | **Founder walkthrough on a real phone at a real prayer time**: Opening → Welcome → wudu → prayer → mark prayed | Josh | 22 Jan 2027 | PRD §10.7 | ⬜ |
| H-38 | **Privacy review sign-off** and store declarations submitted | Josh (from security-privacy's G4-09) | 22 Jan 2027 | PRD §10.5, QA §12.2 | ⬜ |
| H-39 | **Go / no-go** on the launch gate, and store submission (never automated) | Josh | 22 Jan 2027 | Roadmap §4, G4-19 | ⬜ |

## E. Spec questions found at setup (conservative reading in use, logged in Roadmap §7)

| ID | Question | Found where | Reading in use until you decide | Needed by | Status |
|---|---|---|---|---|---|
| H-15 | **Start lesson for "a few months in" and "rebuilding my basics".** Decided: a fresh "a few months in" user starts at **1.3** The three dimensions; "rebuilding my basics" starts at **1.1** Advice for the journey and works in Path order. This changes tour copy that came from the prototype (the `months` and `refresh` Continue preview, and the `refresh` start list, which becomes 1.1, 1.2, 1.3); content-writer drafts it in G1-29 for your founder-gate approval | PRD §5.4 vs TourBody `PROFILES`, docs/10 §3.2, §3.3 | Josh, 30 Nov 2026. The `months` "Good places to fill gaps" list (2.2, 3.1, 3.6) stays as suggestions | Approve the new tour copy by 23 Dec 2026 (G1-29) | ✅ 30 Nov 2026 (decision); copy approval ⬜ |
| H-40 | **Lesson kicker and top bar vary across prototype frames**: 1.3 and 3.9 say "Lesson 3" / "Lesson 9" without "of n"; guide frames (3.3, 3.5, 3.6, 3.7, 3.9) have no "n / m"; Stage 4 frames add "Ihsan ·". PRD §6.5 derives one format from data, which is not listed in PRD §9 | `prototype/txt/*.txt` vs PRD §6.5, §9 | Derive from data per PRD §6.5 everywhere ("Lesson 3 of 4", "3 / 4"); add as PRD §9 deviation #13 once you agree; CT-11 excludes this derived chrome | 3 Jan 2027 (G3-10) | ⬜ |
| H-17 | **`accessibility-engineering` skill doesn't exist** in the installed agent-skills pack (25 of the 26 skills AGENTS.md names are installed) | AGENTS.md §2, §2.1 vs installed skills | Packets name `frontend-ui-engineering` plus its `references/accessibility-checklist.md` instead; `.claude/agents/*.md` kept word for word | Any time | ⬜ |
| H-41 | **Path of the prototype files**: CLAUDE.md and ARCHITECTURE.md §6.2 say `prototype/project/*.dc.html`; the kit has `prototype/*.dc.html` | Docs vs kit | Use `prototype/`; docs-keeper fixes the docs in G0-34 | 14 Dec 2026 | ⬜ |
| H-42 | **Roadmap says work starts "Mon 1 Dec 2026"**; 1 Dec 2026 is a Tuesday | Roadmap §4 | Treat as Tue 1 Dec; no date in the plan moves | n/a | ⬜ |
