# BUILD-PROMPT.md · Building Usool in Claude Code with subagents and /goal

**What this is:** the exact prompts to paste into Claude Code to build Usool from the build kit, with Fable 5.2 orchestrating the 22 subagents in `AGENTS.md`, and `/goal` keeping each phase running until it provably passes.
**Last updated:** 30 Nov 2026

---

## How it works (read once)

- **One kickoff prompt** sets Fable 5.2 up as the orchestrator: it reads the kit, writes the backlog, and learns the rules.
- **Five phase goals (G0 to G4)** then run one at a time. Claude Code allows one active goal per session, and a whole-app goal is too big to judge well, so each phase gets its own.
- **The /goal checker only reads the conversation.** It doesn't run commands or open files itself, so every goal ends with a script (`pnpm verify:gN`) whose printed output proves the phase is done. The goal is only met when that output appears with `GATE GN: PASS`.
- **G0 builds the verify scripts. Every later goal forbids touching them,** so agents can't make a gate pass by weakening it.
- **Some gates are human:** scholar sign-off, Sandala permission, store accounts, partner data. Goals never wait on these. They produce the review packets and list everything outstanding in `docs/HUMAN-PENDING.md` for you.

---

## 1. Before you start (15 minutes)

1. **Claude Code v2.1.139 or later** (`claude --version`; `/goal` needs it).
2. **Create the repo** and unzip the build kit at its root, so you have `CLAUDE.md`, `AGENTS.md`, `ARCHITECTURE*.md`, `docs/` and `prototype/`.
3. **Save the 22 agent definitions:** copy each block in AGENTS.md Appendix A into `.claude/agents/<name>.md`. (Or let the kickoff prompt do it; it's step 1 there.)
4. **Install the skills:**
   ```
   /plugin marketplace add addyosmani/agent-skills
   /plugin install agent-skills@addy-agent-skills
   ```
5. **Accounts and secrets you set up yourself** (agents must never see these values):
   - Supabase project: put the islamicapi.com key in Supabase secrets as `ISLAMICAPI_KEY`.
   - Expo account (for EAS later), Sentry and PostHog projects. Keys go in `.env.local`, which is git-ignored.
6. **Protect secrets** in `.claude/settings.json`:
   ```json
   {
     "permissions": {
       "deny": ["Read(./.env*)", "Read(./**/*.pem)", "Bash(supabase secrets list*)", "Bash(git push --force*)"]
     }
   }
   ```
7. **Start Claude Code with Fable 5.2 as the main model:**
   ```bash
   claude --model claude-fable-5-2
   ```
8. **Turn on auto mode** so goal turns run without stopping for each tool approval (Claude Code docs: Auto mode). In manual mode the goals still work, but you'll approve commands as they come.

Optional: to make runs easier to follow, start each phase in a fresh session (`/clear`, then paste the kickoff prompt's short re-entry version in §4 and the next goal).

---

## 2. Kickoff prompt (paste first, once)

```text
You are the orchestrator for building Usool, a free, ad-free, offline-first mobile app (Expo, iOS + Android) that teaches new Muslims the basics of Islam. It is built as Sadaqah on behalf of the Rehman family. You are running on Claude Fable 5.2. You plan, delegate to subagents, run gates and integrate. You do not write feature code yourself.

READ FIRST, in this order: CLAUDE.md, ARCHITECTURE-ESSENTIALS.md, AGENTS.md (all of it), docs/02-product-roadmap.md, docs/04-product-requirements-doc.md, docs/13-qa-and-testing-plan.md. Skim the other docs so you know what each covers. The prototype frames are in prototype/ (HTML exported from the Claude Design canvas, plus prototype/txt/ with extracted text). The prototype is the visual and behavioural source of truth; PRD §9 lists the only intended deviations.

THEN DO THIS SETUP, and stop for my review when it's done:
1. Make sure .claude/agents/ contains all 22 agent definitions from AGENTS.md Appendix A. Create any that are missing, word for word.
2. Confirm the agent-skills plugin is installed (list the skills you can see). If it isn't, tell me and stop.
3. Write docs/backlog.md: every task for phases G0 to G4 (defined below), each ≤ 1 day, with owner agent, skills, inputs, deliverable, acceptance criteria and dependencies, using the task packet format in AGENTS.md §3.2. Group by phase.
4. Write docs/HUMAN-PENDING.md listing what only Josh or a scholar can do (from README "Decisions that need you", PRD §11 open questions, Roadmap launch gate), each with the date it's needed by.
5. Reply with: the phase plan in 10 lines, the first 10 tasks of G0 you'll dispatch, and any contradiction you found between the docs and the prototype. Ask me at most 3 questions.

PHASES (each will be run later with its own /goal):
G0 Foundations: monorepo, CI, design tokens + 10 primitives, content extraction of the 47 prototype lessons, schema and validators, CONSTRAINTS.md, the verify scripts for every phase.
G1 Engine: domain logic, local database, Edge Functions with a mock upstream, content pack with all 49 lessons, lesson renderer.
G2 Components: all 81 components in docs/11 with stories, tests and accessibility props.
G3 Screens: every screen in PRD §6 wired to data, the 8 E2E journeys passing.
G4 Hardening: accessibility, performance, security, visual fidelity, review packets, launch-readiness report.

HOW YOU RUN EVERY PHASE (keep these rules for the whole build):
- Delegate every task to the owner subagent in AGENTS.md with a full task packet (AGENTS.md §3.2) and name the skills to use. Use the Agent tool with that subagent name.
- Run independent tasks in parallel, at most 6 builders at once. Give each parallel builder its own git worktree and branch (agent/<id>/<task-id>) so they can't collide. Respect the path ownership table in AGENTS.md §3.5.
- Every PR goes through code-reviewer. Anything in supabase/, location, notifications, analytics, storage or new dependencies also goes through security-privacy. High-stakes modules (prayer selection, notifications plan, qiblah maths, OTA content checks, migrations) get a fresh-context doubt review.
- Merge in dependency order, rebase open branches after each merge, keep main green. Commit small and often.
- If a subagent is blocked for more than one attempt, send it to the debugger agent with a minimal reproduction. If a spec question comes up, write it in docs/HUMAN-PENDING.md, pick the most conservative reading, note it in the decision log (Roadmap §7) and keep going.
- Religious content: no agent writes or edits Arabic, Quran text, hadith references or rulings except through content-writer and content-integrity, and nothing is marked scholar-reviewed. ReviewRecords stay "pending" until I add the scholar's sign-off.
- Never weaken a test, skip a test, lower a threshold, add @ts-ignore or eslint-disable, or edit tools/verify/** or CONSTRAINTS.md after G0, to make something pass. Fix the cause or report it.
- Never read .env files or print secrets. The islamicapi.com key lives only in Supabase secrets.
- At the end of every turn while a goal is active, print a 3 to 6 line status: phase, tasks done/total, what's running, blockers.
- Keep docs/11-ui-kit-component-library.md and docs/backlog.md current; docs-keeper updates them after merges.
```

---

## 3. Phase goals (paste one at a time, after the previous one is met)

Each condition is under the 4,000-character limit. Each one ends with a printed proof and a turn cap, so a stuck phase stops and reports instead of running forever.

### G0 · Foundations

```text
/goal Phase G0 (Foundations) of the Usool build is complete, proven in this conversation by the full printed output of `pnpm verify:g0` ending in the line `GATE G0: PASS`.

Work through the G0 tasks in docs/backlog.md as orchestrator, delegating to subagents per AGENTS.md. G0 is done when all of these hold:
1. pnpm + Turborepo monorepo with the layout in ARCHITECTURE.md §3; Expo app boots on iOS simulator and Android emulator (print the build commands' success lines); Storybook runs; local Supabase starts with a mock islamicapi server.
2. CI workflow in .github/workflows runs typecheck, lint (boundaries, no raw hex, no font size under 12, no inline UI strings), tests, content build and gitleaks.
3. packages/design-tokens matches docs/03 §9 exactly, and 10 primitives (Text, ArabicText, Button, IconButton, Card, Tag, ProgressBar, TabBar, ScreenHeader, LessonHeader) exist with stories and tests.
4. tools/extract-prototype has turned the 47 prototype lessons, 58 words, 99 Names, tour profiles, check-in and Schools compared data into content/ files that pass Zod validation; the CT-11 parity test passes for all 47 lessons.
5. CONSTRAINTS.md exists with every threshold from docs/13 §2.
6. tools/verify/ contains verify:g0 to verify:g4 scripts, wired in package.json. Each prints one line per check as `CHECK <name>: PASS|FAIL` and a final `GATE <phase>: PASS (n/n)` or `GATE <phase>: FAIL (n/n)`. The checks for each phase are the exit criteria in this goal and in the G1 to G4 sections of docs/backlog.md, plus the relevant suites in docs/13. verify:g1 to verify:g4 are expected to FAIL now; print them once to show they run.
7. ADRs 001 to 010 are in docs/adr/.
8. docs/HUMAN-PENDING.md is current.

Constraints: no feature screens yet; no content wording changes beyond extraction; nothing marked scholar-reviewed; no secrets read or printed.

Finish by tagging the final G0 commit on main as `g0-complete`, printing `git log --oneline | head -20`, then the full output of `pnpm verify:g0`. If after 60 turns the gate still fails, stop and print a status report with every failing check and its cause.
```

### G1 · Engine

```text
/goal Phase G1 (Engine) of the Usool build is complete, proven in this conversation by the full printed output of `pnpm verify:g1` ending in `GATE G1: PASS`, and `pnpm verify:g0` still ending in `GATE G0: PASS`.

As orchestrator, work through the G1 tasks in docs/backlog.md with the owner subagents. G1 is done when:
1. packages/domain implements prayer selection, avoid windows, Hijri date handling, notifications plan (max 60, quiet hours, DST), qiblah bearing/distance/turn, zakat result, progress and dimensions, continue lesson, Path view, check-in reducer, tour profiles and opening timing, with every case in docs/13 §4.3 (PR, NT, QB, ZK, CI, PG, OP) passing. Domain coverage meets CONSTRAINTS.md.
2. Device prayer times (adhan) match the recorded API fixtures within 2 minutes for every city and date in docs/13 §4.5, and Toronto 29 Nov 2026 matches the prototype exactly.
3. apps/mobile/src/db has the 11 tables from PRD §5.2 with migrations and tests DB-1 to DB-5 passing.
4. supabase/ has the 6 tables with RLS and the Edge Functions prayer-times, fasting, nisab, report-content and config, with EF-1 to EF-8 passing against the mock upstream. No API key in the repo or bundle.
5. content/ holds all 49 lessons (1.1 and 1.2 from docs/09 §4, verbatim), 12 check-ins from docs/09 §5, words, names and copy; content tests CT-1 to CT-12 pass except CT-9, which must report every lesson as "pending scholar review" rather than fail silently.
6. The lesson renderer renders all 49 lessons from the content pack in a test harness with no per-lesson layout code.

Constraints: do not edit tools/verify/** or CONSTRAINTS.md (prove it by printing `git diff --stat g0-complete -- tools/verify CONSTRAINTS.md` with empty output); no skipped tests or new suppressions; religious text only via content-writer and content-integrity; nothing marked scholar-reviewed.

Finish by printing both verify outputs. If the gate still fails after 80 turns, stop and print a status report with each failing check and its cause.
```

### G2 · Components

```text
/goal Phase G2 (Components) of the Usool build is complete, proven in this conversation by the full printed output of `pnpm verify:g2` ending in `GATE G2: PASS`, with verify:g0 and verify:g1 still passing.

As orchestrator, have ui-builder-a and ui-builder-b build every component in docs/11-ui-kit-component-library.md (81 total) in the build order in docs/11 §5, with design-system running the fidelity gate and accessibility running the accessibility gate. G2 is done when:
1. Every component exists in packages/ui, follows the contract in docs/11 §4, uses only design tokens, and has stories for every variant and state plus tests covering render, interaction and accessibility props (docs/13 §4.4 special cases included).
2. Storybook web build has 0 serious or critical axe violations, and visual baselines exist for every story at 390 and 375 pt and at 100% and 200% text.
3. Every component PR included a prototype vs Storybook side-by-side screenshot, and design-system approved it.
4. docs/11 tracker shows Code, Story and Test as ✅ for all 81 rows with proof paths; A11y may be 🟡 until G4 device checks. The summary table is accurate.
5. Prototype issues 1 to 7 in docs/11 §6 are handled as described there.

Constraints: no data fetching inside components; no raw hex or magic numbers; do not edit tools/verify/** or CONSTRAINTS.md (prove it by printing `git diff --stat g0-complete -- tools/verify CONSTRAINTS.md` with empty output); no skipped tests or new suppressions.

Finish by printing the three verify outputs and the docs/11 summary table. If the gate still fails after 80 turns, stop and print a status report.
```

### G3 · Screens

```text
/goal Phase G3 (Screens) of the Usool build is complete, proven in this conversation by the full printed output of `pnpm verify:g3` ending in `GATE G3: PASS`, with verify:g0, verify:g1 and verify:g2 still passing.

As orchestrator, have screens-learn and screens-practice build every screen in PRD §6.0 to §6.17, with prayer-sensors wiring location, heading, haptics, keep-awake and notifications. G3 is done when:
1. Every screen and route in PRD §4.2 exists, built only from packages/ui components, with loading, empty, error and offline states using the copy in docs/09 §7.
2. Every acceptance criterion in PRD §6 has a test or Maestro step that passes; spec-steward confirms the mapping in docs/backlog.md.
3. Maestro journeys E2E-1 to E2E-8 in docs/13 §4.8 pass on the iOS simulator and the Android emulator (print the Maestro summaries).
4. Every intentional deviation in PRD §9 is implemented, and design-system approved a prototype vs app screenshot for every screen.
5. All UI strings come from i18n/en.json; no em dashes in copy; no placeholder text anywhere in the app.
6. Notifications schedule correctly (NT tests plus an on-device check of the scheduled list printed from a debug screen).

Constraints: no logic in route files; no lesson text in code; do not edit tools/verify/** or CONSTRAINTS.md (prove it by printing `git diff --stat g0-complete -- tools/verify CONSTRAINTS.md` with empty output); no skipped tests or new suppressions; nothing marked scholar-reviewed.

Finish by printing all four verify outputs. If the gate still fails after 100 turns, stop and print a status report.
```

### G4 · Hardening and launch readiness

```text
/goal Phase G4 (Hardening) of the Usool build is complete, proven in this conversation by the full printed output of `pnpm verify:g4` ending in `GATE G4: PASS`, all earlier verify scripts still passing, and docs/LAUNCH-READINESS.md printed in full.

As orchestrator, run the hardening work in docs/13 with the accessibility, performance, security-privacy, qa-automation, content-integrity and release-devops agents. G4 is done when:
1. Accessibility: automated checks pass; the A11Y-1 to A11Y-6 scripts in docs/13 §6 are written in docs/a11y-scripts.md with every step that can be automated automated; 200% text and Reduce Motion pass on every screen in tests.
2. Performance: the budgets in CONSTRAINTS.md are measured on release builds on an Android emulator profile matching the low-end device and on an iPhone SE simulator, with results recorded in docs/perf-report.md.
3. Security and privacy: SP-1 to SP-8 pass or are documented with evidence; docs/threat-model.md and docs/privacy.md (App Store privacy label and Play Data safety answers) are complete.
4. Content: content-integrity has produced a scholar review packet for each of the 49 lessons, the 12 check-ins, the words and the Names in docs/review-packets/, with every Arabic block, reference and ruling listed with its source.
5. Release: EAS build profiles for preview, staging and production exist; a staging build succeeds; the store listing text from docs/12 §3.2 is in fastlane or EAS metadata files; a tested rollback procedure is in docs/runbook-release.md.
6. docs/LAUNCH-READINESS.md lists every launch-gate item from docs/13 §12.2 as DONE, or HUMAN-PENDING with owner and date, and nothing else is open. The P0 and P1 bug count is 0.

Constraints: do not edit tools/verify/** or CONSTRAINTS.md (prove it by printing `git diff --stat g0-complete -- tools/verify CONSTRAINTS.md` with empty output); nothing marked scholar-reviewed; no secrets printed; do not submit to the App Store or Play Store.

Finish by printing every verify output and docs/LAUNCH-READINESS.md. If the gate still fails after 80 turns, stop and print a status report.
```

---

## 4. Useful extra prompts

**Re-entry after `/clear` or a new session** (paste before the next goal):
```text
You are the Usool orchestrator on Fable 5.2. Re-read CLAUDE.md, ARCHITECTURE-ESSENTIALS.md, AGENTS.md, docs/backlog.md and docs/HUMAN-PENDING.md, then print the current phase, what's merged, what's open and the last verify output for the current phase. Follow the same orchestration rules as before: delegate to subagents with task packets, at most 6 parallel builders in worktrees, every PR reviewed, never weaken gates.
```

**When a goal stops on its turn cap:**
```text
Print the failing checks from the last verify run. For each, give the root cause in one line and whether it's an agent problem, a spec problem or a human dependency. Send agent problems to the debugger agent, log spec and human items in docs/HUMAN-PENDING.md, then tell me which goal to re-run.
```

**When the scholar signs off a lesson** (you, not an agent, record it):
```text
The scholar reviewer <name, schools> signed off lessons <ids> on <date> with these changes: <changes or "none">. Have content-writer apply any changes, content-integrity re-check them and write the ReviewRecords with that name and date, then rerun the content tests and print CT-9.
```

**Checking a goal while it runs:** type `/goal` on its own to see turns, time, tokens and the checker's latest reason. `/goal clear` stops it.

---

## 5. Why it's set up this way

- **Proof in the transcript.** The /goal checker reads the conversation, not your repo, so every condition asks for printed command output. Vague conditions like "the app is good" let a run end early.
- **Locked gates.** Agents can be tempted to edit a test or a threshold to get to green. Freezing `tools/verify/**` and `CONSTRAINTS.md` after G0, and printing the empty diff as proof, removes that option.
- **One phase per goal.** Smaller conditions are judged more reliably, and you can review between phases.
- **Turn caps.** Each goal stops with a report instead of burning usage on a loop that can't succeed.
- **Humans stay in the loop where it matters.** Scholar review, permission from the publisher and store submission are never automated; the build reaches the point where they're the only things left.
