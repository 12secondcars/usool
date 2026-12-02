# BUILD-PROMPT.md · Building Usool in Claude Code with subagents and /goal

**What this is:** the exact prompts to paste into Claude Code to build Usool from the build kit, with the main session orchestrating the six subagents in `AGENTS.md`, and `/goal` keeping each phase running until it provably passes.
**Last updated:** 1 Dec 2026 (v2.0: SwiftUI + FastAPI)

---

## How it works (read once)

- **One kickoff prompt** sets the main session up as the orchestrator: it reads the kit, writes the backlog, and learns the rules.
- **Five phase goals (G0 to G4)** then run one at a time. Claude Code allows one active goal per session, and a whole-app goal is too big to judge well, so each phase gets its own.
- **The /goal checker only reads the conversation.** It doesn't run commands or open files itself, so every goal ends with a command (`make verify-gN`) whose printed output proves the phase is done. The goal is met only when that output appears with `GATE GN: PASS`.
- **G0 builds the verify scripts. Every later goal forbids touching them,** so agents can't make a gate pass by weakening it.
- **Tests come first in every task.** Each report names the failing test written before the code.
- **Some gates are human:** scholar sign-off, Sandala permission, Apple Developer account, partner data. Goals never wait on these. They produce the review packets and list everything outstanding in `docs/HUMAN-PENDING.md` for you.

---

## 1. Before you start (30 minutes)

1. **A Mac with Xcode 26** (iOS builds and `xcodebuild test` need macOS). Run Claude Code on that Mac. Install at least one iOS 26 simulator runtime, plus the iPhone 17 and the smallest iPhone simulator your Xcode offers.
2. **Claude Code v2.1.139 or later** (`claude --version`; `/goal` needs it).
3. **Tools:** Homebrew, then `brew install swiftlint gitleaks xcbeautify uv supabase/tap/supabase fastlane`. Docker (for `supabase start`).
4. **Create the repo** and put the build kit at its root, so you have `CLAUDE.md`, `AGENTS.md`, `ARCHITECTURE*.md`, `docs/` and `prototype/`.
5. **Save the 6 subagent definitions:** copy each block in AGENTS.md Appendix A into `.claude/agents/<name>.md` (or let the kickoff prompt do it).
6. **Install the skills:**
   ```
   /plugin marketplace add addyosmani/agent-skills
   /plugin install agent-skills@addy-agent-skills
   ```
7. **Accounts and secrets you set up yourself** (agents must never see these values):
   - Apple Developer Program membership and an App Store Connect app record (bundle id, for example `org.usool.app`). An App Store Connect API key for fastlane, stored in your keychain or CI secrets.
   - Supabase staging and production projects. The database connection string goes in the API's environment, never in the app.
   - The islamicapi.com key as `ISLAMICAPI_KEY` in the API host's environment (staging and production) and in `api/.env.local` for your own runs.
   - Sentry (one iOS project, one Python project) and PostHog. The PostHog project key and Sentry DSNs are not secret but go in `Config.xcconfig` files, not in code.
8. **Protect secrets** in `.claude/settings.json`:
   ```json
   {
     "permissions": {
       "deny": ["Read(./**/.env*)", "Read(./**/*.p8)", "Read(./**/*.pem)", "Read(./**/*.mobileprovision)", "Bash(git push --force*)", "Bash(fastlane *release*)"]
     }
   }
   ```
9. **Start Claude Code with Fable 5.2 as the main model:**
   ```bash
   claude --model claude-fable-5-2
   ```
10. **Turn on auto mode** so goal turns run without stopping for each tool approval. In manual mode the goals still work, but you'll approve commands as they come.

To make runs easier to follow, start each phase in a fresh session (`/clear`, then the re-entry prompt in §4, then the next goal).

---

## 2. Kickoff prompt (paste first, once)

```text
You are the orchestrator for building Usool, a free, ad-free, offline-first iPhone app (SwiftUI, iOS 26+) with a small FastAPI backend, that teaches new Muslims the basics of Islam. It is built as Sadaqah on behalf of the Rehman family. You plan, delegate to the six subagents, run gates and integrate. You do not write feature code yourself.

READ FIRST, in this order: CLAUDE.md, ARCHITECTURE-ESSENTIALS.md, AGENTS.md (all of it), ARCHITECTURE.md, docs/02-product-roadmap.md, docs/04-product-requirements-doc.md, docs/13-qa-and-testing-plan.md. Skim the other docs so you know what each covers. The prototype frames are in prototype/ (HTML exported from the Claude Design canvas, plus prototype/txt/ with extracted text). The prototype is the visual and behavioural source of truth; PRD §9 lists the only intended deviations.

THEN DO THIS SETUP, and stop for my review when it's done:
1. Make sure .claude/agents/ contains the six subagent definitions from AGENTS.md Appendix A (schema-architect, backend-builder, swiftui-builder, formulas-engineer, test-runner, code-reviewer). Create any that are missing, word for word.
2. Confirm the agent-skills plugin is installed (list the skills you can see), and that xcodebuild, swiftlint, uv, gitleaks and supabase are on the PATH (print their versions). If any is missing, tell me and stop.
3. Write docs/backlog.md: every task for phases G0 to G4 (defined below), each ≤ 1 day, with owner subagent, skills, inputs, deliverable, acceptance criteria, the tests to write first, and dependencies, using the task packet in AGENTS.md §3.1. Group by phase.
4. Write docs/HUMAN-PENDING.md listing what only Josh or a scholar can do (README "Decisions that need you", PRD §11 open questions, Roadmap launch gate), each with the date it's needed by.
5. Reply with: the phase plan in 10 lines, the first 10 tasks of G0 you'll dispatch, and any contradiction you found between the docs and the prototype. Ask me at most 3 questions.

PHASES (each will be run later with its own /goal):
G0 Foundations: Xcode project with local Swift packages, api/ skeleton, Supabase local, Makefile, CI, design tokens + 10 primitives, content extraction of the 47 prototype lessons, schemas and validators, CONSTRAINTS.md, the verify scripts for every phase.
G1 Engine: domain logic, SwiftData models and repositories, FastAPI routes against a mock upstream, content pack with all 49 lessons, lesson renderer.
G2 Components: all 80 components in docs/11 with previews, snapshot tests and accessibility.
G3 Screens: every screen in PRD §6 wired to data, the 8 XCUITest journeys passing.
G4 Hardening: accessibility, performance, security and privacy, visual fidelity, review packets, launch-readiness report.

HOW YOU RUN EVERY PHASE (keep these rules for the whole build):
- Delegate every task to its owner subagent with a full task packet (AGENTS.md §3.1) and name the skills to use. Use the Agent tool with that subagent name.
- Every task is test-first: the packet names the failing test to write, and the report shows it failing before the change and passing after.
- Run independent tasks in parallel, at most 6 builders at once (swiftui-builder may run as 2 or 3 instances). Give each parallel builder its own git worktree and branch (agent/<name>/<task-id>). Respect path ownership in AGENTS.md §3.4.
- Every PR goes through code-reviewer. Anything in api/, supabase/, location, notifications, analytics, storage, permissions or new dependencies also gets the privacy gate. Prayer selection, notifications plan, qiblah maths, correction-pack checks, migrations and RLS get a fresh-context doubt review.
- Merge in dependency order, rebase open branches after each merge, keep main green. Commit small and often.
- If a subagent is blocked after one retry, have test-runner reproduce it as a failing test and send it back to the owner. If a spec question comes up, write it in docs/HUMAN-PENDING.md, pick the most conservative reading, note it in the decision log (Roadmap §7) and keep going.
- Religious content: no agent writes or edits Arabic, Quran text, hadith references or rulings, and no language model generates religious text. Nothing is marked scholar-reviewed; ReviewRecords stay "pending" until I add the scholar's sign-off.
- Not in this build, whatever a doc or dependency suggests: StoreKit or any payment, AI chat, Clerk sign-in (Phase 2), Foundation Models (Phase 2), Android.
- Never weaken a test, skip a test, re-record a snapshot to hide a change, lower a threshold, add swiftlint:disable or type: ignore, or edit tools/verify/** or CONSTRAINTS.md after G0, to make something pass. Fix the cause or report it.
- Never read .env files, .p8 keys or print secrets. The islamicapi.com key lives only in the API server's environment.
- At the end of every turn while a goal is active, print a 3 to 6 line status: phase, tasks done/total, what's running, blockers.
- Keep docs/11-ui-kit-component-library.md and docs/backlog.md current in the same PRs as the code.
```

---

## 3. Phase goals (paste one at a time, after the previous one is met)

Each condition is under the 4,000-character limit, ends with printed proof, and has a turn cap so a stuck phase stops and reports.

### G0 · Foundations

```text
/goal Phase G0 (Foundations) of the Usool build is complete, proven in this conversation by the full printed output of `make verify-g0` ending in the line `GATE G0: PASS`.

Work through the G0 tasks in docs/backlog.md as orchestrator, delegating to subagents per AGENTS.md. G0 is done when all of these hold:
1. The repo matches ARCHITECTURE.md §3: ios/Usool.xcodeproj with the app target and the eight local packages wired in the dependency order of §3 (UsoolDomain depends only on Foundation); `make ios` builds for the iPhone 17 simulator (print the BUILD SUCCEEDED line); api/ runs with `make api` and `GET /health` returns 200 (print it); `supabase start` works and the migrations apply.
2. CI workflows in .github/workflows run SwiftLint (with the token rules: no hex or Color(red:) literals and no system font sizes outside UsoolDesign, no font size under 12), xcodebuild test, ruff, mypy, pytest, content checks and gitleaks.
3. UsoolDesign matches docs/03 §9 exactly, fonts are bundled and registered, and the 10 primitives (UsoolText, ArabicText, UsoolButton, IconButton, Card, Tag, ProgressBar, UsoolTabBar, ScreenHeader, LessonHeader) exist in UsoolUI with #Preview variants and snapshot tests.
4. tools/extract_prototype has turned the 47 prototype lessons, 58 words, 99 Names, tour profiles, check-in and Schools compared data into content/ files that pass Pydantic validation; the CT-11 parity test passes for all 47 lessons.
5. Supabase has the five MVP tables with RLS enabled on every table, and a test proves the anon key can read and write nothing.
6. CONSTRAINTS.md exists with every threshold from docs/13 §2.
7. tools/verify/ holds verify_g0 to verify_g4, wired as make verify-g0 … verify-g4. Each prints one line per check as `CHECK <name>: PASS|FAIL` and a final `GATE <phase>: PASS (n/n)` or `GATE <phase>: FAIL (n/n)`. The checks are this goal's criteria, the G1 to G4 criteria in docs/backlog.md, and the relevant suites in docs/13. verify-g1 to verify-g4 are expected to FAIL now; print them once to show they run.
8. ADRs 011 to 016 are in docs/adr/, with 001 and 009 marked superseded.
9. docs/HUMAN-PENDING.md is current.

Constraints: no feature screens yet; no content wording changes beyond extraction; nothing marked scholar-reviewed; no secrets read or printed; no StoreKit, Clerk or Foundation Models code.

Finish by tagging the final G0 commit on main as `g0-complete`, printing `git log --oneline | head -20`, then the full output of `make verify-g0`. If after 60 turns the gate still fails, stop and print a status report with every failing check and its cause.
```

### G1 · Engine

```text
/goal Phase G1 (Engine) of the Usool build is complete, proven in this conversation by the full printed output of `make verify-g1` ending in `GATE G1: PASS`, and `make verify-g0` still ending in `GATE G0: PASS`.

As orchestrator, work through the G1 tasks in docs/backlog.md with the owner subagents, test-first. G1 is done when:
1. UsoolDomain implements prayer selection with the Adhan Swift fallback, avoid windows, Hijri date handling, the notifications plan (max 60, quiet hours, DST), qiblah bearing/distance/turn, zakat result, progress and dimensions, continue lesson, path view, check-in reducer, tour profiles and opening timing, with every case in docs/13 §4.3 (PR, NT, QB, ZK, CI, PG, OP) passing in `make test-domain`. Coverage meets CONSTRAINTS.md.
2. Device prayer times match the recorded API fixtures within 2 minutes for every city and date in docs/13 §4.5, and Toronto 29 Nov 2026 matches the prototype exactly.
3. UsoolData has the SwiftData V1 schema from PRD §5.2, repositories, export and reset, with DB-1 to DB-5 passing.
4. api/ serves prayer-times, fasting, nisab, directory, report-content, config and health with Pydantic models for every request, response and upstream payload, slowapi limits, and API-1 to API-9 passing in `make test-api` against the mock upstream. gitleaks finds nothing; no key in the repo or the app bundle.
5. content/ holds all 49 lessons (1.1 and 1.2 from docs/09 §4, verbatim), 12 check-ins from docs/09 §5, words, names and copy; CT-1 to CT-12 pass except CT-9, which must report every lesson as "pending scholar review" rather than fail silently. The Swift Codable models decode the real pack and match content-schema.json.
6. The lesson renderer renders all 49 lessons from the content pack in snapshot tests with no per-lesson layout code.

Constraints: do not edit tools/verify/** or CONSTRAINTS.md (prove it by printing `git diff --stat g0-complete -- tools/verify CONSTRAINTS.md` with empty output); no skipped tests or new suppressions; no religious text written by agents; nothing marked scholar-reviewed.

Finish by printing both verify outputs. If the gate still fails after 80 turns, stop and print a status report with each failing check and its cause.
```

### G2 · Components

```text
/goal Phase G2 (Components) of the Usool build is complete, proven in this conversation by the full printed output of `make verify-g2` ending in `GATE G2: PASS`, with verify-g0 and verify-g1 still passing.

As orchestrator, have swiftui-builder instances build every component in docs/11-ui-kit-component-library.md (80 total) in the build order in docs/11 §5, test-first, with the fidelity gate and the accessibility gate on every PR. G2 is done when:
1. Every component exists in UsoolUI, follows the contract in docs/11 §4, uses only UsoolDesign values, and has a #Preview for every variant and state plus snapshot tests (default size and AX3, light appearance) and interaction tests where it has behaviour (docs/13 §4.4 special cases included).
2. Snapshot baselines exist for every component on iPhone 17 and the smallest supported simulator, and an accessibility audit of the component catalog screen in UI tests reports no issues.
3. Every component PR included a prototype vs snapshot side-by-side image, and the orchestrator approved it.
4. The docs/11 tracker shows Code, Preview and Test as ✅ for all 80 rows with proof paths; A11y may be 🟡 until G4 device checks. The summary table is accurate.
5. Prototype issues 1 to 7 in docs/11 §6 are handled as described there.

Constraints: no data access inside UsoolUI; no raw colours or magic numbers; do not edit tools/verify/** or CONSTRAINTS.md (prove it by printing `git diff --stat g0-complete -- tools/verify CONSTRAINTS.md` with empty output); no skipped tests, new suppressions or re-recorded baselines without an approved design change.

Finish by printing the three verify outputs and the docs/11 summary table. If the gate still fails after 80 turns, stop and print a status report.
```

### G3 · Screens

```text
/goal Phase G3 (Screens) of the Usool build is complete, proven in this conversation by the full printed output of `make verify-g3` ending in `GATE G3: PASS`, with verify-g0, verify-g1 and verify-g2 still passing.

As orchestrator, have swiftui-builder instances build every screen in PRD §6.0 to §6.17, with formulas-engineer wiring location, heading, notifications and the scheduler, test-first. G3 is done when:
1. Every screen and route in PRD §4.2 exists, built only from UsoolUI components, inside the TabView with the custom tab bar, with loading, empty, error and offline states using the copy in docs/09 §7.
2. Every acceptance criterion in PRD §6 has a test or XCUITest step that passes; the orchestrator confirms the mapping in docs/backlog.md.
3. XCUITest journeys E2E-1 to E2E-8 in docs/13 §4.8 pass on the iPhone 17 and the smallest supported simulator (print the xcodebuild test summaries).
4. Every intentional deviation in PRD §9 is implemented, and the orchestrator approved a prototype vs app screenshot for every screen.
5. All UI strings come from Localizable.xcstrings; no em dashes in copy; no placeholder text anywhere in the app.
6. Notifications schedule correctly (NT tests plus a UI test that reads the pending requests from a debug screen and prints them).
7. The Face ID notes lock works with LocalAuthentication mocked in tests, and falls back to the passcode.

Constraints: no logic in the app target; no lesson text in Swift; do not edit tools/verify/** or CONSTRAINTS.md (prove it by printing `git diff --stat g0-complete -- tools/verify CONSTRAINTS.md` with empty output); no skipped tests or new suppressions; nothing marked scholar-reviewed.

Finish by printing all four verify outputs. If the gate still fails after 100 turns, stop and print a status report.
```

### G4 · Hardening and launch readiness

```text
/goal Phase G4 (Hardening) of the Usool build is complete, proven in this conversation by the full printed output of `make verify-g4` ending in `GATE G4: PASS`, all earlier verify outputs still passing, and docs/LAUNCH-READINESS.md printed in full.

As orchestrator, run the hardening work in docs/13 with test-runner, swiftui-builder, formulas-engineer, backend-builder and code-reviewer. G4 is done when:
1. Accessibility: performAccessibilityAudit() passes on every screen; the A11Y-1 to A11Y-6 VoiceOver scripts in docs/13 §6 are written in docs/a11y-scripts.md with every automatable step automated; AX5 Dynamic Type and Reduce Motion pass on every screen in tests.
2. Performance: the budgets in CONSTRAINTS.md are measured on release builds on the oldest supported iPhone simulator profile and iPhone 17, with results in docs/perf-report.md.
3. Security and privacy: SP-1 to SP-9 pass or are documented with evidence; docs/threat-model.md, docs/privacy.md (App Store privacy label answers) and PrivacyInfo.xcprivacy are complete and consistent with the SDKs in use.
4. Content: code-reviewer has produced a scholar review packet for each of the 49 lessons, the 12 check-ins, the words and the Names in docs/review-packets/, with every Arabic block, reference and ruling listed with its source.
5. Release: fastlane lanes for TestFlight exist and a staging build uploads (or, if Josh hasn't set up App Store Connect yet, the lane runs to the archive step and the upload is listed in HUMAN-PENDING); the store listing text from docs/12 §3.2 is in fastlane metadata; the API runs in staging; a tested rollback procedure is in docs/runbook-release.md.
6. docs/LAUNCH-READINESS.md lists every launch-gate item from docs/13 §12.2 as DONE, or HUMAN-PENDING with owner and date, and nothing else is open. The P0 and P1 bug count is 0.

Constraints: do not edit tools/verify/** or CONSTRAINTS.md (prove it by printing `git diff --stat g0-complete -- tools/verify CONSTRAINTS.md` with empty output); nothing marked scholar-reviewed; no secrets printed; do not submit for App Review.

Finish by printing every verify output and docs/LAUNCH-READINESS.md. If the gate still fails after 80 turns, stop and print a status report.
```

---

## 4. Useful extra prompts

**Re-entry after `/clear` or a new session** (paste before the next goal):
```text
You are the Usool orchestrator. Re-read CLAUDE.md, ARCHITECTURE-ESSENTIALS.md, AGENTS.md, docs/backlog.md and docs/HUMAN-PENDING.md, then print the current phase, what's merged, what's open and the last verify output for the current phase. Follow the same rules as before: delegate to the six subagents with task packets, tests first, at most 6 parallel builders in worktrees, every PR reviewed, never weaken gates.
```

**When a goal stops on its turn cap:**
```text
Print the failing checks from the last verify run. For each, give the root cause in one line and whether it's an agent problem, a spec problem or a human dependency. Have test-runner turn agent problems into failing tests for the owner, log spec and human items in docs/HUMAN-PENDING.md, then tell me which goal to re-run.
```

**When the scholar signs off a lesson** (you, not an agent, record it):
```text
The scholar reviewer <name, schools> signed off lessons <ids> on <date> with these changes: <changes or "none">. Apply the changes exactly as given, have code-reviewer re-check them and write the ReviewRecords with that name and date, then rerun the content checks and print CT-9.
```

**Checking a goal while it runs:** type `/goal` on its own to see turns, time, tokens and the checker's latest reason. `/goal clear` stops it.

---

## 5. Why it's set up this way

- **Proof in the transcript.** The /goal checker reads the conversation, not your repo, so every condition asks for printed command output.
- **Locked gates.** Freezing `tools/verify/**` and `CONSTRAINTS.md` after G0, and printing the empty diff as proof, removes the temptation to edit a test or a threshold to get to green.
- **Boundaries that compile.** Swift packages make a wrong import a build error, so parallel agents can't quietly tangle the layers.
- **One phase per goal, with turn caps.** Smaller conditions are judged more reliably, and a stuck phase stops with a report.
- **Humans stay in the loop where it matters.** Scholar review, publisher permission and App Store submission are never automated.
