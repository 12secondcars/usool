# Usool backlog · G0 to G4

**Owner:** orchestrator · **Status:** v2.0 (SwiftUI + FastAPI) · **Written:** 1 Dec 2026 · **Replaces:** the v1.0 Expo backlog
**Reads with:** AGENTS.md §3 (packets, gates, ownership), 02 Roadmap §4 (dates), 04 PRD §6 (screen ACs), 13 QA Plan (case IDs), 11 UI Kit (components)

Every task is at most one day of work for its owner, is written test-first, and becomes a task packet (AGENTS.md §3.1) when it's dispatched. Agents propose changes to this file through a PR; the orchestrator merges them.

---

## 0. How to read a task

Each task below lists every field of the AGENTS.md §3.1 packet. To keep the file readable, four fields that are the same for every task are written once here and expanded into the packet when it's dispatched:

| Field | Standard value |
|---|---|
| **Reviewer** | `code-reviewer` (never the task's own owner). Every PR, no exceptions |
| **Context to read** | `CLAUDE.md`, `ARCHITECTURE-ESSENTIALS.md`, the owner's `.claude/agents/<name>.md` and AGENTS.md §4 section, **plus** the docs listed under "Read" in the task |
| **Read-only paths** | Everything outside "Write" |
| **Done when** | PR open on `agent/<owner>/<task-id>`, CI green, report posted in the AGENTS.md §3.2 format showing the test failing before and passing after, gates approved, docs/11 tracker updated (components) and this file's status updated in the same PR |

**Gates** (AGENTS.md §3.3): `content` · `privacy` · `fidelity` · `a11y` · `founder` · `doubt` · `none`. Component and screen tasks always carry `fidelity` + `a11y`.

**Skills note:** `swiftui-builder`'s definition names `accessibility-engineering`, which isn't in the installed agent-skills set. Packets use `frontend-ui-engineering` (which covers accessibility) plus the `design:accessibility-review` skill instead, until Josh says otherwise (HUMAN-PENDING H-17).

**Prototype paths:** the frames live at `prototype/<Frame>.dc.html` (64 files) with the canvas index in `prototype/canvas.json`. There is no `prototype/project/` folder and no `prototype/txt/` yet; G0-27 generates `prototype/txt/` (decision log, 1 Dec 2026).

**Frame map (lesson → file):** 1.3 `Lesson` · 1.4 `Schools` · 2.1 to 2.8 `Belief1` to `Belief8` · 3.1 `Worship1` · 3.2 `Worship2` · 3.3 `Wudu` · 3.4 `Worship4` · 3.5 `Prayer` · 3.6 `PrayerMore` · 3.7 `Times` · 3.8 `Worship8` · 3.9 `Zakat` · 3.10 to 3.13 `Worship10` to `Worship13` · 4.1 to 4.5 `Heart1` to `Heart5` · 5.1 to 5.4 `Prophet1` to `Prophet4` · 5.5 to 5.7 `Quran1` to `Quran3` · 6.1 to 6.4 `Year1` to `Year4` · 7.1 to 7.8 `Life1` to `Life8`. Screens: Opening `Splash` · Welcome `Main` · Tour `Tour`, `TourBody`, `TourMonths`, `TourRefresh` · Today `Home` · Path `Path` · Check-in `Quiz` · Qiblah `Qibla` · Words `Words` · Names `Names`, `NamesMore` · Heart `Heart` · Circle `Circle` · Schools compared `SchoolsCompare`, `SchoolsCompare2`. (Checked against the board titles in `canvas.json` on 1 Dec 2026.)

**Status:** ⬜ not started · 🟡 in progress · ✅ merged · ⛔ blocked (reason in the row)

---

## Phase summary

| Phase | Window | Tasks | Exit (verified by `make verify-gN`, which prints `GATE GN: PASS`) |
|---|---|---|---|
| G0 Foundations | 1 to 14 Dec 2026 | 36 | Xcode project and API skeleton build in CI; package graph enforced; tokens + 10 primitives with previews and snapshots; 47 lessons extracted and schema-valid; Supabase tables with RLS; CONSTRAINTS.md and all five verify scripts frozen |
| G1 Engine | 15 to 31 Dec 2026 | 48 | Every `UsoolDomain` function tested (PR, NT, QB, ZK, CI, PG, OP suites green); repositories over SwiftData V1; all API routes green against `mock_upstream` (API-1 to API-9); content pack with 49 lessons and 12 check-ins (CT-1 to CT-13); renderer shows all 49 lessons |
| G2 Components | 1 to 7 Jan 2027 | 24 | All docs/11 components Code + Preview + Test ✅ (A11y may stay 🟡 until the G4 device checks: ADR 024, H-37); the catalog accessibility audit passes; platform services (analytics, crash, haptics, network, biometrics) behind protocols |
| G3 Screens | 5 to 14 Jan 2027 | 28 | Every PRD §6 screen wired to data; E2E-1 to E2E-8 green on iPhone 17 and iPhone SE (3rd generation); fidelity baselines approved; TestFlight beta build |
| G4 Hardening | 15 to 22 Jan 2027 | 15 | A11y, performance, security and privacy suites green; fidelity review done; review packets complete; launch-readiness report delivered |

G2 and G3 overlap on purpose (Roadmap Wave 2): screen tasks start as soon as the components they need are ✅.

---

## G0 · Foundations (1 to 14 Dec 2026)

Lanes (AGENTS.md §5 Wave 0): Repo and CI (`test-runner`) · Decisions (`schema-architect`) · Quality bar (orchestrator + `test-runner`) · Tokens (`swiftui-builder`) · Content (`backend-builder`) · Privacy (`code-reviewer`) · Backlog (orchestrator).

### Repo, CI and quality bar

#### G0-01 · Create the Makefile and Brewfile with every CLAUDE.md command · ✅
- **Owner:** test-runner · **Gate:** none · **Depends:** none
- **Skills:** ci-cd-and-automation, test-driven-development, incremental-implementation
- **Read:** CLAUDE.md "Commands"; ARCHITECTURE §3, §8
- **Prototype:** n/a
- **Inputs:** the command list in CLAUDE.md
- **Deliverable:** `Makefile` (every target in CLAUDE.md, `make help` lists them); `Brewfile` (swiftlint, gitleaks, xcbeautify); targets whose tooling doesn't exist yet exit non-zero with "not built yet: <task id>"
- **Acceptance criteria:**
  - [ ] `make help` lists exactly the CLAUDE.md targets, including `verify-g0` to `verify-g4`
  - [ ] `make setup` runs `brew bundle`, `uv sync` in `api/` (when present) and `supabase start`
  - [ ] `make secrets-scan` runs `gitleaks git --redact` and fails on a planted fake key
  - [ ] No target hides a failure (`|| true` is not allowed)
- **Tests to write first:** `tools/verify/tests/test_makefile.py` (pytest): parses CLAUDE.md, asserts each command is a Makefile target; fails before the Makefile exists
- **Out of scope:** the real build and test commands (G0-04), verify scripts (G0-16)
- **Write:** `Makefile`, `Brewfile`, `tools/verify/tests/test_makefile.py`

#### G0-02 · Create the Xcode project with an empty app target · ✅
- **Owner:** test-runner · **Gate:** none · **Depends:** none
- **Skills:** ci-cd-and-automation, source-driven-development, test-driven-development
- **Read:** ARCHITECTURE §3, §4.1; PRD §2, §3
- **Prototype:** n/a
- **Inputs:** none
- **Deliverable:** `ios/Usool.xcodeproj` (targets Usool, UsoolTests, UsoolUITests; schemes Usool and UsoolUITests; deployment target iOS 26.0; Swift 6 language mode, strict concurrency complete); `ios/Usool/UsoolApp.swift` and `RootView.swift` showing a blank black view; `Info.plist` with a solid black launch screen
- **Acceptance criteria:**
  - [ ] `xcodebuild build -scheme Usool -destination 'platform=iOS Simulator,name=iPhone 17'` succeeds with zero warnings
  - [ ] The app launches on iPhone 17 and iPhone SE (3rd generation) simulators
  - [ ] Bundle id and team are read from an `.xcconfig`, not hard-coded, so Josh can set them (H-05)
  - [ ] No third-party package added
- **Tests to write first:** `UsoolUITests/LaunchTests.swift`: launches the app and asserts the root view exists (fails before the target exists)
- **Out of scope:** local packages (G0-03, G0-04), real screens, fastlane (G3-27)
- **Write:** `ios/Usool.xcodeproj/**`, `ios/Usool/**` (this task only; swiftui-builder owns `ios/Usool/**` afterwards), `ios/UsoolUITests/LaunchTests.swift`, `ios/Config/*.xcconfig`

#### G0-03 · Create the eight local Swift packages and enforce the dependency rule · ✅
- **Owner:** schema-architect · **Gate:** none · **Depends:** none
- **Skills:** api-and-interface-design, source-driven-development, documentation-and-adrs
- **Read:** ARCHITECTURE §3 (dependency rule), §4.1; QA §4.1 ST-1, ST-5
- **Prototype:** n/a
- **Inputs:** none
- **Deliverable:** `ios/Packages/{UsoolDesign,UsoolUI,UsoolDomain,UsoolContent,UsoolData,UsoolAPI,UsoolPlatform,UsoolFeatures}/Package.swift` (swift-tools-version 6, `.iOS(.v26)`, each with one source file and a test target); `tools/verify/package_graph.py` that reads every `Package.swift` and checks the graph
- **Acceptance criteria:**
  - [ ] Graph is exactly `UsoolFeatures → UsoolUI | UsoolDomain | UsoolAPI | UsoolData | UsoolContent | UsoolPlatform → UsoolDesign`
  - [ ] `UsoolDomain` has no dependencies and imports only Foundation; `UsoolUI` depends only on `UsoolDesign`
  - [ ] `-warnings-as-errors` set for `UsoolDomain`, `UsoolDesign`, `UsoolUI` (ST-1)
  - [ ] `swift test` passes in each package
- **Tests to write first:** `tools/verify/tests/test_package_graph.py` with fixture `Package.swift` files: a correct graph passes, a `UsoolUI → UsoolData` edge and a `UsoolDomain → SwiftUI` import each fail (ST-5)
- **Out of scope:** real code in the packages; third-party packages (each needs its own ADR line)
- **Write:** `ios/Packages/*/Package.swift`, `ios/Packages/*/Sources/**` placeholders, `ios/Packages/*/Tests/**` placeholders, `tools/verify/package_graph.py`, `tools/verify/tests/test_package_graph.py`

#### G0-04 · Wire the packages into the app and make the build and test targets real · ✅
- **Owner:** test-runner · **Gate:** none · **Depends:** G0-01, G0-02, G0-03
- **Skills:** ci-cd-and-automation, test-driven-development
- **Read:** CLAUDE.md "Commands"; QA §3
- **Prototype:** n/a
- **Inputs:** project from G0-02, packages from G0-03
- **Deliverable:** packages added to the project; `make ios`, `make test-ios`, `make test-domain`, `make test-ui`, `make lint` (Swift half) working; test plans `Usool.xctestplan` (unit + snapshot) and `UsoolUITests.xctestplan`; code coverage on
- **Acceptance criteria:**
  - [ ] `make test-ios` runs every package's tests on iPhone 17 and prints an `xcbeautify` summary
  - [ ] `make test-domain` runs `swift test` in `UsoolDomain` without a simulator in under 30 s
  - [ ] A deliberately failing test makes each target exit non-zero
  - [ ] Coverage report (`xccov`) written to `build/coverage/`
- **Tests to write first:** a temporary failing `@Test` in `UsoolDomain` proves `make test-domain` fails, then is replaced with a passing smoke test
- **Out of scope:** coverage thresholds (G0-15), CI wiring (G0-13)
- **Write:** `Makefile`, `ios/Usool.xcodeproj/**`, `ios/*.xctestplan`

#### G0-05 · Add SwiftLint with the token and string custom rules · ✅
- **Owner:** test-runner · **Gate:** none · **Depends:** G0-03
- **Skills:** constraint-driven-development, test-driven-development, ci-cd-and-automation
- **Read:** CLAUDE.md §4, §6; QA §4.1 ST-2; 03 Design System §9; 11 UI Kit §4
- **Prototype:** n/a
- **Inputs:** none
- **Deliverable:** `.swiftlint.yml` with custom rules: no `Color(red:`/hex initialisers outside `UsoolDesign`; no `.font(.system(size:` outside `UsoolDesign`; no font size literal under 12; no `Text("literal")` with English outside previews and tests; no `print(`; no force unwraps outside tests; `swiftlint:disable` counted (G0-15)
- **Acceptance criteria:**
  - [ ] `swiftlint --strict` passes on the current tree
  - [ ] Each rule fires on its own fixture file and on nothing else
  - [ ] `make lint` runs it
- **Tests to write first:** `tools/verify/tests/test_swiftlint_rules.py`: runs SwiftLint on `tools/verify/fixtures/swiftlint/*.swift` (one violating file and one clean file per rule) and asserts exactly the expected violations
- **Out of scope:** ruff and mypy config (G0-07)
- **Write:** `.swiftlint.yml`, `tools/verify/fixtures/swiftlint/**`, `tools/verify/tests/test_swiftlint_rules.py`, `Makefile`

#### G0-13 · Wire CI to the Makefile and add the guardrail jobs · 🟡 workflows never run on GitHub yet (H-25)
- **Owner:** test-runner · **Gate:** none · **Depends:** G0-04, G0-05, G0-07, G0-15
- **Skills:** ci-cd-and-automation, constraint-driven-development
- **Read:** ARCHITECTURE §8 (CI); QA §2, §4.1; current `.github/workflows/*.yml`
- **Prototype:** n/a
- **Inputs:** the four workflows merged in PR #3
- **Deliverable:** `ios.yml` runs `make lint`, `make ios`, `make test-ios`, `make test-ui` (smoke: E2E-1, E2E-5, E2E-7 once they exist), uploads coverage; `api.yml` adds `supabase start` for API-8 and coverage gates; `content.yml` runs `make content-check`; new `guardrails.yml` runs the G0-15 checks on every PR without a path filter; Dependabot weekly for Swift and Python
- **Acceptance criteria:**
  - [ ] Every workflow calls `make` targets, not ad-hoc commands
  - [ ] Snapshot tests run on one pinned simulator runtime (QA §4.9)
  - [ ] `guardrails` and `gitleaks` run on every PR; path-filtered jobs are not required checks (note in the PR for Josh's branch protection)
  - [ ] macOS minutes: iOS job skips when no iOS path changed
- **Tests to write first:** a throwaway PR branch with a skipped test, a `swiftlint:disable` and an em dash in a fixture must fail `guardrails` (evidence: run links)
- **Out of scope:** release lanes (G3-27), nightly full E2E (G3-22)
- **Write:** `.github/**`

#### G0-14 · Write CONSTRAINTS.md from QA §2 · ✅
- **Owner:** orchestrator with test-runner · **Gate:** founder (Josh approves the numbers once) · **Depends:** none
- **Skills:** constraint-driven-development, planning-and-task-breakdown
- **Read:** QA §2 (every row), AGENTS.md §6; PRD §2 performance
- **Prototype:** n/a
- **Inputs:** QA §2 table
- **Deliverable:** `CONSTRAINTS.md`: every QA §2 dimension with its threshold, how it's enforced (CI job, perf job, review) and the check id that enforces it; a "how to change a number" section (Josh's approval + ADR)
- **Acceptance criteria:**
  - [ ] Every QA §2 row appears with the same number
  - [ ] Every row marked CI names the job and script that enforces it
  - [ ] AGENTS.md §6's "changed files ≥ 90%" is recorded as the per-PR rule and QA's "≥ 95% overall" as the package rule (both kept)
- **Tests to write first:** `tools/verify/tests/test_constraints.py`: parses `CONSTRAINTS.md` and asserts every QA §2 dimension is present with its number and an enforcing check id that exists in `tools/verify/` or `.github/`
- **Out of scope:** the checks themselves (G0-15)
- **Write:** `CONSTRAINTS.md`, `tools/verify/tests/test_constraints.py`

#### G0-15 · Build the guardrail checks that stop a weakened bar · ✅
- **Owner:** test-runner · **Gate:** none · **Depends:** G0-14
- **Skills:** constraint-driven-development, test-driven-development
- **Read:** CONSTRAINTS.md; QA §2, §4.1; CLAUDE.md "How to work"
- **Prototype:** n/a
- **Inputs:** CONSTRAINTS.md
- **Deliverable:** `tools/verify/guardrails.py` with checks: skipped or disabled tests (`.disabled`, `XCTSkip`, `pytest.mark.skip`, `@pytest.mark.xfail`); new suppressions (`swiftlint:disable`, `# type: ignore`, `# noqa`) without an issue-linked exception comment; em dashes in `content/` and `*.xcstrings`; coverage thresholds from `xccov` and `pytest-cov` reports; edits to `tools/verify/**` or `CONSTRAINTS.md` after the G0 freeze tag
- **Acceptance criteria:**
  - [ ] Each check has a failing and a passing fixture
  - [ ] Output names the file and line of every violation
  - [ ] `make verify-g0` will call it (G0-16)
- **Tests to write first:** `tools/verify/tests/test_guardrails.py` with fixtures for every check
- **Out of scope:** SwiftLint rules (G0-05)
- **Write:** `tools/verify/guardrails.py`, `tools/verify/tests/**`, `tools/verify/fixtures/**`

#### G0-16 · Write the verify scripts for G0 to G4 and freeze them · ✅
- **Owner:** test-runner · **Gate:** founder (Josh reviews what each gate checks before the freeze) · **Depends:** G0-01, G0-03, G0-14, G0-15
- **Skills:** constraint-driven-development, ci-cd-and-automation, test-driven-development
- **Read:** this file's phase summary and every task's AC; QA §2, §4; BUILD-PROMPT.md
- **Prototype:** n/a
- **Inputs:** CONSTRAINTS.md, guardrails
- **Deliverable:** `tools/verify/verify_g0.py` to `verify_g4.py` and `make verify-gN`; each runs its phase's checks (counts, suites, coverage, guardrails, tracker state, case-id coverage) and prints a per-check table, then `GATE GN: PASS` or `GATE GN: FAIL` with reasons; a `g0-freeze` git tag recorded in CONSTRAINTS.md
- **Acceptance criteria:**
  - [ ] Each gate only passes when every exit criterion in the phase summary is proven by output
  - [ ] Each gate fails on the current empty repo with a readable list of what's missing
  - [ ] Gates never edit files and never call the network
  - [ ] After the freeze, guardrails fail any diff under `tools/verify/**`
- **Tests to write first:** `tools/verify/tests/test_verify_gates.py`: each gate run against a fixture repo that meets its criteria passes, and against one with a single criterion removed fails naming that criterion
- **Out of scope:** the checks' subjects (built in later phases)
- **Write:** `tools/verify/**`, `Makefile`

### Decisions and contracts

#### G0-06 · Write ADRs 011 to 016 and the supersede notes · ✅
- **Owner:** schema-architect · **Gate:** founder (014 stays Proposed until Josh picks the host, H-06) · **Depends:** none
- **Skills:** documentation-and-adrs, source-driven-development
- **Read:** ARCHITECTURE §11; Roadmap §7
- **Prototype:** n/a
- **Inputs:** ARCHITECTURE §11 table
- **Deliverable:** `docs/adr/011` to `016` using the documentation-and-adrs template; `docs/adr/001` and `009` marked superseded; `docs/adr/README.md` index; ADR 017 "Pinned versions" listing Xcode 26.x, Swift 6, Python and uv versions, with links to the official docs checked; prototype path fix in ARCHITECTURE §3 and §6.2 and CLAUDE.md "Read first" (`prototype/<Frame>.dc.html`, `prototype/txt/` generated by G0-27)
- **Acceptance criteria:**
  - [ ] Each ADR has context, decision, consequences, alternatives and status matching ARCHITECTURE §11
  - [ ] ADR 015 records the ReviewRecord `status: pending | approved` field (decision log, 1 Dec 2026)
  - [ ] Every path in CLAUDE.md and ARCHITECTURE*.md exists or is created by a named task
- **Tests to write first:** `tools/verify/tests/test_adrs.py`: every ADR in ARCHITECTURE §11 has a file with a matching status; every repo path named in CLAUDE.md "Read first" exists or is listed as generated
- **Out of scope:** Phase 2 designs (G1-47)
- **Write:** `docs/adr/**`, `ARCHITECTURE.md`, `ARCHITECTURE-ESSENTIALS.md`, `CLAUDE.md` (path lines only)

#### G0-07 · Create the api/ skeleton with /health · ✅
- **Owner:** backend-builder · **Gate:** privacy · **Depends:** G0-06 (ADR 013 file)
- **Skills:** test-driven-development, api-and-interface-design, security-and-hardening, incremental-implementation
- **Read:** ARCHITECTURE §3 (`api/`), §7; PRD §7.1; QA §4.6
- **Prototype:** n/a
- **Inputs:** ADR 013, ADR 017 versions
- **Deliverable:** `api/pyproject.toml`, `api/uv.lock`, `api/app/main.py` (FastAPI app factory, `/health` returning `{status, version}`), `api/app/limits.py` stub, ruff and mypy `--strict` config, `api/tests/test_health.py`; `make api`, `make test-api`, `make lint` (Python half)
- **Acceptance criteria:**
  - [ ] `make test-api` green, coverage ≥ 85% lines and ≥ 80% branches
  - [ ] ruff and `mypy --strict` clean
  - [ ] Access log format drops the query string from day one
  - [ ] Each dependency (fastapi, uvicorn, pydantic, httpx, slowapi, sqlalchemy, sentry-sdk, pytest, respx, pytest-cov) has an ADR line
- **Tests to write first:** `test_health.py` (200 with the response model), `test_access_log.py` (a request with `?lat=43.65` logs no query string)
- **Out of scope:** real routes (G1), Docker (G1-27)
- **Write:** `api/**` except `api/openapi.json`

#### G0-08 · Write the Supabase migrations for the five MVP tables with RLS · ✅
- **Owner:** schema-architect · **Gate:** doubt, privacy · **Depends:** none
- **Skills:** api-and-interface-design, source-driven-development, doubt-driven-development, security-and-hardening
- **Read:** PRD §5.3; ARCHITECTURE §7 (database exposure); QA §4.6 API-8
- **Prototype:** n/a
- **Inputs:** PRD §5.3 table definitions
- **Deliverable:** `supabase/config.toml`; `supabase/migrations/0001_mvp_tables.sql` (`cache_prayer_times`, `cache_api`, `partner_orgs`, `content_reports`, `app_config`), RLS enabled on every table, no policies for `anon` or `authenticated`; a server role for the API with only the grants the routes need; `supabase/seed/partner_orgs.example.sql` (fake rows, clearly marked, never seeded in staging or production)
- **Acceptance criteria:**
  - [ ] `supabase start` and `supabase db reset` apply cleanly
  - [ ] With the `anon` key every table returns zero rows and every insert fails (API-8)
  - [ ] `content_reports` has no IP or user column; `message` has a 1000-character check
  - [ ] Doubt review notes attached to the PR
- **Tests to write first:** `api/tests/test_rls.py` (API-8) against the local stack, marked to run in CI's API job
- **Out of scope:** Phase 2 sync tables
- **Write:** `supabase/**`, `api/tests/test_rls.py`

#### G0-09 · Define SwiftData `UsoolSchemaV1` and the migration plan scaffold · ✅
- **Owner:** schema-architect · **Gate:** doubt, privacy · **Depends:** G0-03
- **Skills:** api-and-interface-design, deprecation-and-migration, source-driven-development, doubt-driven-development
- **Read:** PRD §5.2; ARCHITECTURE §4.3, §7 (local data), §10; CLAUDE.md "Known gotchas" (SwiftData); QA §4.7
- **Prototype:** n/a
- **Inputs:** PRD §5.2 model table
- **Deliverable:** `UsoolData/Sources/Schema/UsoolSchemaV1.swift` with the 10 models and their unique constraints; `UsoolMigrationPlan` with V1 only; store file protection `.complete`; `ModelContainer` factory (on-disk and in-memory)
- **Acceptance criteria:**
  - [ ] All 10 models with the PRD §5.2 properties, types and uniqueness rules
  - [ ] `Profile.latitude`/`longitude` documented as device-only
  - [ ] A V1 store file is written and committed as a fixture for future DB-2 tests
- **Tests to write first:** `UsoolDataTests/SchemaV1Tests.swift`: DB-1 (fresh in-memory container creates all 10 models), uniqueness on `PrayerLogEntry(date, prayer)` and `PrayerTimesCache(date, areaKey, method, school)`
- **Out of scope:** repositories (G1-16 to G1-19)
- **Write:** `ios/Packages/UsoolData/Sources/Schema/**`, `ios/Packages/UsoolData/Tests/**`

#### G0-10 · Define the content schema in Pydantic and export `content-schema.json` · ✅
- **Owner:** schema-architect · **Gate:** content (structure only; no text changes) · **Depends:** G0-06
- **Skills:** api-and-interface-design, spec-driven-development, source-driven-development
- **Read:** PRD §5.1; 09 Content Spec §2; ARCHITECTURE §5.4, §6
- **Prototype:** n/a
- **Inputs:** PRD §5.1 Swift sketch
- **Deliverable:** `tools/build_content/schema.py` (Stage, Lesson, all 16 Block types, Step, Word, DivineName, CheckIn, TourProfile, ReviewRecord with `status: pending | approved` and `contentHash`, Manifest); `content/content-schema.json` exported from it; `make content-schema`
- **Acceptance criteria:**
  - [ ] Every PRD §5.1 type and field is present with the same names
  - [ ] Field rules from 09 §2.2 enforced where they're structural (title ≤ 48, key points 3 to 5, reflect ≤ 25 words)
  - [ ] Exported JSON Schema is deterministic (same bytes on every run)
- **Tests to write first:** `tools/build_content/tests/test_schema.py`: one valid fixture per block type passes; one invalid fixture per rule fails with a clear message; schema export matches the committed file
- **Out of scope:** validators beyond the schema (G0-30 to G0-33)
- **Write:** `tools/build_content/schema.py`, `tools/build_content/tests/test_schema.py`, `tools/build_content/tests/fixtures/**`, `content/content-schema.json`

#### G0-11 · Mirror the content schema as Codable types in `UsoolContent` · ✅
- **Owner:** schema-architect · **Gate:** none · **Depends:** G0-03, G0-10
- **Skills:** api-and-interface-design, test-driven-development
- **Read:** PRD §5.1; QA §4.2 CT-13
- **Prototype:** n/a
- **Inputs:** `content-schema.json` and its fixtures
- **Deliverable:** `UsoolContent/Sources/Models/*.swift` (`Block` decoded from `{"type": …}`), all `Sendable`
- **Acceptance criteria:**
  - [ ] Every fixture from G0-10 decodes; every invalid fixture fails to decode
  - [ ] Unknown block types fail loudly in debug and are skipped with a Sentry breadcrumb in release (documented)
- **Tests to write first:** `UsoolContentTests/DecodeFixturesTests.swift` (parameterised over the fixture files)
- **Out of scope:** pack loading and SHA checks (G1-36)
- **Write:** `ios/Packages/UsoolContent/Sources/Models/**`, `ios/Packages/UsoolContent/Tests/**`

#### G0-12 · Define the API contract and commit `api/openapi.json` v1 · ✅
- **Owner:** schema-architect (with backend-builder) · **Gate:** privacy · **Depends:** G0-07
- **Skills:** api-and-interface-design, spec-driven-development, security-and-hardening
- **Read:** PRD §7.1; ARCHITECTURE §5, ARCHITECTURE-ESSENTIALS "API"
- **Prototype:** n/a
- **Inputs:** PRD §7.1 route table
- **Deliverable:** `api/app/schemas/*.py` request and response models for all seven routes (routes return 501 until G1); `api/openapi.json` exported by `make openapi`
- **Acceptance criteria:**
  - [ ] `/prayer-times` accepts only `lat`, `lon` (−90..90, −180..180, at most 2 decimal places), `from`, `days` (1 to 30), `method` (allowed set), `school` (1 or 2)
  - [ ] `/directory` accepts no location parameter (API-9)
  - [ ] `/report-content` body: `lessonId`, `blockId`, `contentVersion`, `message` (≤ 1000), `appVersion`; nothing else
- **Tests to write first:** `api/tests/test_contract.py`: exported OpenAPI equals the committed file; a `lat` with 3 decimal places is rejected
- **Out of scope:** route logic (G1-21 to G1-25), Swift client (G1-26)
- **Write:** `api/app/schemas/**`, `api/openapi.json`, `api/tests/test_contract.py`

#### G0-19 · Add the in-house snapshot harness (ADR 012: no third-party package) · ✅
- **Owner:** test-runner (schema-architect adds the ADR line) · **Gate:** none · **Depends:** G0-03, G0-06
- **Skills:** test-driven-development, source-driven-development, ci-cd-and-automation
- **Read:** QA §4.4, §4.9; 11 UI Kit §1, §4
- **Prototype:** n/a
- **Inputs:** none
- **Deliverable:** swift-snapshot-testing (pointfreeco, pinned) as a test-only dependency of `UsoolUI` and `UsoolFeatures`; `SnapshotSupport` helpers: device configs for iPhone 17 (402 pt) and iPhone SE 3rd gen (375 pt), scale, `en_CA` locale, light appearance, Dynamic Type default / AX3 / AX5; `RECORD=1` gate in `make snapshots`
- **Acceptance criteria:**
  - [ ] A sample view snapshot is identical across two runs
  - [ ] Recording only happens with `RECORD=1`; CI never records
  - [ ] Tolerance set to 0.1% (QA §4.9)
- **Tests to write first:** `UsoolUITests/SnapshotHarnessTests.swift`: a sample view at default and AX3 (fails before the harness exists)
- **Out of scope:** component snapshots (each component task)
- **Write:** `ios/Packages/UsoolUI/Tests/SnapshotSupport/**`, `ios/Packages/UsoolUI/Package.swift` (test dependency only, with schema-architect's approval in the PR), `Makefile`

### Tokens and the first 10 components

Component tasks follow the 11 UI Kit §4 contract: snapshot test first (light, default and AX3), then the view, then a `#Preview` per variant and state, then accessibility modifiers and the catalog entry. Gate on every one: **fidelity, a11y**.

#### G0-18 · Build `UsoolDesign`: tokens, type styles and bundled fonts · ✅
- **Owner:** swiftui-builder · **Gate:** fidelity · **Depends:** G0-03
- **Skills:** frontend-ui-engineering, test-driven-development, source-driven-development
- **Read:** 03 Design System §2, §3, §4, §9; CLAUDE.md §4
- **Prototype:** `Home`, `Lesson`, `Splash` (colours and type in use)
- **Inputs:** 03 §9 token file; the font files and licences already in `ios/Usool/Resources/Fonts/` (downloaded 1 Dec 2026, hashes in `SOURCES.md`; keep them byte-identical)
- **Deliverable:** `UsoolDesign/Sources/UsoolDesign/Tokens.swift` exactly as 03 §9; `UsoolFont` type styles from 03 §3.2 and §3.3, each built with `relativeTo:`; `arabicLineSpacing` token; font registration; font files and `OFL.txt` in resources
- **Acceptance criteria:**
  - [ ] Every 03 §9 value present, byte-identical hex values
  - [ ] Contrast: `#007A00` and `#7A6635` on canvas and card ≥ 4.5:1 (computed in tests)
  - [ ] No type style below 12 pt at default size
  - [ ] Both families register and resolve all weights on the simulator
- **Tests to write first:** `UsoolDesignTests/TokenTests.swift` (values, contrast pairs), `FontRegistrationTests.swift` (every weight resolves; font file hashes match `SOURCES.md`)
- **Out of scope:** dark mode (PRD §1.2 non-goal)
- **Write:** `ios/Packages/UsoolDesign/**`

#### G0-20 · Build `UsoolText` and `ArabicText` · ✅
- **Owner:** swiftui-builder · **Gate:** fidelity, a11y · **Depends:** G0-18, G0-19
- **Skills:** frontend-ui-engineering, test-driven-development, incremental-implementation, design:accessibility-review
- **Read:** 11 UI Kit §3.1, §4; 03 §3; CLAUDE.md "Known gotchas" (Arabic in SwiftUI)
- **Prototype:** `Splash`, `Main`, `Prayer`, `Lesson`
- **Inputs:** tokens
- **Deliverable:** `UsoolText` (all 13 styles), `ArabicText` (quran, l, m, s, hidden); previews; catalog entries
- **Acceptance criteria:**
  - [ ] `ArabicText` sets right-to-left on itself only and `accessibilitySpeechLanguage = "ar"`
  - [ ] Arabic wraps without clipping at AX5 (snapshot)
  - [ ] Every style scales with Dynamic Type
- **Tests to write first:** snapshots per style at default and AX3; an accessibility test reading the speech language attribute
- **Out of scope:** `PhraseBlock` (G1-37)
- **Write:** `ios/Packages/UsoolUI/Sources/Primitives/{UsoolText,ArabicText}.swift`, matching tests, `docs/11` rows

#### G0-21 · Build `UsoolButton` and `IconButton` · ✅
- **Owner:** swiftui-builder · **Gate:** fidelity, a11y · **Depends:** G0-20
- **Skills:** frontend-ui-engineering, test-driven-development, design:accessibility-review
- **Read:** 11 UI Kit §3.1, §4 (pressed 0.82, 44 pt)
- **Prototype:** `Lesson`, `Quiz`, `Splash`, `Home`
- **Inputs:** tokens, `UsoolText`
- **Deliverable:** `UsoolButton` styles primary (green `#007A00` pill 56), secondary, on-dark, ghost link; `IconButton` 44 pt with a required accessibility label
- **Acceptance criteria:**
  - [ ] Primary uses `#007A00`, never `#009000`
  - [ ] Pressed opacity 0.82; disabled blocks the action
  - [ ] `IconButton` has no initializer without a label; hit area ≥ 44 × 44
- **Tests to write first:** snapshots per style and state; interaction test (closure fires, disabled doesn't)
- **Out of scope:** `NextLessonButton` (G1-40)
- **Write:** `ios/Packages/UsoolUI/Sources/Primitives/{UsoolButton,IconButton}.swift`, tests, `docs/11` rows

#### G0-22 · Build `Card`, `Tag` and `ProgressBar` · ✅
- **Owner:** swiftui-builder · **Gate:** fidelity, a11y · **Depends:** G0-20
- **Skills:** frontend-ui-engineering, test-driven-development, design:accessibility-review
- **Read:** 11 UI Kit §3.1
- **Prototype:** `Home`, `Path`, `Wudu`, `Times`
- **Inputs:** tokens, `UsoolText`
- **Deliverable:** `Card` (default, feature, tint-gold, tint-green, outlined-gold); `Tag` (essential, recommended, five school tags, neutral) always with a text label; `ProgressBar` (green, gold; 5 and 6 pt) with `accessibilityValue` "n percent"
- **Acceptance criteria:**
  - [ ] Radii and borders from tokens (r20, r22, 1 pt `border.default`)
  - [ ] Tags never rely on colour alone
  - [ ] `ProgressBar` clamps to 0 to 100
- **Tests to write first:** snapshots per variant; accessibility value test for `ProgressBar`
- **Out of scope:** `SegmentedProgress` (G2-01)
- **Write:** `ios/Packages/UsoolUI/Sources/Primitives/{Card,Tag,ProgressBar}.swift`, tests, `docs/11` rows

#### G0-23 · Build `UsoolTabBar` · ✅
- **Owner:** swiftui-builder · **Gate:** fidelity, a11y · **Depends:** G0-21
- **Skills:** frontend-ui-engineering, test-driven-development, design:accessibility-review
- **Read:** 11 UI Kit §3.2; PRD §4.1; ARCHITECTURE §4.1 (navigation)
- **Prototype:** `Home`, `Path`, `Times`, `Words`, `Heart`
- **Inputs:** tokens, SF Symbols chosen to match the prototype icons (listed in the PR)
- **Deliverable:** `UsoolTabBar(selection:onSelect:)` with five tabs, icons and labels always shown, active green 700, inactive muted 600, 78 pt + safe area
- **Acceptance criteria:**
  - [ ] Each tab exposes `.isSelected` and "Tab, n of 5"
  - [ ] Matches the prototype, not the iOS 26 system bar (fidelity screenshot)
  - [ ] Labels don't truncate at AX3 (layout adapts)
- **Tests to write first:** snapshots for each selected tab at default and AX3; interaction test for selection
- **Out of scope:** hosting it in the `TabView` (G3-01)
- **Write:** `ios/Packages/UsoolUI/Sources/Navigation/UsoolTabBar.swift`, tests, `docs/11` row

#### G0-24 · Build `ScreenHeader` and `LessonHeader` · ✅
- **Owner:** swiftui-builder · **Gate:** fidelity, a11y · **Depends:** G0-21, G0-22
- **Skills:** frontend-ui-engineering, test-driven-development, design:accessibility-review
- **Read:** 11 UI Kit §3.2; PRD §6.3 (header), §6.5
- **Prototype:** `Home`, `Path`, `Times`, `Lesson`
- **Inputs:** primitives
- **Deliverable:** `ScreenHeader` (greeting line, title with `.isHeader`, trailing icon buttons); `LessonHeader` (kicker "Stage n · title · Lesson o of m", title, meta "x min read · Essential")
- **Acceptance criteria:**
  - [ ] All values come in as parameters (no counts hard-coded)
  - [ ] Header trait and rotor heading level set
- **Tests to write first:** snapshots (with and without Essential, long titles at AX3)
- **Out of scope:** `LessonTopBar` (G1-42)
- **Write:** `ios/Packages/UsoolUI/Sources/Navigation/{ScreenHeader,LessonHeader}.swift`, tests, `docs/11` rows

#### G0-25 · Add the debug component catalog · ✅
- **Owner:** swiftui-builder · **Gate:** a11y · **Depends:** G0-20
- **Skills:** frontend-ui-engineering, test-driven-development
- **Read:** 11 UI Kit §1 (A11y column), §4 item 5
- **Prototype:** n/a
- **Inputs:** components so far
- **Deliverable:** `ComponentCatalog` view (debug builds only) listing every `UsoolUI` component with every variant; reachable via a launch argument for UI tests
- **Acceptance criteria:**
  - [ ] Not compiled into release builds
  - [ ] A UI test opens it and runs `performAccessibilityAudit()` with 0 issues
- **Tests to write first:** `UsoolUITests/CatalogAuditTests.swift`
- **Out of scope:** the screens themselves
- **Write:** `ios/Packages/UsoolUI/Sources/Catalog/**`, `ios/Usool/Debug/**`, `ios/UsoolUITests/CatalogAuditTests.swift`

### Content extraction and the content tools

#### G0-26 · Extract one lesson frame end to end (2.1) · ✅
- **Owner:** backend-builder · **Gate:** content (extraction must not change meaning) · **Depends:** G0-10
- **Skills:** test-driven-development, incremental-implementation
- **Read:** ARCHITECTURE §6.2; 09 Content Spec §2; this file §0 (frame map)
- **Prototype:** `Belief1` (2.1)
- **Inputs:** `prototype/Belief1.dc.html`
- **Deliverable:** `tools/extract_prototype/` (Python, uv): strips `<script>`/`<svg>`, walks the DOM in order, maps step cards, `lang="ar"` + transliteration + English, "The four schools", "Key points", "Words from this lesson", "Reflect"; writes `content/lessons/2.1.md`
- **Acceptance criteria:**
  - [ ] Output validates against the G0-10 schema
  - [ ] Whitespace-normalised plain text equals the frame's text (CT-11 for one lesson)
  - [ ] Arabic copied byte for byte (no normalisation of Arabic)
- **Tests to write first:** `tools/extract_prototype/tests/test_belief1.py` golden test against a hand-checked expected file (checked by code-reviewer, not typed from memory)
- **Out of scope:** other frames (G0-27, G0-28)
- **Write:** `tools/extract_prototype/**`, `content/lessons/2.1.md`

#### G0-27 · Extract all 47 prototype lessons and generate `prototype/txt/` · ✅
- **Owner:** backend-builder · **Gate:** content · **Depends:** G0-26
- **Skills:** test-driven-development, incremental-implementation
- **Read:** 09 §1.1; ARCHITECTURE §6.2
- **Prototype:** every lesson frame in the §0 frame map
- **Inputs:** 47 lesson frames
- **Deliverable:** `content/lessons/*.md` for the 47 lessons; `content/stages.yaml`; `prototype/txt/<Frame>.txt` (plain text of every frame); `tools/extract_prototype/report.md` listing anything not mapped; `make content-extract` (one-off)
- **Acceptance criteria:**
  - [ ] 47 lesson files, all schema-valid
  - [ ] Unmapped report is empty or every entry has a hand-fix commit reviewed by code-reviewer
  - [ ] No Arabic, Quran text, ruling or reference changed (CT-11 parity for all 47)
  - [ ] Lesson 1.3 header data says lesson 3 of 4 (deviation 6)
  - [ ] Lesson 3.13 has no "Ask a teacher" link block (H-15, dropped 1 Dec 2026), recorded in `content/parity-allowlist.yaml`; its prose is unchanged
- **Tests to write first:** parameterised parity test over all 47 frames (CT-11), written before the batch run
- **Out of scope:** lessons 1.1 and 1.2 (G1-29), check-ins (G1-30)
- **Write:** `tools/extract_prototype/**`, `content/lessons/**`, `content/stages.yaml`, `prototype/txt/**`

#### G0-28 · Extract the inline data: Path, quiz, tour, schools compared, words, names, heart · ✅
- **Owner:** backend-builder · **Gate:** content · **Depends:** G0-26
- **Skills:** test-driven-development, incremental-implementation
- **Read:** ARCHITECTURE §6.2 step 3; 09 §1.2, §7.3
- **Prototype:** `Path`, `Quiz`, `TourBody`, `SchoolsCompare`, `SchoolsCompare2`, `Words`, `Names`, `NamesMore`, `Heart`, `Home`, `Times`
- **Inputs:** inline script data in those frames
- **Deliverable:** `content/words.yaml` (58), `content/names.yaml` (99), `content/tour.yaml` (3 × 8, lesson count as `{lessonCount}`), `content/heart.yaml` (4 + 7 + 7), `content/schools-compared.yaml` (parts 1 and 2), `content/quiz-1.3.yaml` (prototype check-in), `content/fixtures/toronto-2026-11-29.yaml` (Today/Times snapshot for tests only)
- **Acceptance criteria:**
  - [ ] Counts: 58 words (16/25/17), 99 names, 3 × 8 tour stops, 4/7/7 heart items
  - [ ] Text verbatim from the prototype, except the 09 §7.3 tour changes (lesson count, the added Settings tip, and the three dropped tips: two "Ask a teacher" and "Message or meet up with your mentor")
  - [ ] Snapshot data stored as a test fixture, never as app content
- **Tests to write first:** count and parity tests per file
- **Out of scope:** check-ins for the 12 Essentials (G1-30)
- **Write:** `tools/extract_prototype/**`, `content/*.yaml`, `content/fixtures/**`

#### G0-29 · Pin the Quran Uthmani snapshot · ✅ pinned 2 Dec 2026 (H-16 approved)
- **Owner:** backend-builder · **Gate:** content, founder (Josh approves the download, H-16) · **Depends:** G0-10
- **Skills:** source-driven-development, security-and-hardening, test-driven-development
- **Read:** 09 §0, §6.1; QA CT-4
- **Prototype:** n/a
- **Inputs:** list of every Quran reference used in the extracted lessons
- **Deliverable:** `tools/build_content/fetch_quran.py` (downloads only the referenced surahs from quranenc.com, writes `content/sources/quran-uthmani.json` and its SHA-256 into `content/sources/SOURCES.md`); the file committed after Josh approves
- **Acceptance criteria:**
  - [ ] Covers every Quran reference in `content/`
  - [ ] SHA-256 recorded and checked on every build
  - [ ] Script never runs in CI (offline build)
- **Tests to write first:** `tools/build_content/tests/test_quran_snapshot.py` (hash matches; every referenced verse is present)
- **Out of scope:** comparing lesson text (G0-31)
- **Write:** `tools/build_content/fetch_quran.py`, `content/sources/**`, tests

#### G0-30 · Content validators: schema, counts and cross-references (CT-1, CT-2, CT-3, CT-10) · ✅
- **Owner:** backend-builder · **Gate:** content · **Depends:** G0-10, G0-27, G0-28
- **Skills:** test-driven-development, incremental-implementation
- **Read:** QA §4.2; 09 §2
- **Prototype:** n/a
- **Inputs:** `content/`
- **Deliverable:** `tools/build_content/validate.py` with CT-1, CT-2, CT-3, CT-10; `make content-check` (partial)
- **Acceptance criteria:**
  - [ ] Counts read from `content/`, never hard-coded in app code (the expected numbers live only in the test)
  - [ ] In G0, CT-2 expects 47 lessons extracted plus 2 pending (1.1, 1.2) and reports the gap clearly
- **Tests to write first:** pytest per check with failing fixtures
- **Out of scope:** Arabic and style checks (G0-31)
- **Write:** `tools/build_content/**` except `schema.py`

#### G0-31 · Content validators: Arabic integrity, phrases, schools and style lint (CT-4 to CT-8) · ✅ CT-4 13/13 against the snapshot; CT-7 built
- **Owner:** backend-builder · **Gate:** content · **Depends:** G0-29, G0-30
- **Skills:** test-driven-development, security-and-hardening
- **Read:** QA §4.2; 09 §2.2, §3; CLAUDE.md §1, §6
- **Prototype:** n/a
- **Inputs:** `content/`, Quran snapshot
- **Deliverable:** CT-4 (byte-for-byte Quran), CT-5, CT-6, CT-7 (standard footer), CT-8 (no em dashes, ﷺ after "the Prophet", banned placeholders)
- **Acceptance criteria:**
  - [ ] Any mismatch reports lesson id, block id and the first differing character position
  - [ ] Validators never rewrite content
- **Tests to write first:** fixtures for each failure (a vowel mark changed, a missing ﷺ, an em dash, a `[MENTOR NAME]`)
- **G0 review note (code-reviewer, 1 Dec 2026):** four Quran passages were extracted as `phrase` blocks (3.5 al-Fatihah and al-Ikhlas, 2.2 al-Ikhlas, 6.3 al-Qadr), so CT-4 and the ReviewRecord source rows miss them. Before the snapshot lands (H-16), make them `quran` blocks with refs (content gate) or teach CT-4 and `reviews.py` to find Quran text in phrases, then add the Uthmani source row to those records
- **Out of scope:** review records (G0-32)
- **Write:** `tools/build_content/**` except `schema.py`

#### G0-32 · Build the content pack: manifest, SHA-256, review gate (CT-9, CT-12) · ✅
- **Owner:** backend-builder · **Gate:** content · **Depends:** G0-30, G0-34
- **Skills:** test-driven-development, security-and-hardening
- **Read:** ARCHITECTURE §5.4; QA CT-9, CT-12
- **Prototype:** n/a
- **Inputs:** validated content
- **Deliverable:** `make content` emits `content-pack.json` + `manifest.json` (`version`, `sha256`, `schemaVersion`, `lessonCount`, `minAppVersion`), copies them to `ios/Usool/Resources/`; CT-9 fails a lesson whose ReviewRecord hash is stale and reports (doesn't fail) `status: pending` until the launch gate; `--review-packet <lessonId>` export
- **Acceptance criteria:**
  - [ ] Pack build is deterministic (same input → same SHA)
  - [ ] CT-12 green; CT-9 passes with pending records and fails on a stale hash; at the launch gate it also fails any record that isn't `approved`
- **Tests to write first:** determinism test; CT-9 fixtures (pending, approved and current, approved and stale)
- **Out of scope:** Swift loader (G1-36)
- **Write:** `tools/build_content/**` except `schema.py`, `ios/Usool/Resources/content-pack.json`, `ios/Usool/Resources/manifest.json`

#### G0-33 · Prototype parity check in CI (CT-11) · ✅
- **Owner:** backend-builder · **Gate:** content · **Depends:** G0-27, G0-32
- **Skills:** test-driven-development
- **Read:** ARCHITECTURE §6.2 step 5; QA CT-11
- **Prototype:** all 47 lesson frames
- **Inputs:** built pack, `prototype/txt/`
- **Deliverable:** CT-11 in `make content-check` with `content/parity-allowlist.yaml` (each entry needs a ReviewRecord reference)
- **Acceptance criteria:**
  - [ ] 47/47 lessons match or are allowlisted with a reason
  - [ ] Allowlist entries without a ReviewRecord reference fail
- **Tests to write first:** fixture lesson with one changed word fails; same with an allowlist entry passes
- **Out of scope:** none
- **Write:** `tools/build_content/**`, `content/parity-allowlist.yaml`

#### G0-34 · Create pending ReviewRecords for every extracted lesson · ✅
- **Owner:** code-reviewer · **Gate:** content · **Depends:** G0-10, G0-27
- **Skills:** source-driven-development, code-review-and-quality
- **Read:** 09 §6; CLAUDE.md §1
- **Prototype:** n/a
- **Inputs:** extracted lessons
- **Deliverable:** `content/reviews/<id>.yaml` for each lesson with `status: pending`, `contentHash`, the sources from 09 §6.1 that apply, `reviewedBy: []`
- **Acceptance criteria:**
  - [ ] No record says `approved`
  - [ ] Each record lists the sources its lesson relies on (09 §6.1, §6.2)
- **Tests to write first:** CT-9 run shows every lesson with a pending record (fails before the records exist)
- **Out of scope:** approval (Josh, H-03)
- **Write:** `content/reviews/**`

### Privacy

#### G0-36 · Threat model v1 · ✅
- **Owner:** code-reviewer · **Gate:** privacy · **Depends:** none
- **Skills:** security-and-hardening, code-review-and-quality
- **Read:** ARCHITECTURE §7, §10; PRD §8; 01 Market §6; QA §7
- **Prototype:** n/a
- **Inputs:** ARCHITECTURE §7 table
- **Deliverable:** `docs/threat-model.md`: assets, trust boundaries (device, API, Supabase, islamicapi.com, PostHog, Sentry), STRIDE per boundary, controls mapped to SP-1 to SP-9 and the tasks that build them
- **Acceptance criteria:**
  - [ ] Every ARCHITECTURE §7 threat present with its control and owning task
  - [ ] Religious affiliation treated as sensitive data throughout
- **Tests to write first:** n/a (document); `verify_g0` checks the file exists and each SP id is referenced
- **Out of scope:** privacy label (G0-37)
- **Write:** `docs/threat-model.md`

#### G0-37 · Privacy notes and App Store privacy label draft · ✅
- **Owner:** code-reviewer · **Gate:** privacy · **Depends:** G0-36
- **Skills:** security-and-hardening, code-review-and-quality
- **Read:** PRD §8; 10 Onboarding §6; ARCHITECTURE §7
- **Prototype:** n/a
- **Inputs:** event list, data model
- **Deliverable:** `docs/privacy.md`: data inventory (device, server, third parties), App Store privacy label answers, `PrivacyInfo.xcprivacy` required-reason API list (draft), purpose strings to use (from 09 §7.5)
- **Acceptance criteria:**
  - [ ] Every SwiftData model, Postgres table, PostHog event and Sentry field listed with purpose and retention
  - [ ] "Data not linked to you" and "not used for tracking" justified line by line
- **Tests to write first:** n/a (document); `verify_g0` checks every PRD §5.2 model and §5.3 table name appears
- **Out of scope:** the final manifest (G4-07)
- **Write:** `docs/privacy.md`

### Backlog

#### G0-38 · Write the backlog and the human-pending list · ✅
- **Owner:** orchestrator · **Gate:** founder · **Depends:** none
- **Skills:** planning-and-task-breakdown, spec-driven-development, context-engineering
- **Read:** every doc in `docs/`, AGENTS.md, ARCHITECTURE.md
- **Prototype:** all frames (contradiction check)
- **Inputs:** the kit
- **Deliverable:** `docs/backlog.md`, `docs/HUMAN-PENDING.md`, decision log entries in Roadmap §7
- **Acceptance criteria:**
  - [x] Every task ≤ 1 day with all §3.1 fields
  - [x] Every PRD §6 screen and every QA case id is owned by a task
- **Tests to write first:** n/a (planning)
- **Out of scope:** dispatching
- **Write:** `docs/backlog.md`, `docs/HUMAN-PENDING.md`, `docs/02-product-roadmap.md` (§7 only)

**G0 numbering note:** G0-17 and G0-35 are intentionally unused (merged into G0-16 and G1-35).

---

## G1 · Engine (15 to 31 Dec 2026)

Lanes (AGENTS.md §5 Wave 1): Domain (`formulas-engineer`) · API (`backend-builder`) · Data (`swiftui-builder`, `schema-architect`) · Content (`backend-builder`, `code-reviewer`) · Renderer (`swiftui-builder`). The UI Kit's "week 2" components (11 UI Kit §5) are built here because the renderer needs them.

### Domain logic (`UsoolDomain`, Swift Testing, fixed `now`, `TimeZone`, `Calendar`)

Every formulas-engineer task: tests first with injected clock, time zone and calendar; parameterised `@Test(arguments:)` for tables; property-style edge tests (midnight, DST, poles, date line); ≥ 95% line coverage on `UsoolDomain`; **doubt** gate on every change (AGENTS.md §4).

#### G1-01 · Prayer schedule types and `next(after:)` (PR-1, PR-3, PR-4) · ✅ merged 3 Dec 2026; doubt review in progress
- **Owner:** formulas-engineer · **Gate:** doubt · **Depends:** G0-03, G0-28 (Toronto fixture)
- **Skills:** test-driven-development, source-driven-development, doubt-driven-development
- **Read:** PRD §5.4 (next prayer), §6.3; QA §4.3 Prayer selection; CLAUDE.md "Known gotchas"
- **Prototype:** `Home`, `Times`
- **Inputs:** `content/fixtures/toronto-2026-11-29.yaml`
- **Deliverable:** `PrayerName`, `PrayerDay`, `PrayerSchedule` value types; `PrayerSchedule.next(after:)`
- **Acceptance criteria:**
  - [ ] PR-1: Toronto 29 Nov 2026 13:00 (Maliki) → ʿAsr 2:24 PM
  - [ ] PR-3: 18:30 → tomorrow's Fajr
  - [ ] PR-4: 23:59:59 → 00:00:00 keeps next = Fajr
- **Tests to write first:** `PrayerScheduleTests` with PR-1, PR-3, PR-4 cases
- **Out of scope:** Hanafi ʿAsr (G1-02), device fallback (G1-03)
- **Write:** `ios/Packages/UsoolDomain/Sources/Prayer/**`, `ios/Packages/UsoolDomain/Tests/Prayer/**`

#### G1-02 · Hanafi ʿAsr merge and prayer descriptions (PR-2) · ✅ merged 3 Dec 2026; doubt review in progress
- **Owner:** formulas-engineer · **Gate:** doubt · **Depends:** G1-01
- **Skills:** test-driven-development, doubt-driven-development
- **Read:** PRD §5.4 (ʿAsr shown), §6.3; 09 §7.4 (`today.prayerDesc.*`); CLAUDE.md "Hanafi ʿAsr"
- **Prototype:** `Home`, `Times`
- **Inputs:** school=1 and school=2 payloads from the fixture
- **Deliverable:** merge of both ʿAsr times; `PrayerSchedule.mainAsr(for: school)`; description inputs for Today and Prayer
- **Acceptance criteria:**
  - [ ] PR-2: Hanafi → next ʿAsr 3:01 PM, description carries 2:24 PM
  - [ ] `unsure`, Maliki, Shafiʿi, Hanbali → standard ʿAsr with Hanafi time in the description
- **Tests to write first:** PR-2 and a five-school table test
- **Out of scope:** UI copy rendering
- **Write:** `ios/Packages/UsoolDomain/Sources/Prayer/**`, tests

#### G1-03 · Adhan Swift fallback and gap filling (PR-9) · ✅ merged 3 Dec 2026; doubt review in progress; device path is 1 min off the prototype for Zuhr and both ʿAsr times (H-30)
- **Owner:** formulas-engineer (schema-architect adds the ADR line for Adhan Swift) · **Gate:** doubt · **Depends:** G1-01, G0-06
- **Skills:** test-driven-development, source-driven-development, doubt-driven-development
- **Read:** ARCHITECTURE §5.1; PRD §3 (prayer times); ADR 004
- **Prototype:** `Times`
- **Inputs:** Adhan Swift docs for the pinned version
- **Deliverable:** `DeviceCalculator` protocol in `UsoolDomain`; Adhan Swift implementation in `UsoolPlatform` (so `UsoolDomain` stays Foundation-only); `PrayerSchedule.build(api:device:dates:)` filling missing dates with `source = device`
- **Acceptance criteria:**
  - [ ] PR-9: payload missing a date → that date from the device, `source = device`
  - [ ] `UsoolDomain` still imports only Foundation (ST-5)
- **Tests to write first:** PR-9 with a stub calculator in `UsoolDomain`; an integration test in `UsoolPlatform` with real Adhan Swift for Toronto
- **Out of scope:** parity across cities (G1-07)
- **Write:** `ios/Packages/UsoolDomain/Sources/Prayer/**`, `ios/Packages/UsoolPlatform/Sources/PrayerCalc/**`, tests

#### G1-04 · Daylight saving and time zone changes (PR-5, PR-7) · ✅ merged 3 Dec 2026; doubt review in progress
- **Owner:** formulas-engineer · **Gate:** doubt · **Depends:** G1-03
- **Skills:** test-driven-development, debugging-and-error-recovery, doubt-driven-development
- **Read:** QA PR-5, PR-7; CLAUDE.md "After ʿIshaʾ" and DST dates
- **Prototype:** n/a
- **Inputs:** Toronto DST dates (14 Mar 2027, 7 Nov 2027)
- **Deliverable:** schedule recomputation on time zone change; DST-safe date arithmetic
- **Acceptance criteria:**
  - [ ] PR-5: no duplicate or missing prayer across both 2027 transitions
  - [ ] PR-7: Toronto → Vancouver recomputes and flags the notification plan for rebuild
- **Tests to write first:** PR-5 and PR-7 cases
- **Out of scope:** scheduling itself (G1-08, G1-09)
- **Write:** `ios/Packages/UsoolDomain/Sources/Prayer/**`, tests

#### G1-05 · High-latitude rule (PR-8) · ✅ merged 3 Dec 2026; rule changed to Adhan's twilight angle on 7 Dec 2026 (H-36 (b), Josh); guard against Adhan's wrong angle solutions merged 7 Dec 2026 after doubt review, low follow-ups in H-36
- **Owner:** formulas-engineer · **Gate:** doubt · **Depends:** G1-03; H-04 (rule choice, conservative default meanwhile)
- **Skills:** test-driven-development, source-driven-development, doubt-driven-development
- **Read:** QA PR-8; PRD §11 Q4; CLAUDE.md "High latitudes"
- **Prototype:** n/a
- **Inputs:** Adhan Swift high-latitude options
- **Deliverable:** high-latitude rule applied when Fajr/ʿIshaʾ are undefined; a `ruleNote` the UI can show
- **Acceptance criteria:**
  - [ ] PR-8: Iqaluit 21 Jun 2027 → no undefined Fajr or ʿIshaʾ; note present
  - [ ] Until H-04 is answered, the rule is Adhan Swift's recommended default for the method, logged in the decision log
- **Tests to write first:** PR-8 plus a sweep over latitudes 55° to 70° asserting every prayer is defined
- **Out of scope:** UI note styling
- **Write:** `ios/Packages/UsoolDomain/Sources/Prayer/**`, `ios/Packages/UsoolPlatform/Sources/PrayerCalc/**`, tests

#### G1-06 · Avoid windows and the Hijri date (PR-6) · ✅ merged 3 Dec 2026; doubt review in progress
- **Owner:** formulas-engineer · **Gate:** doubt · **Depends:** G1-01
- **Skills:** test-driven-development, source-driven-development
- **Read:** QA PR-6; PRD §3 (Hijri), §6.10; CLAUDE.md "Hijri date"
- **Prototype:** `Times`, `Home`
- **Inputs:** fixture
- **Deliverable:** `PrayerSchedule.avoidWindows(for:)`; `HijriDate` from the API value, with `Calendar(identifier: .islamicUmmAlQura)` offline
- **Acceptance criteria:**
  - [ ] PR-6: sunrise 7:29 to 7:44, before noon 11:56 to 12:06, sunset 4:28 to 4:43
  - [ ] Hijri shown is the API's for the civil date when present
- **Tests to write first:** PR-6; Hijri API-vs-offline table
- **Out of scope:** none
- **Write:** `ios/Packages/UsoolDomain/Sources/Prayer/**`, tests

#### G1-07 · Prayer-time parity against recorded fixtures (QA §4.5) · ✅ 9 Dec 2026: fixtures recorded 7 Dec (H-08), suite restated on Josh's approval of 8 Dec (H-36 (c), QA §4.5), passes in the full gates at `8f01949`; ADR 023 (CONSTRAINTS wording) accepted by Josh and applied 9 Dec 2026
- **Owner:** formulas-engineer · **Gate:** doubt · **Depends:** G1-03, G1-05, G1-20; H-08 (Josh records fixtures)
- **Skills:** test-driven-development, debugging-and-error-recovery, doubt-driven-development
- **Read:** QA §4.5; ARCHITECTURE §5.1 (parity)
- **Prototype:** `Times`
- **Inputs:** `api/tests/fixtures/islamicapi/*.json`
- **Deliverable:** parity suite over 21 cities × the QA dates × methods × both ʿAsr schools
- **Acceptance criteria:**
  - [ ] Every prayer within ±2 min of the API, as restated in QA §4.5 on 8 Dec 2026 (H-36 (c)): whole-hour days compared after moving the API by 60 min; ʿAsr exceptions only in the named, pinned table of known API differences
  - [ ] Toronto 29 Nov 2026 equals the prototype exactly (Fajr 6:04, Sunrise 7:29, Zuhr 12:06, ʿAsr 2:24 / Hanafi 3:01, Maghrib 4:43, ʿIshaʾ 6:08)
  - [ ] Any city outside tolerance is reported, never "fixed" by adjusting the expected value
- **Tests to write first:** the parameterised parity suite (fails until fixtures and fallback exist)
- **Out of scope:** nightly live run (G3-22)
- **Write:** `ios/Packages/UsoolPlatform/Tests/Parity/**`

#### G1-08 · `NotificationPlan.make()` (NT-1, NT-2, NT-5) · ✅ merged 3 Dec 2026; doubt rounds 1 and 2 fixed and merged
- **Owner:** formulas-engineer · **Gate:** doubt · **Depends:** G1-04
- **Skills:** test-driven-development, doubt-driven-development
- **Read:** ARCHITECTURE §5.2; PRD §7.2; CLAUDE.md "64 pending"; 09 §7.6
- **Prototype:** n/a
- **Inputs:** schedule types
- **Deliverable:** pure `NotificationPlan.make(times:prefs:now:)` → `[PlannedNotification]` (≤ 60)
- **Acceptance criteria:**
  - [ ] NT-1: 12 days, all on → exactly 60, chronological, none in the past
  - [ ] NT-2: Fajr off, quiet hours 22:00 to 05:00 → none for Fajr, none inside quiet hours
  - [ ] NT-5: correct local fire times across a DST boundary
- **Tests to write first:** NT-1, NT-2, NT-5
- **Out of scope:** `UNUserNotificationCenter` (G1-09)
- **Write:** `ios/Packages/UsoolDomain/Sources/Notifications/**`, tests

#### G1-09 · `NotificationScheduler` diff in `UsoolPlatform` (NT-3, NT-4) · ✅ merged 3 Dec 2026; doubt round 2 fixed; real-device checks in H-35
- **Owner:** formulas-engineer · **Gate:** doubt, privacy · **Depends:** G1-08, G0-09
- **Skills:** test-driven-development, source-driven-development, doubt-driven-development
- **Read:** ARCHITECTURE §5.2; PRD §7.2
- **Prototype:** n/a
- **Inputs:** plan, `NotificationSchedule` model
- **Deliverable:** `NotificationCenterProtocol` + live and recording mock; scheduler that diffs the plan against stored `NotificationSchedule` rows and only adds/removes changes; triggers enumerated (first open of day, place, method/school, prefs, `NSSystemTimeZoneDidChange`)
- **Acceptance criteria:**
  - [ ] NT-3: unchanged prefs → zero add/remove calls
  - [ ] NT-4: location change → all future requests replaced
  - [ ] Never requests authorization itself (only the permission flow does, G3-20)
- **Tests to write first:** NT-3, NT-4 with the recording mock
- **Out of scope:** permission UI (G3-20)
- **Write:** `ios/Packages/UsoolPlatform/Sources/Notifications/**`, tests

#### G1-10 · Qiblah bearing, distance and turn (QB-1 to QB-15) · ✅
- **Owner:** formulas-engineer · **Gate:** doubt · **Depends:** G0-03
- **Skills:** test-driven-development, source-driven-development, doubt-driven-development
- **Read:** PRD §6.11 (maths); QA §4.3 Qiblah; ARCHITECTURE §5.3
- **Prototype:** `Qibla`
- **Inputs:** QA reference table
- **Deliverable:** `Qiblah.bearing(from:)`, `distanceKm(from:)`, `turn(bearing:heading:)` (instruction + aligned ±5°), `shortestRotation(from:to:)`
- **Acceptance criteria:**
  - [ ] QB-1 to QB-12 within 0.1° and 1 km
  - [ ] QB-13: at the Kaʿbah → defined, no NaN, "at the Kaʿbah" state
  - [ ] QB-14, QB-15 exact
- **Tests to write first:** the QB table as a parameterised test
- **Out of scope:** heading smoothing (G1-15)
- **Write:** `ios/Packages/UsoolDomain/Sources/Qiblah/**`, tests

#### G1-11 · `Zakat.result` (ZK-1 to ZK-5) · ✅
- **Owner:** formulas-engineer · **Gate:** doubt · **Depends:** G0-03
- **Skills:** test-driven-development
- **Read:** PRD §6.12; QA ZK; 09 §8
- **Prototype:** `Zakat`
- **Inputs:** gold 14,223.36 and silver 1,192.01 CAD
- **Deliverable:** `Zakat.result(amount:nisab:)` with `Decimal` maths and a locale-aware parser
- **Acceptance criteria:**
  - [ ] ZK-1 to ZK-5 exactly, including ≥ at thresholds and invalid input → 0
- **Tests to write first:** ZK table
- **Out of scope:** UI
- **Write:** `ios/Packages/UsoolDomain/Sources/Zakat/**`, tests

#### G1-12 · Check-in reducer (CI-1 to CI-4) · ✅
- **Owner:** formulas-engineer · **Gate:** none · **Depends:** G0-03
- **Skills:** test-driven-development
- **Read:** PRD §6.6; QA CI
- **Prototype:** `Quiz`
- **Inputs:** none
- **Deliverable:** `Checkin.State`, `Checkin.Action`, `Checkin.reduce(_:_:)`
- **Acceptance criteria:**
  - [ ] CI-1 to CI-4 exactly, including verdict strings as keys (copy from the String Catalog)
- **Tests to write first:** CI table
- **Out of scope:** UI
- **Write:** `ios/Packages/UsoolDomain/Sources/Checkin/**`, tests

#### G1-13 · Progress, Continue and Path view (PG-1 to PG-4) · ✅
- **Owner:** formulas-engineer · **Gate:** none · **Depends:** G0-11
- **Skills:** test-driven-development
- **Read:** PRD §5.4, §6.3, §6.4; QA PG
- **Prototype:** `Home`, `Path`
- **Inputs:** stage and lesson ids (as values, no content import in `UsoolDomain`)
- **Deliverable:** `Progress.dimensions(_:)`, `Progress.continueLesson(_:)`, `PathView.build(stages:progress:filter:)`, stage badge state
- **Acceptance criteria:**
  - [ ] PG-1 to PG-4; denominators 25/19/5 derived from stage membership, asserted in tests
- **Tests to write first:** PG table
- **Out of scope:** UI
- **Write:** `ios/Packages/UsoolDomain/Sources/Progress/**`, tests

#### G1-14 · Tour profiles and Opening timing (PG-5, OP-1, OP-2) · ✅
- **Owner:** formulas-engineer · **Gate:** none · **Depends:** G0-28
- **Skills:** test-driven-development
- **Read:** PRD §6.0, §6.2; QA PG-5, OP; ARCHITECTURE §4.4
- **Prototype:** `Splash`, `TourBody`
- **Inputs:** `content/tour.yaml`
- **Deliverable:** `Tour.profile(for:)`, `Opening.shouldShow(...)`, `Opening.shouldRoute(elapsed:ready:)`
- **Acceptance criteria:**
  - [ ] PG-5, OP-1, OP-2 exactly (0.5 s tap minimum, 2.0 s, 3.0 s cap, 30 min resume)
- **Tests to write first:** PG-5, OP-1, OP-2
- **Out of scope:** UI
- **Write:** `ios/Packages/UsoolDomain/Sources/{Tour,Opening}/**`, tests

#### G1-15 · Location and heading services in `UsoolPlatform` · ✅ merged 3 Dec 2026
- **Owner:** formulas-engineer · **Gate:** doubt, privacy · **Depends:** G1-10
- **Skills:** test-driven-development, source-driven-development, doubt-driven-development
- **Read:** ARCHITECTURE §5.3; CLAUDE.md "Compass", "Swift 6 strict concurrency"; 09 §7.5
- **Prototype:** `Qibla`
- **Inputs:** CoreLocation docs for iOS 26
- **Deliverable:** `LocationProviding`, `HeadingProviding` protocols; live (main-actor `CLLocationManager`, When In Use only, `trueHeading` when ≥ 0 else `magneticHeading`, `headingOrientation` from interface orientation, α = 0.25 low-pass) and scripted mock implementations; `roundedAreaKey` (2 dp)
- **Acceptance criteria:**
  - [ ] Mock heading streams drive tests deterministically
  - [ ] Coordinates leave this module only as full precision to the device model, or rounded via `roundedAreaKey`
  - [ ] No background location capability
- **Tests to write first:** smoothing across 350° → 10°; heading source selection; rounding table
- **Out of scope:** permission prompt UI (G2-18)
- **Write:** `ios/Packages/UsoolPlatform/Sources/{Location,Heading}/**`, tests

### Local data (`UsoolData`)

#### G1-16 · Repositories: Profile, LessonProgress, CheckinAttempt, ReflectionNote · ✅
- **Owner:** swiftui-builder · **Gate:** privacy · **Depends:** G0-09
- **Skills:** test-driven-development, incremental-implementation
- **Read:** PRD §5.2; ARCHITECTURE §4.3, §7 (local data)
- **Prototype:** n/a
- **Inputs:** `UsoolSchemaV1`
- **Deliverable:** actor repositories over an injected `ModelContainer`; reflection notes with `.complete` file protection
- **Acceptance criteria:**
  - [ ] Views never see `ModelContext`
  - [ ] One reflection note per lesson (unique)
- **Tests to write first:** in-memory container tests for every repository method
- **Out of scope:** export and reset (G1-19)
- **Write:** `ios/Packages/UsoolData/Sources/Repositories/**`, tests

#### G1-17 · Repositories: PrayerLog, Dhikr, HeartCheckin and Settings · ✅
- **Owner:** swiftui-builder · **Gate:** privacy · **Depends:** G0-09
- **Skills:** test-driven-development, incremental-implementation
- **Read:** PRD §5.2 (`@AppStorage` keys); CLAUDE.md "reset at local midnight"
- **Prototype:** n/a
- **Inputs:** schema
- **Deliverable:** prayer log toggle (unmark deletes), dhikr counter per local date, heart check-ins, `SettingsRepository` over `@AppStorage` with every PRD §5.2 key and default
- **Acceptance criteria:**
  - [ ] Ticks and dhikr keyed by local date; PR-4 behaviour verified through the repository
  - [ ] `analyticsOptIn` defaults to false
- **Tests to write first:** repository tests with an injected clock and time zone
- **Out of scope:** UI
- **Write:** `ios/Packages/UsoolData/Sources/Repositories/**`, tests

#### G1-18 · `PrayerTimesRepository` and `RemoteCache` · ✅
- **Owner:** swiftui-builder · **Gate:** privacy · **Depends:** G1-03, G1-26
- **Skills:** test-driven-development, incremental-implementation
- **Read:** ARCHITECTURE §5.1 (flow, one call per day per area), §5.5; PRD §7.1 TTLs
- **Prototype:** n/a
- **Inputs:** API client, device calculator
- **Deliverable:** 30-day window, cache-first, online refresh with 2.5 s timeout, device fallback, `source` recorded; `RemoteCache` with `expiresAt` for nisab (12 h), directory (24 h), config (6 h)
- **Acceptance criteria:**
  - [ ] Only rounded `areaKey` is passed to the API
  - [ ] Offline with no cache → device times, `source = device`
  - [ ] At most one network call per day per area
- **Tests to write first:** repository tests with a fake API client and fake clock (cache hit, stale, offline, partial)
- **Out of scope:** UI states
- **Write:** `ios/Packages/UsoolData/Sources/Repositories/**`, tests

#### G1-19 · Export my data and Reset progress (DB-4, DB-5) · ✅
- **Owner:** swiftui-builder · **Gate:** privacy · **Depends:** G1-16, G1-17
- **Skills:** test-driven-development
- **Read:** PRD §6.17 (Privacy); QA DB-4, DB-5
- **Prototype:** n/a
- **Inputs:** repositories
- **Deliverable:** `DataExporter` (JSON of all user models, nothing else), `DataResetter` (deletes all user models and settings except `analyticsOptIn`)
- **Acceptance criteria:**
  - [ ] DB-4 and DB-5 exactly
- **Tests to write first:** DB-4, DB-5
- **Out of scope:** share sheet UI (G3-19)
- **Write:** `ios/Packages/UsoolData/Sources/**`, tests

#### G1-46 · Migration test harness (DB-2, DB-3) · ✅
- **Owner:** schema-architect · **Gate:** doubt · **Depends:** G0-09
- **Skills:** deprecation-and-migration, test-driven-development, doubt-driven-development
- **Read:** QA DB-2, DB-3; ARCHITECTURE §10 (migration failure); CLAUDE.md "SwiftData"
- **Prototype:** n/a
- **Inputs:** V1 store fixture
- **Deliverable:** a harness that opens every committed previous-version store with the current plan; failure path keeps the old store and reports read-only mode
- **Acceptance criteria:**
  - [ ] DB-2 passes for V1 (trivially) and is ready for V2
  - [ ] DB-3: a corrupted fixture leaves the original file intact
- **Tests to write first:** DB-2, DB-3
- **Out of scope:** a V2 schema
- **Write:** `ios/Packages/UsoolData/Sources/Schema/**`, `ios/Packages/UsoolData/Tests/Migrations/**`

### API (`api/`, pytest + respx, privacy gate on every route)

#### G1-20 · Fixture recorder and `mock_upstream` · ✅
- **Owner:** backend-builder · **Gate:** privacy · **Depends:** G0-07; H-08 (Josh runs the recorder with the key)
- **Skills:** test-driven-development, security-and-hardening
- **Read:** QA §4.5 (fixtures); ARCHITECTURE §8 (dev)
- **Prototype:** n/a
- **Inputs:** islamicapi.com endpoint docs (prayer-time, fasting, zakat-nisab, asma-ul-husna, dua)
- **Deliverable:** `api/tests/fixtures/record.py` (reads the key from the environment, never prints it, strips it from saved URLs); `api/mock_upstream/` serving the recorded JSON; `make api` uses it
- **Acceptance criteria:**
  - [ ] Saved fixtures contain no key (gitleaks clean, plus a test that greps for `api_key`)
  - [ ] Covers the QA §4.5 city/date/method set
- **Tests to write first:** `test_fixtures_have_no_key.py`; `test_mock_upstream.py`
- **Out of scope:** running the recorder (Josh, H-08)
- **Write:** `api/tests/fixtures/**`, `api/mock_upstream/**`

#### G1-21 · Upstream client with Pydantic models and the 502 path (API-4) · ✅
- **Owner:** backend-builder · **Gate:** privacy · **Depends:** G1-20, G0-12
- **Skills:** test-driven-development, security-and-hardening, observability-and-instrumentation
- **Read:** ARCHITECTURE §5.1; PRD §7.1; QA API-4
- **Prototype:** n/a
- **Inputs:** fixtures
- **Deliverable:** `api/app/upstream/` (httpx client, key from `ISLAMICAPI_KEY`, Pydantic models per endpoint)
- **Acceptance criteria:**
  - [ ] API-4: 5xx, timeout or bad shape → 502 with `Retry-After`, no cache write, Sentry event without the query
  - [ ] The key never appears in exceptions, logs or Sentry events
- **Tests to write first:** API-4 cases with respx
- **Out of scope:** routes
- **Write:** `api/app/upstream/**`, tests

#### G1-22 · `GET /prayer-times` with the Postgres cache (API-1, API-2, API-3) · ✅
- **Owner:** backend-builder · **Gate:** privacy · **Depends:** G1-21, G0-08
- **Skills:** test-driven-development, api-and-interface-design
- **Read:** PRD §7.1; ARCHITECTURE §5.1
- **Prototype:** n/a
- **Inputs:** contract, upstream client, `cache_prayer_times`
- **Deliverable:** router, SQLAlchemy 2 async queries, per-date fan-out, normalised response
- **Acceptance criteria:**
  - [ ] API-1, API-2, API-3
- **Tests to write first:** API-1 to API-3
- **Out of scope:** limits (G1-25)
- **Write:** `api/app/routers/prayer_times.py`, `api/app/db/**`, tests

#### G1-23 · `GET /fasting` and `GET /nisab` · ✅
- **Owner:** backend-builder · **Gate:** privacy · **Depends:** G1-21, G0-08
- **Skills:** test-driven-development
- **Read:** PRD §7.1; 09 §8
- **Prototype:** n/a
- **Inputs:** fixtures
- **Deliverable:** both routes with `cache_api` (400 days, 12 h)
- **Acceptance criteria:**
  - [ ] Response models match the contract; cache hit makes zero upstream calls
  - [ ] Unsupported currency → 422; CAD default handled by the app
- **Tests to write first:** route tests mirroring API-1 to API-4
- **Out of scope:** none
- **Write:** `api/app/routers/{fasting,nisab}.py`, tests

#### G1-24 · `/directory`, `/config` and `/report-content` (API-7, API-9) · ✅
- **Owner:** backend-builder · **Gate:** privacy · **Depends:** G0-08, G0-12
- **Skills:** test-driven-development, security-and-hardening
- **Read:** PRD §5.3, §7.1; ARCHITECTURE §5.5, §5.6
- **Prototype:** `Circle`
- **Inputs:** tables
- **Deliverable:** three routers
- **Acceptance criteria:**
  - [ ] API-9: only active partners verified within 12 months; no location parameter
  - [ ] API-7: > 1000 chars or > 8 KB rejected; HTML stripped; no IP stored
  - [ ] `/config` returns `min_supported_version`, `content_version`, kill switches
- **Tests to write first:** API-7, API-9, config tests
- **Out of scope:** daily digest email (G4-15)
- **Write:** `api/app/routers/{directory,config,report_content}.py`, tests

#### G1-25 · Rate limits, logging hygiene and Sentry (API-5, API-6) · ✅
- **Owner:** backend-builder · **Gate:** privacy · **Depends:** G1-22, G1-24
- **Skills:** security-and-hardening, observability-and-instrumentation, test-driven-development
- **Read:** PRD §7.1; ARCHITECTURE §7, §9
- **Prototype:** n/a
- **Inputs:** routes
- **Deliverable:** slowapi 60/min per IP (5/min on report-content), IP in memory only; 8 KB body limit; `sentry-sdk[fastapi]` with `send_default_pii=False` and a `before_send` that drops query strings
- **Acceptance criteria:**
  - [ ] API-5: 61st request → 429
  - [ ] API-6: caplog shows no query string, coordinates, IP or key
- **Tests to write first:** API-5, API-6
- **Out of scope:** alerting config (G4-15)
- **Write:** `api/app/{main,limits}.py`, `api/app/observability/**`, tests

#### G1-26 · `UsoolAPI` client generated from `openapi.json` · ✅
- **Owner:** swiftui-builder (schema-architect adds the ADR line for the generator) · **Gate:** privacy · **Depends:** G0-12
- **Skills:** test-driven-development, source-driven-development, incremental-implementation
- **Read:** ARCHITECTURE §3 (`UsoolAPI`); PRD §7.1
- **Prototype:** n/a
- **Inputs:** `api/openapi.json`
- **Deliverable:** `make openapi` regenerates the client; a thin `UsoolAPIClient` actor with base URL injection (prod, staging, local `mock_upstream` for UI tests); coordinates accepted only as a rounded `AreaKey` type
- **Acceptance criteria:**
  - [ ] It's impossible to call `/prayer-times` with an unrounded coordinate (type-level)
  - [ ] Generated code is committed and regenerates identically
- **Tests to write first:** URLProtocol-stubbed tests per route; a test that `AreaKey(43.6532, -79.3832)` encodes as `43.65`, `-79.38`
- **Out of scope:** repositories (G1-18)
- **Write:** `ios/Packages/UsoolAPI/**`, `Makefile` (with test-runner's review)

#### G1-27 · Dockerfile and staging deploy · 🟡 Dockerfile merged; deploy ⛔ blocked on H-06 and H-09
- **Owner:** backend-builder · **Gate:** privacy · **Depends:** G1-25; H-06 (host), H-09 (Supabase staging + secrets)
- **Skills:** security-and-hardening, ci-cd-and-automation, observability-and-instrumentation
- **Read:** ARCHITECTURE §8; ADR 014
- **Prototype:** n/a
- **Inputs:** chosen host
- **Deliverable:** `api/Dockerfile` (non-root, slim), `.github/workflows/api-deploy.yml` (staging on merge to `main` after tests; production manual) proposed to test-runner for `.github/`
- **Acceptance criteria:**
  - [ ] Image has no secrets baked in; `ISLAMICAPI_KEY` and DB URL come from the host's environment
  - [ ] `/health` green on staging
- **Tests to write first:** a container smoke test in CI (`docker run` + `/health`)
- **Out of scope:** production promotion (G4-15)
- **Write:** `api/Dockerfile`, `api/.dockerignore`; `.github/workflows/api-deploy.yml` via test-runner

#### G1-28 · `/health/upstream` synthetic check · ✅
- **Owner:** backend-builder · **Gate:** privacy · **Depends:** G1-21
- **Skills:** observability-and-instrumentation, test-driven-development
- **Read:** ARCHITECTURE §9
- **Prototype:** n/a
- **Inputs:** upstream client
- **Deliverable:** `/health/upstream` (Toronto, today, cached at most 15 min so the probe never fans out)
- **Acceptance criteria:**
  - [ ] Returns upstream status without leaking the key or payload
- **Tests to write first:** respx success and failure cases
- **Out of scope:** the external monitor (G4-15)
- **Write:** `api/app/routers/health.py`, tests

### Content

#### G1-29 · Add lessons 1.1 and 1.2 from Content Spec §4 · ✅
- **Owner:** backend-builder · **Gate:** content · **Depends:** G0-30
- **Skills:** incremental-implementation, test-driven-development
- **Read:** 09 §4.1, §4.2, §6.4
- **Prototype:** none (PRD §9 deviation 11)
- **Inputs:** 09 §4 text, copied exactly (no rewording); Quran Arabic filled by the build from the snapshot, never typed
- **Deliverable:** `content/lessons/1.1.md`, `1.2.md`, pending ReviewRecords requested from code-reviewer
- **Acceptance criteria:**
  - [ ] Text identical to 09 §4 (a test diffs the plain text against the doc section)
  - [ ] References listed in 09 §6.4 appear in the ReviewRecord sources for code-reviewer's source check
- **Tests to write first:** parity test against the 09 §4 sections
- **Out of scope:** check-ins for 1.1 and 1.2 (Phase 2)
- **Write:** `content/lessons/1.1.md`, `content/lessons/1.2.md`

#### G1-30 · Add the 12 Essential check-ins from Content Spec §5 · ✅
- **Owner:** backend-builder · **Gate:** content · **Depends:** G0-30
- **Skills:** incremental-implementation, test-driven-development
- **Read:** 09 §5; QA CT-2, CT-10
- **Prototype:** `Quiz`
- **Inputs:** 09 §5 text, copied exactly
- **Deliverable:** `content/checkins/<lessonId>.yaml` × 12
- **Acceptance criteria:**
  - [ ] 12 check-ins × 3 questions; CT-10 green
  - [ ] Text identical to 09 §5
- **Tests to write first:** count test and doc-parity test
- **Out of scope:** check-ins for other lessons (Phase 2)
- **Write:** `content/checkins/**`

#### G1-31 · Source-check the duʿaʾ texts and the 99 Names against islamicapi.com snapshots · 🟡 compared 10 Dec 2026 against the H-08 recordings of 7 Dec (`tools/source_check`, report in docs/review-packets/g1-source-check.md §10, not in a separate sources-names-duas.md): 83 of 99 Names and 1 of 46 phrases codepoint-identical, 16 Names and 23 phrases differ, 22 phrases have no entry in the recording; no text changed; awaiting Josh's answers to questions 7 to 11
- **Owner:** code-reviewer · **Gate:** content · **Depends:** G0-28, G1-20; H-08 (Josh records the asma-ul-husna and dua snapshots)
- **Skills:** source-driven-development, code-review-and-quality
- **Read:** 09 §0, §6.1, §6.2
- **Prototype:** `Names`, `NamesMore`, `Wudu`
- **Inputs:** extracted names and duʿaʾs, recorded snapshots
- **Deliverable:** a comparison report in `docs/review-packets/sources-names-duas.md`; mismatches raised as questions for Josh, never edited
- **Acceptance criteria:**
  - [ ] Every name and duʿaʾ compared; differences listed with both versions
- **Tests to write first:** n/a (review); the comparison script's own pytest
- **Out of scope:** changing any text
- **Write:** `docs/review-packets/**`, `content/reviews/**`

#### G1-32 · Full content pack: 49 lessons, every CT check green · ✅
- **Owner:** backend-builder · **Gate:** content · **Depends:** G0-31, G0-32, G0-33, G1-29, G1-30
- **Skills:** test-driven-development, incremental-implementation
- **Read:** QA §4.2
- **Prototype:** n/a
- **Inputs:** all content
- **Deliverable:** `make content` builds a pack with 7 stages, 49 lessons, 12 essentials, 58 words, 99 names, 3 × 8 tour stops, 12 check-ins; copied into the app
- **Acceptance criteria:**
  - [ ] CT-1 to CT-12 green; CT-13 green in `UsoolContent`
  - [ ] Every ReviewRecord pending, none stale
- **Tests to write first:** CT-2 at full counts (fails until 1.1, 1.2 and check-ins land)
- **Out of scope:** sign-off
- **Write:** `ios/Usool/Resources/content-pack.json`, `manifest.json`, `tools/build_content/**`

#### G1-33 · Review packets for the 12 Essential lessons · 🟡 source check done (docs/review-packets/g1-source-check.md); per-lesson packets wait on G1-45
- **Owner:** code-reviewer · **Gate:** content · **Depends:** G1-32, G1-45
- **Skills:** source-driven-development, code-review-and-quality, doubt-driven-development
- **Read:** 09 §6.3; QA §9
- **Prototype:** the 12 lesson frames
- **Inputs:** `--review-packet` export, renderer snapshots
- **Deliverable:** `docs/review-packets/<id>.md` (+ rendered snapshots) for 1.3, 2.1, 2.2, 3.2, 3.3, 3.4, 3.5, 3.7, 5.7, 6.2, 7.2, 7.5 and their check-ins
- **Acceptance criteria:**
  - [ ] Every Arabic block, reference and ruling in a table with its source and a ✓/change/question column
  - [ ] Packets handed to Josh by 22 Dec (beta needs the Essentials approved by 5 Jan)
- **Tests to write first:** n/a (review)
- **Out of scope:** recording approval (after Josh approves, H-03a)
- **Write:** `docs/review-packets/**`

#### G1-34 · Review packets for the other 37 lessons, Words, Names, Heart and Schools compared · ⬜
- **Owner:** code-reviewer · **Gate:** content · **Depends:** G1-33
- **Skills:** source-driven-development, code-review-and-quality
- **Read:** 09 §6.3; QA §9 items 1 and 2
- **Prototype:** remaining frames
- **Inputs:** packets workflow from G1-33
- **Deliverable:** packets for the rest, split into at most 6 lessons per working day (this task repeats as G1-34a to G1-34g in the tracker)
- **Acceptance criteria:**
  - [ ] Four-school rows grouped per school, each checked against that school's sources in 09 §6.1 (QA §9 item 2)
- **Tests to write first:** n/a (review)
- **Out of scope:** sign-off
- **Write:** `docs/review-packets/**`

#### G1-35 · String Catalogs from Content Spec §7 · ✅
- **Owner:** swiftui-builder · **Gate:** content, founder (Opening copy) · **Depends:** G0-02
- **Skills:** frontend-ui-engineering, test-driven-development
- **Read:** 09 §7 (all), §3; CLAUDE.md §6
- **Prototype:** `Splash`, `Main`, `Home`, `Circle`
- **Inputs:** 09 §7 text, copied exactly
- **Deliverable:** `ios/Usool/Resources/Localizable.xcstrings` with every 09 §7 key; `InfoPlist.xcstrings` with the purpose strings (location, Face ID)
- **Acceptance criteria:**
  - [ ] Every key from 09 §7 present with identical text; no em dashes (guardrail)
  - [ ] Opening dedication matches 09 §7.1 byte for byte
- **Tests to write first:** `tools/verify/tests/test_strings.py`: parses 09 §7 and the catalog and diffs them
- **Out of scope:** lesson text (content pack)
- **Write:** `ios/Usool/Resources/*.xcstrings`, the test

### Content pack loader, block components and the lesson renderer

#### G1-36 · Content pack loader with SHA-256 and the correction-pack rule · ✅
- **Owner:** swiftui-builder · **Gate:** doubt · **Depends:** G0-11, G0-32
- **Skills:** test-driven-development, security-and-hardening
- **Read:** ARCHITECTURE §4.3 (content), §5.4 (correction pack rule), §10
- **Prototype:** n/a
- **Inputs:** pack and manifest
- **Deliverable:** `ContentStore` (read-only in-memory index by lesson id), bundled pack loading, newer verified pack acceptance only if `minAppVersion ≤ appVersion`, SHA matches and schema version supported
- **Acceptance criteria:**
  - [ ] A tampered pack, a newer schema and a too-new `minAppVersion` are each rejected and the bundled pack used
  - [ ] Loads the full pack in < 150 ms on iPhone 17 simulator (budget for 300 ms lesson open)
- **Tests to write first:** CT-13 against the real pack; three rejection cases
- **Out of scope:** download scheduling (G3-21 wires `/config`)
- **Write:** `ios/Packages/UsoolContent/Sources/Loader/**`, tests

#### G1-37 · `PhraseBlock` · ✅
- **Owner:** swiftui-builder · **Gate:** fidelity, a11y · **Depends:** G0-20, G0-22
- **Skills:** frontend-ui-engineering, test-driven-development, design:accessibility-review
- **Read:** 11 UI Kit §3.4; PRD §6.5 (Show Arabic off); QA §4.4 special cases
- **Prototype:** `Wudu`, `Prayer`, `Belief1`, `Life5`
- **Inputs:** primitives
- **Deliverable:** `PhraseBlock` (Arabic, transliteration, English, source line; `showArabic` false hides Arabic and shows a reveal link)
- **Acceptance criteria:**
  - [ ] VoiceOver order: Arabic (Arabic voice), transliteration, English, source
  - [ ] Reveal link shows the Arabic in place
  - [ ] No clipping at AX5
- **Tests to write first:** snapshots (shown, hidden, revealed; default, AX3, AX5); accessibility order test
- **Out of scope:** none
- **Write:** `ios/Packages/UsoolUI/Sources/Blocks/PhraseBlock.swift`, tests, `docs/11` row

#### G1-38 · `QuranBlock` and `QuoteBlock` · ✅
- **Owner:** swiftui-builder · **Gate:** fidelity, a11y · **Depends:** G1-37
- **Skills:** frontend-ui-engineering, test-driven-development, design:accessibility-review
- **Read:** 11 UI Kit §3.4
- **Prototype:** `Prayer`, `Belief2`, `Quran3`, `Year2`
- **Inputs:** none
- **Deliverable:** both views
- **Acceptance criteria:**
  - [ ] Verse separators (۝) and reference "Quran 62:9" rendered from data
  - [ ] Show Arabic behaviour matches `PhraseBlock`
- **Tests to write first:** snapshots incl. a multi-verse case at AX3
- **Out of scope:** none
- **Write:** `ios/Packages/UsoolUI/Sources/Blocks/{QuranBlock,QuoteBlock}.swift`, tests, `docs/11` rows

#### G1-39 · `StepCard`, `ChecklistCard` and `Callout` · ✅
- **Owner:** swiftui-builder · **Gate:** fidelity, a11y · **Depends:** G0-22
- **Skills:** frontend-ui-engineering, test-driven-development, design:accessibility-review
- **Read:** 11 UI Kit §3.4
- **Prototype:** `Wudu`, `Worship4`, `Year2`, `Times`, `Prayer`, `Zakat`
- **Inputs:** none
- **Deliverable:** three views
- **Acceptance criteria:**
  - [ ] `StepCard` tag always has text (Essential / Recommended)
  - [ ] `Callout` note and learning-aid variants
- **Tests to write first:** snapshots per variant
- **Out of scope:** guide mode (G3-09)
- **Write:** `ios/Packages/UsoolUI/Sources/Blocks/**`, tests, `docs/11` rows

#### G1-40 · `KeyPoints`, `WordLinks`, `NextLessonButton` and `SectionHeading` · ✅
- **Owner:** swiftui-builder · **Gate:** fidelity, a11y · **Depends:** G0-21, G0-22
- **Skills:** frontend-ui-engineering, test-driven-development, design:accessibility-review
- **Read:** 11 UI Kit §3.2, §3.3
- **Prototype:** `Lesson`, `Life8`
- **Inputs:** none
- **Deliverable:** four views
- **Acceptance criteria:**
  - [ ] `SectionHeading` exposes header trait and level for the rotor
  - [ ] `NextLessonButton` three states: next, check-in, end of path
- **Tests to write first:** snapshots; interaction tests for links and button
- **Out of scope:** none
- **Write:** `ios/Packages/UsoolUI/Sources/{Learning,Navigation}/**`, tests, `docs/11` rows

#### G1-41 · `ReflectCard`, `SchoolDiffCard` and `SchoolFooter` · ✅
- **Owner:** swiftui-builder · **Gate:** fidelity, a11y · **Depends:** G0-22
- **Skills:** frontend-ui-engineering, test-driven-development, design:accessibility-review
- **Read:** 11 UI Kit §3.3, §3.5; PRD §6.5 (user's school, notes lock)
- **Prototype:** `Worship2`, `Worship4`, `Year2`, `Zakat`, `PrayerMore`, `Lesson`
- **Inputs:** school colours
- **Deliverable:** `ReflectCard` (prompt, optional note, `locked` state with an unlock closure), `SchoolDiffCard` (grouped chips, user's school highlighted with "Your school"; none when `unsure`), `SchoolFooter`
- **Acceptance criteria:**
  - [ ] Highlight uses fill + label, never colour alone
  - [ ] Locked state never renders the note text
- **Tests to write first:** snapshots per school highlight and locked/unlocked
- **Out of scope:** `NotesLockGate` (G2-21)
- **Write:** `ios/Packages/UsoolUI/Sources/{Learning,Schools}/**`, tests, `docs/11` rows

#### G1-42 · `DataTable`, `LessonTopBar` and `UsoolDivider` · ✅
- **Owner:** swiftui-builder · **Gate:** fidelity, a11y · **Depends:** G0-21
- **Skills:** frontend-ui-engineering, test-driven-development, design:accessibility-review
- **Read:** 11 UI Kit §3.1, §3.2, §3.4; PRD §6.9 (stacked at AX1+)
- **Prototype:** `PrayerMore`, `Life2`, `Lesson`
- **Inputs:** none
- **Deliverable:** three views
- **Acceptance criteria:**
  - [ ] `DataTable` switches to stacked rows at accessibility sizes
  - [ ] `LessonTopBar` position comes from data ("3 / 4" for 1.3, deviation 6)
  - [ ] One divider colour (`border.subtle`)
- **Tests to write first:** snapshots at default and AX1/AX3
- **Out of scope:** none
- **Write:** `ios/Packages/UsoolUI/Sources/**`, tests, `docs/11` rows

#### G1-43 · `PrayerStep`, `PrayerStructureTable` and `ImamCard` · ✅
- **Owner:** swiftui-builder · **Gate:** fidelity, a11y · **Depends:** G1-37, G1-42
- **Skills:** frontend-ui-engineering, test-driven-development, design:accessibility-review
- **Read:** 11 UI Kit §3.4, §3.5, §3.6; PRD §6.8, §6.9, §6.13
- **Prototype:** `Prayer`, `PrayerMore`, `Schools`
- **Inputs:** none
- **Deliverable:** three views
- **Acceptance criteria:**
  - [ ] `PrayerStep` posture label "Step n of 12 · Bowing" from data
  - [ ] `PrayerStructureTable` stacks at AX sizes
- **Tests to write first:** snapshots
- **Out of scope:** large-steps mode (G3-10)
- **Write:** `ios/Packages/UsoolUI/Sources/**`, tests, `docs/11` rows

#### G1-44 · `NisabCard`, `ZakatCalculator` and `RecipientGrid` · ✅
- **Owner:** swiftui-builder · **Gate:** fidelity, a11y · **Depends:** G0-22, G1-11
- **Skills:** frontend-ui-engineering, test-driven-development, design:accessibility-review
- **Read:** 11 UI Kit §3.6; PRD §6.12
- **Prototype:** `Zakat`
- **Inputs:** `Zakat.result`
- **Deliverable:** three views; calculator takes a result closure (no domain import in `UsoolUI`)
- **Acceptance criteria:**
  - [ ] Decimal pad; three result states styled per prototype
  - [ ] Currency formatted with `FormatStyle.Currency`
- **Tests to write first:** snapshots per result state; input interaction test
- **Out of scope:** live nisab (G3-13)
- **Write:** `ios/Packages/UsoolUI/Sources/Tools/**`, tests, `docs/11` rows

#### G1-45 · Lesson renderer: `article` and `guide` templates · ✅ merged 3 Dec 2026; fidelity gate owed
- **Owner:** swiftui-builder · **Gate:** fidelity, a11y · **Depends:** G1-36 to G1-42
- **Skills:** frontend-ui-engineering, test-driven-development, incremental-implementation, performance-optimization
- **Read:** PRD §6.5, §6.7; ARCHITECTURE §6.1
- **Prototype:** `Lesson`, `Wudu`, `Belief1` to `Belief8`
- **Inputs:** content store, block components
- **Deliverable:** `LessonRenderer` dispatching every block type; `article` and `guide` templates
- **Acceptance criteria:**
  - [ ] Every article and guide lesson renders from JSON with no per-lesson layout code
  - [ ] Lesson open < 300 ms in a signpost test on the simulator
- **Tests to write first:** a smoke snapshot per article/guide lesson at default size; a block-coverage test (every block type has a view)
- **Out of scope:** lesson screen wiring (G3-07)
- **Write:** `ios/Packages/UsoolFeatures/Sources/Lesson/Renderer/**`, tests

#### G1-48 · Lesson renderer: `prayerSteps`, `schools`, `prayerTimes` and `zakat` templates · ✅ merged 3 Dec 2026; fidelity gate owed
- **Owner:** swiftui-builder · **Gate:** fidelity, a11y · **Depends:** G1-43, G1-44, G1-45
- **Skills:** frontend-ui-engineering, test-driven-development
- **Read:** PRD §6.8, §6.10, §6.12, §6.13
- **Prototype:** `Prayer`, `Schools`, `Times`, `Zakat`
- **Inputs:** components
- **Deliverable:** four templates; `prayerTimes` and `zakat` render their static blocks and take an injected live-content slot (filled in G3-11, G3-13)
- **Acceptance criteria:**
  - [ ] All 49 lessons render (smoke snapshot each)
- **Tests to write first:** smoke snapshots for 1.4, 3.5, 3.7, 3.9
- **Out of scope:** live data
- **Write:** `ios/Packages/UsoolFeatures/Sources/Lesson/Renderer/**`, tests

#### G1-47 · Phase 2 proposed ADRs (Clerk sync, lesson finder) · ✅
- **Owner:** schema-architect · **Gate:** privacy · **Depends:** G0-06
- **Skills:** documentation-and-adrs, api-and-interface-design
- **Read:** ARCHITECTURE §6.3, §12
- **Prototype:** n/a
- **Inputs:** none
- **Deliverable:** `docs/adr/018-clerk-sync.md`, `019-lesson-finder.md`, status Proposed
- **Acceptance criteria:**
  - [ ] Nothing built; no dependency added
- **Tests to write first:** n/a (document)
- **Out of scope:** any code
- **Write:** `docs/adr/**`

---

## G2 · Components (1 to 7 Jan 2027)

The remaining 48 of the 80 docs/11 components (10 built in G0, 22 in G1). Two or three `swiftui-builder` instances split by group (11 UI Kit §5): **A** Learning + Schools + Navigation, **B** Prayer & tools + Words/Names/Heart, **C** Circle & onboarding + System. Every component task: snapshot test first (light, default and AX3), view, `#Preview` per variant and state, accessibility modifiers, catalog entry, docs/11 row. Gates on every one: **fidelity, a11y**. Common fields for this phase:

- **Owner:** swiftui-builder (instance in the table) · **Reviewer:** code-reviewer
- **Skills:** frontend-ui-engineering, test-driven-development, incremental-implementation, design:accessibility-review
- **Read:** 11 UI Kit §3 (the component's row) and §4; 03 Design System; the PRD §6 section named
- **Inputs:** `UsoolDesign` tokens, the G0 and G1 components, copy keys from 09 §7; values in, closures out
- **Deliverable:** the components named, each with its previews, tests, catalog entry and docs/11 row
- **Tests to write first:** snapshots per variant and state at default and AX3, plus the interaction and accessibility tests named
- **Out of scope:** screen wiring and data access (G3)
- **Write:** `ios/Packages/UsoolUI/Sources/<Group>/**`, matching tests, `docs/11` rows, catalog entries

| ID | Components | Instance | Depends | Prototype | PRD | Acceptance criteria (in addition to the contract) | Status |
|---|---|---|---|---|---|---|---|
| G2-01 | `SegmentedProgress`, `Chip` / `ChipGroup` | A | G0-22 | `Quiz`, `Main`, `Path`, `SchoolsCompare` | §6.1, §6.4 | Chips: `.isSelected`; group announces "1 of 5"; school-coloured selected state with text | ✅ merged 14 Dec 2026; review follow-ups queued |
| G2-02 | `OptionCard`, `TextArea` | A | G0-22 | `Main` | §6.1 | `OptionCard` selected = 2 pt green border + selected trait; `TextArea` 500-char limit, 3 to 5 lines, vertical axis | ✅ merged 14 Dec 2026; review follow-ups queued |
| G2-03 | `PrayerTick`, `NextPrayerCard` | B | G0-22 | `Home` | §6.3 | Tick toggles and exposes `.isSelected`; future tick disabled with hint; Hanafi ʿAsr description variant; no-location variant | ⬜ |
| G2-04 | `ContinueCard`, `DimensionCard` | A | G0-22 | `Home` | §6.3, §5.4 | Percentages as input; `accessibilityValue` on bars; Essential tag optional | ✅ merged 14 Dec 2026 with lane A (fix round G2-27) |
| G2-05 | `DhikrCounter`, `LessonCompleteToast` | A | G0-21 | `Home` | §6.3 | Counter wraps 10 → 0 with `.sensoryFeedback(.increase)`, `accessibilityValue` "n of 10"; toast respects Reduce Motion (QA §4.4) | ✅ merged 14 Dec 2026 with lane A (fix round G2-27) |
| G2-06 | `StageAccordion`, `LessonRow` | A | G0-22 | `Path` | §6.4 | Badge states none / partial / complete with text; expanded by default; rows show tick / current ring / none | ⬜ |
| G2-07 | `QuizQuestion`, `AnswerOption`, `ResultCard` | A | G2-01 | `Quiz` | §6.6 | Options ≥ 56 pt; locked after choice; VoiceOver announcement for correct / wrong (QA §4.4) | ⬜ |
| G2-08 | `SchoolFilter`, `SettingsList` | A | G2-01 | `SchoolsCompare`, `SchoolsCompare2` | §6.13, §6.17 | Filter defaults to the user's school (input); `SettingsList` rows: toggle, picker, navigation, destructive | ⬜ |
| G2-09 | `PrayerTimeCard`, `UnitBlocks` | B | G0-22 | `Times` | §6.10 | Next card outlined gold; unit blocks have a text alternative ("4 units, first two aloud") | ⬜ |
| G2-10 | `QiblahDial` | B | G1-10 | `Qibla` | §6.11 | Rotation angle comes in as a value (short way computed in `UsoolDomain`); aligned state green ring + text; no animation with Reduce Motion; `.sensoryFeedback(.success)` on entering aligned | ⬜ |
| G2-11 | `QiblahMiniCard`, `QiblahStats`, `ManualDial` | B | G2-10 | `Times`, `Qibla` | §6.10, §6.11 | `ManualDial` uses `.accessibilityAdjustableAction`; stats formatted from inputs | ⬜ |
| G2-12 | `FastingCard`, `AvoidTimesList` | B | G0-22 | `Times` | §6.10 | Copy keys from 09 §7; time spans as inputs | ⬜ |
| G2-13 | `WordCard`, `WordSetHeader`, `NamesEntryCard`, `NameCard` | B | G0-20 | `Words`, `Names`, `NamesMore` | §6.14 | `WordCard` supports a brief highlight state for deep links; Arabic tagged | ⬜ |
| G2-14 | `HeartStateCard`, `ViceCard`, `VirtueCard` | B | G1-37 | `Heart`, `Heart3`, `Heart4` | §6.15 | `HeartStateCard` selectable (expands, selected trait) | ⬜ |
| G2-15 | `SplashDedication` | C | G0-20, G0-21 | `Splash` | §6.0 | Gate also **founder**. Dedication from 09 §7.1 via the catalog; loading bar static with Reduce Motion; VoiceOver order Bismillah → dedication → Arabic → continue | ⬜ |
| G2-16 | `WelcomeStep`, `TourOverlay`, `TourStartList` | C | G2-02, G0-23 | `Main`, `Tour`, `TourBody`, `TourMonths`, `TourRefresh` | §6.1, §6.2 | Tour takes profile data and `lessonCount` as inputs (never "52"); tab highlight; Back / Next / Skip. Built on `agent/swiftui-builder/G2-16` (`a25f96d`), in review. TourOverlay was not built test first (recorded in its docs/11 row). Copy gaps H-40 (p), (q). Review 15 Dec 2026: changes required, fix round G2-52 | 🟡 |
| G2-17 | `MentorCard` (find-a-mentor state), `NearYouList` | C | G0-22 | `Circle` | §6.16 | No placeholder strings possible (data required); empty states from 09 §7.7 | ⬜ |
| G2-18 | `PermissionPrompt`, `PlacePicker` | C | G0-22, G1-15 | none (new) | §6.3, §6.11, §6.17 | Gate also **privacy**. Copy from 09 §7.5; `PlacePicker` uses `MKLocalSearchCompleter` through a protocol, results stay on the device | ⬜ |
| G2-19 | `EmptyState`, `ErrorInline`, `OfflineBanner`, `Skeleton` | C | G0-22 | none (new) | §6.10 states | Copy from 09 §7.7; skeleton via `.redacted(reason: .placeholder)` | ⬜ |
| G2-20 | `Toast`, `ConfirmSheet`, `ReportIssueSheet` | C | G0-21, G2-02 | none (new) | §6.5, §6.17 | Gate also **privacy** (report sheet sends lesson id, block id, text only). Undo toast 5 s; Reduce Motion | ⬜ |
| G2-21 | `NotesLockGate` + `Authenticating` protocol | C | G1-41 | none (new) | §6.5, §6.17 | Gate also **privacy**. Locked / unlocking / unlocked / hidden when no passcode; live `LAContext` `.deviceOwnerAuthentication` in `UsoolPlatform`; unlock lasts until background; SP-9 unit test | ⬜ |
| G2-25 | Review follow-ups for G2-01 and G2-02 (code-reviewer, 14 Dec 2026) | A | G2-01, G2-02 | none | §6.1 | `TextArea`: no 5 pt inset (reuse `FocusRing` with an explicit focus input), the visible label hidden from VoiceOver so the question is read once, one `TextAreaMetrics` for the field and its snapshot stand-in, and a height test that fails when the two drift; `All %lld questions answered` gets a plural form; `ChipStyle` and `OptionCardStyle` respect an ancestor's `.disabled`; chips get `minWidth` 44; `ChipGroup` generic over a `Hashable` id; `SegmentedProgress` label as `LocalizedStringResource`; unused parameters and the forwarding `ChipFace` members removed; the vacuous and constant-restating tests replaced by tests on the view; `FlowLayout` places with the proposal it measured with, plus a `ChipGroup` snapshot at AX5 and 375 pt with a long label (no change to any existing `WordLinks` or `RecipientGrid` baseline). Not in this task: one shared pressed-state modifier with `.compositingGroup()`, which changes existing pressed baselines and waits for Josh (H-39) | ✅ merged 14 Dec 2026 with lane A; the `FlowLayout` fix is on the design-change branch (G2-34) |
| G2-26 | Line-height rule in `UsoolDesign` (H-39 a): text lines at the prototype's pitch | tokens | G0-18 | all frames | 03 §3.2, §10 | **Rule B, chosen by measurement (code-reviewer, 14 Dec 2026):** a label keeps the font's own line (1.26 em, CSS `normal`); text the frames declare a line height for (prose, descriptions, lesson titles) gets the table's line height with iOS 26's `.lineHeight(.exact(points:))`. `UsoolText` takes a leading parameter (natural by default, table on request); `RichText` and `SchoolFooter` are always table; each call site that opts in cites its frame. Tests: the table pitch for every Latin style at default and AX3 under the table leading; a default `UsoolText` keeps the natural line for height and pitch; a label stays centred in a button and a chip. Arabic spacing unchanged. One design-approved re-record on this branch, with G2-29; before and after image per affected component; `make test-ui` green on the branch; design ADR 025 approved by Josh | 🟡 first build applied the table to every text (mean error 3.3 pt against 0.5 for rule B); being changed to rule B |
| G2-27 | Fix round for G2-04 and G2-05 (code-reviewer, 14 Dec 2026: changes required) | A | G2-04, G2-05, G2-25 | `Home` | §6.3 | **Blocking:** `DhikrCounter`'s haptic fires on a tap only (a private tap token as the trigger), never when the count loads, resets at midnight or is reset; test the condition. The counter becomes `count` in, `action` out: the wrap rule leaves UsoolUI (it is domain logic; the repository keeps a running total) and the row and comment that call the view "the one place that rule lives" go. **Follow-ups:** `PressableSurfaceStyle` fades the control as one layer (`.compositingGroup()`, its six new pressed baselines re-recorded) and respects an ancestor's `.disabled`; the disc scales with the same text style as its digits and never drops below 56 pt; the count value gets its own key, not `ChipGroup`'s position key; the label comes from the caller (09 §7.4 `today.dhikrA11y` words); `LessonCompleteToast` takes its text from the caller with no default, stacks at accessibility sizes, and the invented sample line ("Well done, and may God accept it from you") is replaced by neutral text; `ContinueCard` derives its radius from `Card`, guards an empty tag label, and the "complete" preview is renamed; Daily remembrance gap 12 (`scale[6]`); snapshots added for the remembrance card at AX3 and AX5 and the three dimension cards at xxxLarge on 375 pt; constant-restating tests replaced; docs/11 rows corrected (no disabled state and why; DimensionCard's test was not written first). **Also, from the G2-25 review:** `TextArea`'s alignment is tested by scanning pixels and the preference-key and `GeometryReader` plumbing leaves the view; its visible label and spoken name cannot differ (WCAG 2.5.3: one initializer with a visible label, one with an accessibility label only); the stand-in height test gets a 4-line wrapped case; `SegmentedProgress` is hidden from VoiceOver at count 0 and reads the locale from the environment; the disabled-by-ancestor path is tested through the action, and the styles' redundant `isEnabled` parameter goes; the `Ring.focus` colour check returns in `UsoolDesign` `TokenTests`; the tautological and expectation-free tests go. Not in this task: `ProgressBar`'s green and `Tag`'s padding (G2-29) | ✅ merged 14 Dec 2026; code-reviewer approved with follow-ups (carried into G2-40) |
| G2-28 | Dhikr display rule in `UsoolDomain` | formulas-engineer | G1-17 | `Home` | §6.3 | A pure function from the day's running total to the number shown on the counter (wraps to 0 after 10, as PRD §6.3 words it), tested first; the Today feature uses it in G3 | ✅ merged 14 Dec 2026 (`Dhikr.display(total:)`, a cycle of 11); doubt review: approve with follow-ups; what the stored count means is H-39 (aa) |
| G2-29 | Four prototype-matching fixes to G0 components, folded into the G2-26 re-record (H-39 b, c, i, k; Josh, 14 Dec 2026: "Yes, fold them in") | tokens | G2-26 | `Home`, `Path`, `TourBody`, `Wudu`, `Main` | 03 §2.1, §4, §10 | `ProgressBar` green fill is `Green.s700` (`#007A00`), with 03 §2.1 reworded so brand green stays for segmented lesson progress and the Opening bar; `Tag` side padding is 8 (`scale[4]`); one shared pressed-state modifier fades the whole control as one layer (compositing group), respects an ancestor's `.disabled`, and is used by `UsoolButton`, `Chip`, `OptionCard` and `PressableSurfaceStyle`; a long `UsoolButton` title at AX5 stays inside its shape and never breaks mid-word. Each fix test-first; the affected baselines re-recorded on the G2-26 branch so the phase branch sees one re-record; before and after image per affected component for ADR 025 | ⬜ |
| G2-34 | `FlowLayout` wrapping fix, folded into the same re-record (H-39 q; Josh, 14 Dec 2026: "Yes, fold it in") | tokens | G2-29 | `Zakat`, lessons | 03 §8 | `FlowLayout` in `Support/InlineMarkup.swift` places each subview with the proposal it was measured with (the row width), so a label wider than the row wraps inside its chip. Tests first: a pixel test that the right margin stays clear for a long chip label at AX5 on 375 pt, and a `ChipGroup` long-label snapshot (both written for G2-25 and held back; adapt them to the base's API). Exactly four existing baselines change (`wordlinks_four_ax5_se`, `recipients_grid_ax3`, `recipients_ax5_ax5`, `recipients_ax5_ax5_se`), none at default size; any other change is a finding. **Also, from the G2-26b review (changes required, one line):** the `PrayerStep` title (`PrayerStep.swift:144`) takes the declared line height (`Prayer.dc.html:44`, h2 19 px at 1.2, declared on all twelve step titles), and `call-sites.md` cites `Prayer.dc.html:43` and `:44` for that file. The `UsoolText` parameter is renamed so a call does not read `alignment: .leading, leading: .table` (`lineHeight: .natural` or `.declared`), with a `#Preview` of the declared variant; the 03 §3.2 sentence says "text the frame declares a line height for, on itself or an ancestor". Evidence added to `docs/fidelity/g2/line-height/` for ADR 025 | 🟡 built on the design-change branch (`192cff2`); code-reviewer: approve with follow-ups |
| G2-37 | Fix round for G2-29 (code-reviewer, 14 Dec 2026: changes required) | tokens | G2-34 | `Schools`, `Lesson`, `Home` | 03 §4.3, §8 | **Blocking:** (1) `Tag` has two sizes, both from the frames: standard (sides 8, vertical 4, radius 8: Home, Tour, Wudu, Path) and the imam tag (sides 10, vertical 5, radius 9: `Schools.dc.html:45, 52, 59, 66`); `ImamCard` uses the second, and its 5 baselines and `lesson_1.4_default` return to matching their frame. (2) The long-title test uses the real widest word in any primary button title, found by measuring both String Catalogs and the content-driven Next titles (it is "understanding" in "Check your understanding", `NextLessonButton`, about 320 pt at AX5), on 375 and 402 pt; Josh's decision (H-39 w, "Cap text size"): `NextLessonButton` caps its title's Dynamic Type at AX4 and shows the large content viewer at AX5, as the tab labels do; test first that at AX5 on 375 pt no word of "Check your understanding" breaks and the title is inside the shape, and that the large content viewer carries the full title; 03 §8 lists the button beside the tab labels as the second capped text. (3) 03 §4.3 says what the code draws (a continuous rounded rectangle with radius half the height, 16 pt sides at accessibility sizes), not `Capsule()`. **Follow-ups:** `aPressedButtonLeavesNoDarkerEdge` is rendered on black so it can fail, or goes; test coordinates derive from the view's metrics; 03's progress wording covers the gold stage bars and their track; `changed.txt` counts and causes are corrected and each before and after image names every cause in it; the evidence comparison for the long title shows the app's real variant against the frame's real button, and the frame halves are labelled as CSS redrawn in Chrome; the tag commit and its test probe fix are one commit | 🟡 built (`639df52`); code-reviewer: approve with follow-ups; the branch is not ready for ADR 025 until G2-42 |
| G2-42 | Bring the phase branch into the design-change branch, so the baselines really move once | tokens | G2-37, lane A merged | all frames | 03 §10 | The design-change branch was cut before lane A merged (`fe52e7d`). Merge the phase head into it and resolve: `Chip`, `OptionCard`, `FocusRing` (keep the explicit `isFocused` input and the colour constant; the test seam applies only when no explicit value is given), `TokenTests`, the six `TextArea` baselines; move lane A's `PressableSurfaceChrome` and `ChoiceControl` onto the one shared pressed modifier and enabled rule; classify lane A's `UsoolText` call sites in `call-sites.md` by their frame lines; one pixel helper and one catalog reader in the tests; then one re-record and `changed.txt` and the per-suite images extended to the lane A suites. Evidence additions asked for by the final review: the two `StepCard` accessibility-size before and after pairs, labelled as still broken; the real "before" for the long button title; corrected captions and the 13 stale line numbers in `call-sites.md`; the long-title test also on 402 pt; the step-title test asserts "closer to declared than natural". **Also (H-39 x; Josh, 14 Dec 2026: "Yes, fold it in"):** `StepCard` stacks its header (badge, title and count, tag) at accessibility sizes so no word breaks mid-word (03 §8); test first with the longest real step title and both tag texts at AX3 and AX5 on 375 and 402 pt; its accessibility-size baselines and the lesson snapshots that show a step card at an accessibility size are re-recorded in the same commit as the rest, and the evidence shows before and after. Then `make test-ui` on a quiet machine with the four missing catalog pages added to the audit list (test-runner) | 🟡 built (`1be3413`); final review: code sound, not ready for ADR 025 until G2-47 |
| G2-47 | Last fix round on the design-change branch (final review, 14 Dec 2026) | tokens | G2-42 | `Prayer`, `Worship1`-`13`, `Schools` | 03 §8, §10 | **Blocking:** (1) the `StepCard` test that records a known mid-word break as passing is an allowance and goes. The word it recorded ("prostrations", lesson 3.5) is drawn by `PrayerStep`, not `StepCard`: drive the `StepCard` tests from the titles `StepCard` really draws (the renderer's template, posture and label rule), measured in points, with no exception, so "congregation" (lesson 6.2, about 299 of 303 pt at AX5 on 375) is covered; add a measured `PrayerStep` test with the real lesson 3.5 titles at AX5 on 375 and 402 pt and report the widths; if a word does not fit, the test fails honestly and the question goes to Josh before the ADR (options: less card padding at accessibility sizes, a smaller title style at AX5, or a text cap). (2) `ImamCardTests.png`'s caption: the imam tag's side padding never changed (10 before and after); only its height (23.33 against 25.00) and radius (8 against 9) differ from the frame. (3) Content drawn outside the measured frame: `usoolbutton_variants_ax3.png` has about 6 pt of pure black at top and bottom at every commit since `1fccdb4`, with one-line labels, and `reflectcard_unlocked_ax3.png` one black row; find the cause, fix it, and add a check called from the snapshot assertion that fails when the rendered image is taller than the view's laid-out height (no tolerance that lets the two files pass); `not-fixed.md` lists whatever remains. **Follow-ups:** `ChoiceControl.isActive` goes (it only calls `UsoolEnabled.combined`); `FittedSize.swift` moves to `SnapshotSupport/`; `not-fixed.md` adds that the compact card's widest real word has 3.9 pt to spare and that rule B gives declared text the table's value, not the frame's (the remembrance line is 1.4 in the frame and 1.5 in the table). Built on `agent/swiftui-builder/G2-47` (`4d3d67d`, 15 Dec 2026): every real StepCard and PrayerStep word fits with no exception (widest "congregation", 3.0 pt spare at AX5 on 375); the bands came from `UsoolButtonChrome`'s flexible height and are fixed with a kit-wide edge coverage check; ReflectCard snapshots now show one card each. Re-review 15 Dec 2026: changes required, fix round G2-53 | 🟡 |
| G2-30 | Fix round for G2-10 and G2-11 (code-reviewer, 14 Dec 2026: changes required) | B | G2-10, G2-11, G2-03/09 fix round | `Qibla`, `Times` | §6.10, §6.11 | **Blocking:** (1) `ManualDial` uses the system `Slider` (0 to 359, step 1, tinted `Green.s700`), keeps the label, "Facing N degrees" and the adjustable action (5° a swipe, no wrap), and snapshots a static stand-in that shares one metrics type with it; the drawn slider, its touch maths and their tests go; the docs/11 row is corrected. (2) `QiblahMiniCard` puts a 44 pt dial beside the bearing at every non-accessibility size and lets the caption wrap, stacking only at accessibility sizes; the N is drawn above the needle; a 162 pt default snapshot proves it. (3) The announcement throttle keeps the 2 s spacing for aligned transitions too (ARCHITECTURE §5.3, G3-12), measures from the last spoken status, speaks a held-back transition once the interval passes, and has a jitter test (aligned and turning alternating every 0.25 s for 4 s gives at most 2 announcements and the final state is spoken). **Follow-ups:** status pill is a rounded rectangle, with AX5 snapshots of off and aligned; `CompassPoint` lifted out of `QiblahStats`; one VoiceOver wording for the bearing in stats and mini card; stats stack by the longest word, with a three-digit bearing at 375 pt; `statusText` and `placeNote` as `LocalizedStringResource`; `.accessibilityInputLabels` on the mini card; marker constants into `QiblahDialGeometry`; a bearing that rounds to 360.0 shows 0.0; `sweep` and the tests that cannot fail removed or replaced by tests of the view; the dial's doc comment states the two caller rules for the rose angle | ⬜ |
| G2-33 | Second fix round for G2-03 and G2-09 (re-review, 14 Dec 2026: changes required, three small items) | B | G2-30 | `Home`, `Times` | §6.3, §6.10 | **Blocking:** (1) the test that a not-started tick is not disabled looks for the wrong SwiftUI type and can never fail: match `_EnvironmentKeyTransformModifier<Bool>`, and give `ViewReflectionTests` a positive control (a view with `.disabled(true)` is found); every "nothing applied" assertion gets one. (2) The dimmed not-started ring is 2.35:1 on black where 03 §8 asks 3:1 for an enabled control: opacity 0.62 (3.1:1) until Josh decides (H-39 t), with a contrast test on the composited colour. (3) The docs/11 rows for `PrayerTimeCard` and `UnitBlocks` claim tests that do not exist; say what is tested, and that `ViewReflection` reads attached modifiers. **Follow-ups:** a formatted time with U+202F before AM/PM keeps its natural width in `PrayerTimeCard` at AX5 on 375 pt (layout test with Maghrib); `PrayerSamplesTests` checks all generated sentences against the catalog, not two; the generator runs under the tools project's locked dependencies; `noWordBreaksMidWord` is shown failing at a narrower width; `Card`'s compact option is recorded in its docs/11 row. After G2-26 merges: `TwoStyleTitle` drops line spacing (both titles are labels under rule B) and the two descriptions opt in to the table leading | ⬜ |
| G2-36 | Second fix round for G2-10 and G2-11 (re-review, 14 Dec 2026: changes required, two small items) | B | G2-33, G2-12 | `Qibla`, `Times` | §6.10, §6.11 | **Blocking:** (1) the stats sample that prints an invented bearing and distance beside "From Jerusalem" uses the real pair from QA §4.3 QB-10 (Jakarta, 295.2° NW, 7,920 km), cited in the sample's comment, and that one baseline is re-recorded; no committed sample pairs a real place with numbers that are not its own. (2) A test first: in the 162 pt mini card at xxLarge and xxxLarge a three-digit bearing (295.2°) stays on one line; if it fails, stack when the bearing does not fit its column. **Follow-ups:** a turn change of 5° or more that arrives inside the 2 s is held and spoken, not dropped; the jitter test asserts exactly two announcements at least 2 s apart; the throttle returns speak, hold or quiet and `now()` is read once; the doc and docs/11 say that turning the compass off and on again starts fresh (the first reading is spoken at once) and that this is the one exception; `ManualDial` reports only real changes, is not dimmed twice when disabled, says "expected, to be confirmed on a device (H-37)" for what VoiceOver reads, lists the system focus indicator as a difference from 03 §6, and its snapshot stand-in is a plain diagram (tint to the value, track, neutral thumb); the mini card's sentence join goes through the catalog; the duplicate 162 pt baseline goes. For G2-22 (test-runner): the catalog UI test reads the slider's value, adjusts it, checks the mini card's label and hint, and captures the real slider for the fidelity image | ⬜ |
| G2-39 | Fix round for G2-12 (code-reviewer, 14 Dec 2026: changes required, two small layout items; G2-33's three items confirmed fixed) | B | G2-36, G2-13 | `Times` | §6.10 | **Blocking:** (1) `FastingCard` decides its layout once: every row stacks at accessibility sizes, and below that rows sit side by side only when all three fit; tests that all rows share one layout at AX1, AX3 and AX5 on both widths, and a half-width default snapshot with `Date.FormatStyle` en_CA times ("6:04 a.m."). (2) `AvoidTimeRow` drops the horizontal `fixedSize` on the whole row so a long label can wrap; a test with a long label at AX5 on 375 pt that the row is no wider than the line. **Follow-ups:** a spoken span on `AvoidTimesList.Item` and a spoken value on `FastingCard.Line` are required inputs now (what VoiceOver says for "7:29–7:44" and "10h 39m" is the caller's, wording to be approved); an empty `AvoidTimesList` draws nothing, tested; a widest-time test with "12:06 p.m." for `PrayerTimeHeader`; the word-fit test measures each word in the style it is drawn in; the duplicated assertion in `PrayerTickTests` goes; the two docs/11 wording errors are corrected (two layout tests on `NextPrayerCard`; 14 is a token, `Card` has no 14 option) | ⬜ |
| G2-41 | Fix round for G2-13 (code-reviewer, 14 Dec 2026: changes required, two items; the sacred-text check passed and the two Qiblah items of G2-36 are confirmed fixed) | B | G2-39, G2-14 | `Words`, `Names`, `NamesMore` | §6.14 | **Blocking:** (1) words and names are rows of one bordered list, as the frames draw them (`Words.dc.html:39`, `Names.dc.html:35`): `WordCard` and `NameCard` become chromeless rows (12 pt top and bottom, a `UsoolDivider` after every row but the last) and one list container component draws the frame's container (white, 1 pt `Border.default`, radius 20, 14 pt sides) around rows the screen supplies from its own lazy stack; the highlight moves onto the row. The component names in docs/11 stay; the rows' Notes say what changed, and dropping the frame's last-row hairline is listed as a difference. (2) No content string typed in tests: expected strings are built from the generated sample constants (`WordCardTests` around lines 72 and 74, `WordSetHeaderTests` 36 to 60). **Follow-ups:** the older stats test that pairs Toronto with 359.96° uses the placeholder; the stacked three-digit mini card is pinned by measuring the real card at xxxLarge in 162 pt; `UsoolCatalog` moves to `Support/`; the `WordCard` highlight keeps its tint and 2 pt border and drops the selected trait (G3 moves accessibility focus to the card when a word link lands); `WordsSamplesTests` also checks the set name, dimension, entry title and caption; no-break spaces keep "16 words", "· English" and "7,920 km" together where the string is UI copy or a formatter's output, never inside content; tests that restate constants or compare unrelated heights are replaced by measurements; doc comments and rows name sample constants, not typed examples. Not decided here: the Arabic style of the Name on the entry card (H-39 z) | ⬜ |
| G2-43 | Fix round for G2-14 (code-reviewer, 14 Dec 2026: changes required, one item; G2-39 confirmed fixed; the sacred-text check passed) | B | G2-41 | `Heart` | §6.15 | **Blocking:** `HeartStateCard`'s phrase matches the frame (`Heart.dc.html:35-37`, the same in all four states): a compact variant of the shared phrase panel with the green-tint fill, the Arabic on the leading side of one row and the transliteration (13, bold, upright) and meaning (12) in a column beside it, stacking at accessibility sizes; radius from the nearest token to the frame's 14 (listed as a difference); same reading order and "Show Arabic" reveal as the shared panel. The orchestrator ruled for the prototype; the shared panel is not listed in PRD §9. **Follow-ups:** `ViceCard` takes the remedy as the content's own markup string (no split and rejoin; the generator's split goes); the no-typed-Arabic test covers U+FDFA, the presentation forms and the Arabic supplements; a sample chosen by the longest Arabic phrase, snapshotted at AX5 on 375 pt shown and hidden; a no-break space before the gloss's " · "; the `ViceCard` and `VirtueCard` rows say "name · Latin term" and list the fidelity differences (title 20 to 19, remedy radius 10 to 8); the catalog page holds a selection in `@State` so the audit can see the selected state; nits in the fasting tests (the a.m. comment, an unasserted height) Built on `agent/swiftui-builder/G2-43-48` (`22ffe90`, 16 Dec 2026), with G2-43 and G2-48 together. Review 16 Dec 2026: changes required, two blocking; rebase and items in G2-61 | ✅ merged through G2-72 |
| G2-48 | Fix round for G2-41 (re-review, 14 Dec 2026: changes required, one item), done with G2-43 | B | G2-41 | `Words`, `Names`, `NamesMore` | §6.14 | **Blocking:** a highlighted first or last word row loses its border on the list's rounded corners (the row's rectangle border is cut by the list's clip; visible in `wordcard_highlighted_default.png`): draw the highlight inside the row's own bounds with its own radius (which also removes the inset environment key), or pass each row its position and draw the outer corners with the list's radius; a pixel test that the curve between the corner and the straight edge carries the border; re-record the highlighted and list baselines. **Also, important for G3:** `BorderedList` lays out every row eagerly (`Group(subviews:)` in a `VStack`), so 99 Names in it would not be lazy, and a `LazyVStack` passed in counts as one row with no dividers. Make the container lazy (and prove it resolves rows lazily) or measure 99 eager rows against the scroll budget in CONSTRAINTS.md and correct the docs that say the screen keeps its lazy stack. **Follow-ups:** typed content left in one test comment, one assertion (`"1"` instead of the sample number) and `HeartEntryTitle`'s doc comment; U+00A0 in `WordSetHeader`'s default value; a fr_CA case and a real control for the distance test; the Name row's English line about 6 pt lower than the frame and the 2 pt for 3 px word gap fixed or listed in docs/11; `surfaceAndRadius` and `rowPadding` measure what their names say. For the merge: `RenderedPixels.swift` collides with the design-change branch's `PixelProbe`; its readers move into `PixelProbe` and the file goes Built on `agent/swiftui-builder/G2-43-48` (`22ffe90`, 16 Dec 2026), with G2-43 and G2-48 together. Review 16 Dec 2026: changes required, two blocking; rebase and items in G2-61 | ✅ merged through G2-72 |
| G2-49 | Fix round for G2-21 and G2-15 (code-reviewer, 15 Dec 2026: changes required; privacy gate failed on one point) | C | G2-21, G2-15 | `Splash` | §6.0, §6.5 | **Blocking:** (1) `NotesLockGate` animates every state change, so on re-lock the outgoing note keeps drawing while it fades for 150 ms, just as the app goes to the background and the switcher picture is taken: only a change toward showing the content may animate (no transition on the way to locked), with a unit test of the rule and a read of the applied transition. (2) The Opening's loading bar is the frame's: a 40% segment sliding across, not a fill from a `progress` input (the frame's bar measures nothing, and PRD §9 lists no change); `progress` goes; under Reduce Motion it stays a still 40% fill. **Follow-ups:** an optional accessibility-focus binding for the begin button (PRD §6.0: focus moves to it); a 375 × 667 snapshot of the live Opening at default size, and a report of whether it scrolls there; the order test reads `ArabicText`'s text in order (Bismillah, then the phrase) and checks the dedication's characters and that the only gold run is "Sadaqah"; `.accessibilityIgnoresInvertColors()` on the logo (03 §8); the background pattern centred on the logo at every width; the dedication declares the frame's line height (1.5) once the line-height rule merges; one `splash_returning` AX5 image. **For G3:** a cover over the note screens whenever the scene is not active; re-lock on background with animations off, never on inactive (the Face ID sheet makes the app inactive); store file protection complete; no auto-advance on the Opening while VoiceOver is running Built on `agent/swiftui-builder/G2-49` (`1b6e453`, 15 Dec 2026). Review: privacy gate passed, look kept; fix round G2-57. The Opening is 698.67 pt tall at default size, so it scrolls about 32 pt on an iPhone SE (H-39 (ag)). | 🟡 |
| G2-50 | Negative tracking is discarded across the kit | tokens | G2-47 | all frames | 03 §3.2, PRD §9 #14 | `UsoolText` (and the Opening's dedication) apply `max(tracking, ligatureFreeTracking)`, which turns −0.01em (`titleM`, `headline`) and −0.02em (`display`) into +0.01 pt, so titles lose the frames' tight tracking. Verify against the platform whether a non-zero tracking already turns ligatures off (PRD §9 #14 is why the floor exists), then apply the floor only where tracking is 0; test first on a rendered title; part of the design-change re-record and ADR 025 | ✅ merged with G2-63 as `503d902` (17 Dec 2026); `LessonOpenPerformanceTests` rerun owed on a quiet machine |
| G2-51 | Fix round for G2-23 and G2-24 (code-reviewer, 15 Dec 2026: changes required; privacy gate failed on two scrubber items) | C | G2-23, G2-24 | none | ADR 026, docs/13 SP-3 to SP-5, SP-9 | **Blocking:** (1) two idle-timer holds of the same kind: dropping one lets the screen sleep while the other lives; count holds per holder, test two tokens of one kind; (2) opt-out or reset during a multi-batch flush is untested (deleting the generation guard leaves every test green): a suspending sender, 40 events, flush, opt out (and separately reset), exactly one request; doc that a request already handed over cannot be recalled; (3) privacy: exception type and mechanism skip the coordinate check (`name(safe(...))`, test); (4) privacy: the coordinate pattern misses a 2 dp pair (the app's own area key shape), comma decimals and a single coordinate: count numbers with 2 or more decimals, accept a comma between digits, tests, plus a regression test that a kernel version, an ISO time and `9.37.0` are kept; (6) an empty Face ID reason throws an Objective-C exception: guard and return `.unavailable`, test. **Also:** (5) install-specific paths in `codeFile` and frame `package` cut to start at `<Name>.app/` or the system prefix, test with a UUID path; (7) `availability()` gets a separate case for setup errors, `.noPasscode` only for `passcodeNotSet`; (8) the recording analytics client rejects what the real one drops, test; (10) the protocol says features never gate requests on the monitor, `status` resets to online when the source stops, test; (11) `app_version` `^\d{1,4}(\.\d{1,4}){0,3}$`; (12) doc that a failed send drops the rest of that flush; (13) `Mutex` in place of `NSLock`. **Not in this round:** (9) the analytics id, H-41 (10). **Docs after it lands:** ADR 026 §6 shipped surface and "drops" wording (schema-architect); docs/privacy.md §2 to §5 (code-reviewer); docs/13 SP rows (test-runner) | ✅ merged in `b79af24` (17 Dec 2026) |
| G2-52 | Fix round for G2-16 (code-reviewer, 15 Dec 2026: changes required; content and lesson count pass) | D | G2-16 | `Main`, `TourBody` | §6.1, §6.2 | **Blocking:** (1) `docs/fidelity/g2/TourStartList.png`'s frame half shows "How to pray" where the frame binds "How to pray, step by step" (`TourBody.dc.html:247`): re-render with the frame's own bindings; (2) the frame halves of `WelcomeStep.png` and `TourOverlay.png` drop the wordmark, Bismillah and header logo and show 49 for the frame's 52 without a caption: show the frame as drawn or caption each edit, and state each half's width (390, 402); (4) the accessibility and Reduce Motion tests check constants, not views (eight mutations, all 66 tests still pass): read the hosted view's accessibility elements, inject the announcement poster and test a step change, assert the applied transition; (5) TourOverlay AX5 snapshots for stops 2 to 5 and 7 (only stop 8 exceeds 8192 px; snapshot it with an empty preview slot); (6) the tab highlight ring hugs the item as the frame does (min 64 by 52, 4 and 6 padding, `TourBody.dc.html:315`) instead of filling the slot; (7) the start-list chevron at the frame's size, badge 26 and row 48 listed. **Also:** (3) the header wordmark listed in the docs/11 row with owner G3-04; (8) the TourOverlay title growth check asserts the real 2.0 scale (`>= 1.9`) with the right reason, the start-list control measures the title text alone; (9) word-break checks over every string Welcome shows and all 24 stops; (10) the Reduce Motion preview really turns it on; (11) one shared tab face with `UsoolTabBar`, named constants, the large content viewer kept; (12) the small items in the review (stepCount default, literal 8, children `.ignore` on buttons, comment 6 vs 12, generator lint, " of " from the generator); (13) a note on each row that the images are re-shot after the line-height merge. Back and Next keep the `UsoolButton` variants until H-39 (ai). Built on `agent/swiftui-builder/G2-52` (`e67a534`, 16 Dec 2026): 468 component tests pass; the reviewer's mutations all turn tests red except removing the announcement post, which is checked by hand in H-37. Re-review 16 Dec 2026: earlier findings fixed; rebase and items in G2-60 | ✅ merged through G2-64 |
| G2-53 | Last fix round before ADR 025 (code-reviewer re-review of G2-47, 15 Dec 2026: changes required; code sound, totals match git) | tokens | G2-47 | all frames | 03 §3, §8 | **Blocking:** (1) a full green `make snapshots` (UsoolUI and UsoolFeatures, including `NextLessonButtonTests`) and `make lint` at the branch head, because `fixedSize` now reaches every `UsoolButtonStyle` user and the coverage check runs in every snapshot; (2) the ReflectCard reason is the renderer's placeholder (`ImageRenderer` cannot draw the UIKit-hosted `TextField`; `reflectcard_empty_*` and `_filled_*` are byte-identical), not iOS: give the editor a static snapshot face sharing metrics, as `TextArea` does (`TextAreaStaticField`), so empty and filled differ, and correct the comment, `changed.txt` and `not-fixed.md`; (3) one rendered check per kind (compact, detailed, PrayerStep) with the widest real title at AX5 on 375 (drawn lines or laid-out width), the two tag texts measured at AX3 and AX5 ("Recommended" is about 2 pt from the edge), and the StepCard/PrayerStep counts (65 and 12) pinned by a UsoolFeatures test on the pack. **Evidence:** `StepCardTests.png` redrawn at one scale with its caption matching `not-fixed.md`; the ImamCard caption "10 to 8"; the image script committed with its command. **Also:** `FrameCoverage.measure` records an issue when it returns nil (both packages); show `aStackOfButtonsIsCoveredAtAX3` failing on `1be3413`'s chrome; `widestWordIsCongregation` reports the widest word and its margin instead of naming it Built on `agent/swiftui-builder/G2-53` (`5db6987`, 15 Dec 2026); final review: ready for ADR 025. Before merge: one green UsoolFeatures run, `make test-ui`, Pillow pinned and `compose.py` lint-clean, the review's nits (comment wording, `sourceLocation` through `FrameCoverage`) | 🟡 |
| G2-54 | Crash scrubber by declared shape (code-reviewer re-review of G2-51, 15 Dec 2026: changes required; privacy gate failed on three scrubber holes; every other G2-51 item proven by revert) | C | G2-51 | none | ADR 026 §3.2, docs/13 SP-5 | Two review rounds have each found new ways to hide a coordinate in a kept string, so the rule changes from "keep strings unless they look like a coordinate" to "every kept field has a declared shape, and a value that does not match its shape is dropped"; the coordinate check stays as a backstop. **Blocking:** (1) the clock-time exemption goes; `app.app_start_time` is kept only as a whole ISO 8601 value and sent cut to whole seconds; (2) a path with a `.` or `..` component keeps its last component only, and the system prefixes narrow to `/System/Library/` and `/usr/lib/`; (3) a non-integral `.double` context value is dropped; (4) digits of any script (`numericType == .decimal`) and the fullwidth marks are normalised before the check; (5) `goodFieldsStay` compares the whole debug image list again, with only `codeFile` changed; (6) `kernel_version` leaves the allowlist (`os.build` carries the same). **Also:** (7) `app_version` uses ASCII `[0-9]`, with Arabic-Indic, fullwidth and Devanagari versions rejected in the test; (8) the idle-timer doc says features use tokens and never a raw `release`; (9) the `Biometrics` case and protocol wording from the review (lock off: not offered; lock on: stays locked, never "nothing to unlock with, so open"); (10) the flush-race tests await the gated send instead of yielding 300 times. Residual shapes (degrees-minutes-seconds, scaled integers, a single 2 dp number) are listed for docs/privacy.md Built on `agent/swiftui-builder/G2-54` (`953a43b`, 15 Dec 2026): every kept field has a declared shape; symbol names are no longer sent (H-41 (15)). Re-review 16 Dec 2026: privacy gate passed, fix round G2-58 | ✅ merged in `b79af24` (17 Dec 2026) |
| G2-55 | Fix round for G2-45 (code-reviewer, 15 Dec 2026: changes required, two blocking items; everything else in G2-45 confirmed) | A | G2-45 | `Quiz`, `Path` | §6.4, §6.6 | **Blocking:** (1) `quizverdict_longest_why_ax5_se.png` shows "recommended." with its full stop alone on the next line and no test catches it: a word-fit test for every check-in's why at AX5 on 375 pt in the why's own style at the verdict card's inner width, the options of the longest-why and longest-word questions in the AnswerOption word-fit test, then a layout fix and a re-record; (2) `ResultCard.png`'s frame half draws the frame's own literal message and button ("Alhamdulillah. Knowledge brings you closer to God when you act on it. Next up: wudu, the ritual washing.", "Start the wudu guide", copied from `Quiz.dc.html` by script), setting only the score. **Also:** (3) `QuizQuestion.png`'s frame half uses the frame's curly apostrophe, the difference listed (H-40 (o)); (4) the fidelity script committed under `ios/Packages/UsoolUI/Scripts/` with repo-relative paths, reading style objects and literal text from the frame files, the StageAccordion badge at the frame's 16 px and its image regenerated; (5) the ResultCard size test measures the card's own buttons; (6) docs/11 lists the AnswerOption SF Symbol tick and cross (or draws them with `FrameTick`), the line heights the app uses where frames say 1.55, the "fi" ligature once, and "4 of 13 rows" on the StageAccordion image; (7) typed counts left in `StageAccordion.swift:340` and `ResultCardTests.swift`; (8) the FrameTick path and stroke read from `Path.dc.html:59`; (9) the longest-title sample paired with its own stage's position. The AX5 capsule oval in `resultcard_longest_pass_ax5_se` is the button shape the design branch changes, not this row Built on `agent/swiftui-builder/G2-55` (`32c63e6`, 16 Dec 2026): the verdict card keeps 8 pt sides at accessibility sizes so no why breaks; the fidelity script runs each frame's own template. Re-review 16 Dec 2026: both blocking items fixed; small items and the rebase in G2-59 | 🟡 |
| G2-56 | Merge preparation for the design-change branch (ADR 025 accepted, 15 Dec 2026) | tokens | G2-53 | all frames | 03, PRD §9 | The ADR's 03 text applied; docs/11 rows for `Tag`, `UsoolButton`, `NextLessonButton`, `StepCard`; PRD §9 rows for the imam tag and the Home and Tour tag radius; the reflection note field's placeholder in `Text.muted`; Pillow pinned and `compose.py` lint-clean; the final review's nits; full green runs on a quiet machine: `make snapshots`, all of `UsoolFeaturesTests`, `make lint`, `make test-ui`. The orchestrator merges after a check | ✅ merged as `a8696d9` (16 Dec 2026) from `fdbc936`: 418 component tests, 37 UsoolFeatures tests, `make lint` green; `make test-ui` fails as it does on `9079998` (G2-22) |
| G2-57 | Fix round for G2-49 (code-reviewer, 15 Dec 2026: changes required on history and evidence; privacy gate passed; the approved look kept) | C | G2-49 | `Splash` | §6.0, §6.5 | The first commit split so each commit is what it says (head tree unchanged); `ZStack` in place of `Group` under the gate's animation; the Opening bar tests pin the segment's position and the exact animation, the focus test checks the begin button; docs/11 rows corrected; a readable green result bundle. H-39 (ag) decided 16 Dec 2026: Josh accepts the 32 pt scroll on an iPhone SE as is | 🟡 built on `agent/swiftui-builder/G2-57` (`fd52534`, 16 Dec 2026): history split (no tree change), `ZStack`, bar and focus tests; 517 component tests pass. Re-review 16 Dec 2026: approved, privacy gate still passes; one docs line and three test tightenings folded into G2-44 |
| G2-58 | Fix round for G2-54 (code-reviewer re-review, 16 Dec 2026: privacy gate passed; changes required) | C | G2-54 | none | ADR 026 §3.2, docs/13 SP-5 | **Functional:** (1) the release is kept when it is `<the build's own bundle id>@<version>+<digits>` (bundle id passed in; the scrubber stays pure), not a hard-coded `org.usool.app@`; (2) frames keep the SDK's `inApp` flag, and the mechanism keeps `handled` and `synthetic` (Bools); (6) `build_type` values as Sentry 9.37.0 writes them (simulator, debug, enterprise, adhoc, test, app store, unknown). **Privacy hardening:** (3) `app_start_time` accepts `Z` only; (4) a debug image is kept only when a kept frame's address lies inside it; (7) `os.version` to iOS 26 or later, `os.build` to its real shape, `sdk.version` to the pinned version, the mechanism type to a closed list, and a path outside the bundle and the two system prefixes dropped instead of keeping its last component. **Tests:** (5) planted note text and near misses in every registered context text key; backstop-behind-shape cases that the shapes accept and the backstop drops; each change red first Built on `agent/swiftui-builder/G2-58` (`5b0c105`, 16 Dec 2026): 282 platform tests pass, and removing the backstop or the registry now fails tests. Final review 16 Dec 2026: privacy gate passed; the mechanism-type list is fixed to Sentry 9.37.0's own values (`nsexception`, lower case) in G2-62, then G2-54, G2-58 and G2-62 merge together with the doc edits to ADR 026, docs/privacy.md and docs/13 | ✅ merged in `b79af24` (17 Dec 2026) |
| G2-59 | Lane A onto the merged ADR 025 head, with the G2-55 re-review items (code-reviewer, 16 Dec 2026: changes required, small) | A | G2-55, G2-56 | `Quiz`, `Path`, `SchoolsCompare` | §6.4, §6.6, §6.13 | Rebase lane A (`agent/swiftui-builder/G2-55`) onto the phase head and re-record every lane A baseline, each moving only for ADR 025 reasons or the items below. **Items:** (1) fidelity images sized from the whole page, not the frame plus a constant (`AnswerOption.png` and `LessonRow.png` lose 7 and 16 pt at the bottom); (2) the free `Card(horizontalPadding:)` becomes a typed option (narrow sides at accessibility sizes), owned and tested by `Card`; (3) the verdict word-fit control asserts at the old width exactly, or every distinct piece runs through the real `QuizVerdict`, and the margin "recommended." fits by is recorded; (4) the narrow sides recorded for Josh (H-39 (aj)) and in docs/11; (5) the real-card check ranks pieces by rendered width with a fixed tie-break; (6) the fidelity script keeps the frame's `<style>` blocks, reads `data-props` and the preview width, and fails on any unresolved binding, so the tour can use it too; (7) one shared word-fit helper; (8) the test measures the verdict's own why text after rule B; (9) `tickStrokeUnits` moves onto `FrameTick` and `LessonRowIcon` stays private Built at `0cb8a3b` (17 Dec 2026) on `c54330e`; rule B declared text follows in G2-66 | ✅ merged with G2-70 as `2246e73` |
| G2-60 | Tour onto the merged ADR 025 head, with the G2-52 re-review items (code-reviewer, 16 Dec 2026: changes required; earlier findings 1 to 13 fixed or listed) | D | G2-52, G2-56 | `Main`, `TourBody` | §6.1, §6.2 | Rebase the tour (`agent/swiftui-builder/G2-52`) onto the phase head as one squashed commit for the components (its five commits do not each build), then re-record the tour suites for ADR 025 reasons only. **Items:** (2) tour tab labels clip at AX3 and AX5 on 375 pt ("Pray…", "Wor…"): items without the ring get the full slot as `UsoolTabBar` does, the highlighted item's insets shrink to the room left, with a natural-width test and a control that fails at today's 63 pt; (3) the test file header names what is checked by hand, the tour tabs' large content viewer joins the H-37 list (or a `ViewProbe` check with a control), and the arrival test says it proves the motion-off path only; never a probe test that depends on an injected environment value; (4) the tip tick draws the frame's path (`M5 12l5 5 9-10`, 16 pt, stroke 2.6) or is captioned; (5) the image invocations committed. **After lane A merges (G2-59):** the three images regenerated with the single fidelity renderer, with the Back and Next position, the Welcome intention callout and the stacked "What's this?" captioned (owner G3-03), and `docs/fidelity/g2/render/` removed. **Nits:** the docs/11 TourOverlay row's full stop and normal case, the intention placeholder in `WelcomeStepMeasuredTests`, the generator's exec bit Built on `agent/swiftui-builder/G2-60` (`0ebe210`, 17 Dec 2026): the tour squashed onto the phase head, 100 tour baselines re-recorded for ADR 025, tab labels whole at AX3 and AX5, the frame's tip tick; 526 component tests pass. Review 17 Dec 2026: confirmed apart from small items, which join G2-64 | ✅ merged through G2-64 |
| G2-61 | Lane B onto the merged ADR 025 head, with the G2-43/G2-48 review items (code-reviewer, 16 Dec 2026: changes required, two blocking) | B | G2-43, G2-48, G2-56 | `Heart`, `Words`, `Names`, `Today`, `Qibla`, `Times` | §6.3, §6.9 to §6.12 | Merge lane B (`agent/swiftui-builder/G2-43-48`, which holds every lane B branch) onto the phase head and re-record lane B's suites for ADR 025 reasons only. **Blocking:** (1) the compact duʿaʾ row stacks when its text column would be narrower than its widest word (a small `Layout` or `ViewThatFits` with a minimum column width), with the no-mid-word measure for `longestArabicState` at xLarge to xxxLarge on 375 pt, an xxxLarge snapshot, and a control for the width check; (2) the list's laziness is the caller's choice, `BorderedList(stack: .eager | .lazy)`, eager by default (Apple: start with a standard stack, go lazy only when profiling shows it), the row-count threshold goes, highlight supported on eager lists (or on both through `ContainerValues`), and a highlighted last row tested in a 25-row list. **Also:** (4) the typed-Arabic scan adds U+0870-089F, U+10EC0-10EFF, U+1EE00-1EEFF (and U+10E60-10E7F), controls at both ends, and the longest-state controls that can fail; (5) `ForEach(rows)` by subview identity, not index; (6) laziness numbers as a Swift Testing attachment, not stderr; (7) `rowPadding` measured with `LayoutMeasure`, not `_PaddingLayout`; (9) `RenderedPixelReaders` ported into `PixelProbe`, unused `pixelCount` deleted; (10) a middle-row highlight test; (11) docs/11 says the Arabic sits trailing from AX1, and the Arabic slot gets a sort priority (H-37 checks it); (12) after rule B, `paddingAndGap` re-run and `HeartStateCard.png` re-made. Only failing baselines are re-recorded Built at `f1e5877` (18 Dec 2026), unbuilt after the lane C merge; finished in G2-68 | ✅ merged through G2-72 |
| G2-62 | Crash scrubber mechanism types per Sentry 9.37.0 (final review of G2-58, 16 Dec 2026) | C | G2-58 | none | ADR 026 §3.2 | `nsexception` (lower case) kept, the closed list is the five 9.37.0 types, the image range exact at the top of the address space, the SDK's four fixed exception titles kept; approved, privacy gate passed | ✅ merged in `b79af24` (17 Dec 2026) |
| G2-64 | Tour's last round, after lane A (G2-59) and the title tracking (G2-50, G2-63) merge (code-reviewer review of G2-60, 17 Dec 2026: squash, re-record, tab strip and tip tick confirmed; small items) | D | G2-60, G2-59, G2-63 | `Main`, `TourBody` | §6.1, §6.2 | Merge the phase head into the tour and re-record only failing tour baselines (title tracking). **Items:** (1) docs/11 tour rows say the images wait for lane A's renderer and the title tracking, then the images are regenerated with `generate_g2_fidelity_images.py`, every remaining difference captioned (Back and Next position, Welcome intention callout, stacked "What's this?", owner G3-03), and `docs/fidelity/g2/render/` removed; (2) re-measure the 8192 px limit after rule B: if stop 8 with its start list now fits at AX5, snapshot it whole and drop the exception; re-check the Welcome step 1 claim the same way; (3) the tip tick test uses one shared predicate for the assertion and its control, reads the path and stroke from `TourBody.dc.html:199`, and its comment is corrected; (4) `TourTipTick` goes and `TourTipRow` strokes lane A's `FrameTick` with the tour's 2.6 stroke (no re-record expected); (5) the strip's natural-width test measures the face inside the item, or is renamed as a precondition; (6) the arrival comment reads "Reduce Motion off path only (the default environment, where the stop moves)"; (7) the README's commands become runnable full paths, or the README goes with the old renderer; (8) at merge, `0ebe210` folds into `ac5cce7` and `4aa7f5c`, `7f431f2`, `6002054` squash into one | ✅ fast-forwarded to `46afd55` (27 Dec 2026): reviewed; 1323 component and 37 lesson tests; stop 8 and Welcome step 1 at AX5 now snapshotted whole; the tour strokes lane A's `FrameTick`; `docs/fidelity/g2/render/` gone |
| G2-65 | Lane C's last round before merge (code-reviewer review of G2-44, 17 Dec 2026: changes required, small; privacy gate passed; re-record confirmed) | C | G2-44 | `Splash`, `Circle`, none (new) | §6.0, §6.5, §6.10, §6.16, §6.17 | **Required:** (1) history: the merge commit takes `5f70fa1`'s tree so every phase commit compiles, then `108400d` to `30cb21e` replay on top, said in the merge message; (2) the Opening dedication draws one named UsoolDesign style per the ADR 025 addendum (31.5 pt line pitch at default from `Splash.dc.html:36`, scaled, no tracking), with a probe test that the dedication carries it and the link does not, the Splash baselines and the SE height pin re-measured, and 03 §3.2's exception note; (3) NEW components' multi-line prose takes the table's line height (ADR 025 clarification, 17 Dec 2026): EmptyState body, PermissionPrompt, ErrorInline, Toast and MentorCard messages, ReportIssueSheet explanation and privacy line; re-record those once; (4) `MentorCard.png` and `NearYouList.png` app halves regenerated, and `SplashDedication.png` after (2). **Should:** (5) `PixelSnapped` moves into `SnapshotRenderer` kit-wide (no baseline should move; full run proves it), the control calls `ImageRenderer` directly; (6) ViewProbe gains `walk(visit:)`, `labels`, `has(_:)` and a non-empty attachments helper with `ViewReflectionTests`' controls, so lane B migrates mechanically; (7) a test that `UsoolButton`'s public initialiser always draws the secondary border, a probe check on the live `MentorCard`, a `width:` test per variant; (8) ViewProbe walks overlay and background content or documents the limit; the container test's near misses; the `PlacePicker` tap test proves focus; the deny list adds `String(contentsOf:`, `.write(to:`, `NSUserActivity` Built at `f5dc122` (17 Dec 2026): history rebuilt so every commit compiles; the phase head with the tracking fix merged; the dedication's named style (31.5 pt pitch, no tightening; SE height 697.33 pt, about a 30 pt scroll, within the 32 pt Josh accepted); NEW components' prose at the table's line height; 127 lane C baselines; three images. In final review | ✅ merged with G2-65 as `e686a7c` (18 Dec 2026) |
| G2-66 | Lane A: rule B declared line heights (found by G2-59, 17 Dec 2026) | A | G2-59 | `Quiz`, `Path`, `SchoolsCompare` | §6.4, §6.6, §6.13 | G2-59 (`0cb8a3b`) rebased lane A, closed its review items and made `generate_g2_fidelity_images.py` the single renderer (665 component tests pass), but left every lane A `UsoolText` at the natural line. The frames declare a line height for the quiz prompt (1.3), the why (1.55), the result message (1.55), the LessonRow title (1.3) and the StageAccordion about text (1.5), so rule B gives them `.declared`. Classify every lane A call site in `call-sites.md`, apply `.declared` test first, re-record lane A once more, regenerate its images. Lane B checks the same before its re-record (G2-61) | ✅ merged with G2-70 as `2246e73` |
| G2-63 | Follow-ups to G2-50 (code-reviewer, 17 Dec 2026) | tokens | G2-50 | `Zakat`, `Home` | 03 §3.2 | The zakat snapshot field draws like the real field, without tracking (8 baselines); one internal `usoolTracking(_:)` modifier used by `UsoolText` and `RichText`; tests over all five tracked styles and at AX3; compose.py docs | ✅ merged as `503d902` (17 Dec 2026) |
| G2-67 | Lane C follow-ups after merge (code-reviewer final review of G2-65, 18 Dec 2026: approved; small items) | C | G2-65 | none (new) | §6.17 | (1) the `OfflineBanner` message takes the table's line height (ADR 025 clarification), with a `NewComponentProseLineHeightTests` case and its 5 baselines; (2) `ViewProbe.Attachment` reads `sortPriority` and counts it in `isEmpty`, the `findsASortPriority` control is ported, and the `ViewProbe` header maps lane B's old names (`labels`→`label`, `hidesSelf`→`isHidden`, `hiddenFromVoiceOver`→`isHiddenFromVoiceOver`, `bits(of:)`→`rawBits`, `disabledModifiers`→`disabledModifierCount`); (3) the `pixelSnapped()` doc comment corrected; (4) the PlacePicker tap test renamed to what it proves, or a hosted-window first-responder check; (5) `OpeningDedication.trackingEm` drives the view or goes; (6) the MentorCard docs/11 row says "a state the prototype does not draw"; (7) the import scanner denies `toFile:`, `contentsOfFile:` and `FileHandle` | ✅ merged as `bc3c9e8` (26 Dec 2026): 696 component and 37 lesson tests pass; 6 OfflineBanner baselines. Note: UsoolDesign does not build with `swift build` on macOS (`lineHeight` needs macOS 26; the package declares iOS only); nothing in make or CI builds it for macOS, so it does not block G2. Adding `.macOS(.v26)` to its platforms would fix the library build if ever needed |
| G2-68 | Lane B's last round: build, re-record and full runs on the merged head (after G2-61, 18 Dec 2026) | B | G2-61 | `Heart`, `Words`, `Names`, `Today`, `Qibla`, `Times` | §6.3, §6.9 to §6.12 | G2-61 (`f1e5877`) built every review item (the compact duʿaʾ row stacks by its widest word, `BorderedList(stack:)` eager by default with highlight from a container value, rule B on eight lane B sites, the Arabic scan ranges, identity `ForEach`) and merged the phase head with lane C, but the merged head was never built or run. Build it, run `UsoolUIComponentTests` serially, re-record only failing lane B baselines (causes now include lane C's `PixelSnapped`), fix `nextprayer_standard_ax3`'s coverage at its cause, run all of `UsoolFeaturesTests` and `make lint`, regenerate `HeartStateCard.png` once lane A's renderer is on the head. `ViewReflection` stays until G2-69 Built at `ce89c9f` (26 Dec 2026): the merged head runs green, 1016 component and 37 lesson tests, lint clean; one baseline re-recorded (`nextprayer_standard_ax3`, its empty last row gone with `PixelSnapped`). Merge-readiness review 26 Dec 2026: changes required, merge round G2-71. `HeartStateCard.png` owed once lane A's renderer is on the head | ✅ merged through G2-72 |
| G2-69 | One test kit after every lane merges | all | G2-59 to G2-68 | none | docs/13 | The empty-last-row mechanism is settled: one `PixelSnapped` in `SnapshotRenderer` (merged with lane A, `2246e73`), lane A's bleed dropped, lane B's alpha 254 reverted in G2-71. Also: the `DeclaredLineHeightLaneATests` `tolerance` doc comment (titleM differs by 0.17 pt, not 0.5, at default); the pre-existing `SettingsList.swift:47` non-`Sendable` `onChange` passed to a `@Sendable` setter. Migrate lane B's `ViewReflection` callers (about 130) to `ViewProbe`, adding `values(of:)` if missing and keeping one `sortPriority`, then delete `ViewReflection`. Decide the `ForEach(rows)` side effect (SwiftUI builds the last row's body once at first layout; lane B relaxed its laziness assertion)  One word-splitting rule across the kit (`WordFit.pieces`, `ArabicPanel.words(in:)`, `HeartPhrasePanelTests.pieces(of:)`); the new `TwoStyleTitleTrackingTests` is another `ViewReflection` caller.  `Card`'s body repeats the narrow-sides rule instead of calling `CardSides.padding(for:)`: one source. `ArabicText` logs "Accessing Environment<CGFloat>'s value outside of being installed on a View" in the component run: find and fix the cause.  From the G2-64 merge review: two caption lines (WelcomeStep step 3's text area and privacy line come from PRD §6.1; the tour strip's SF Symbol tab icons) and the two images regenerated; `WelcomeStepMeasuredTests.swift:25` stale comment, the Welcome screen padding shared with its measure; `TourRingLayout` reads main-actor token maths from a nonisolated `Layout` (three isolation warnings: mark them `nonisolated`); a neutral string in the tour placeholder-resolver test; `Reported` in its own file.  **Found by running the gate's own tracker parser (27 Dec 2026):** it skips any row containing the word "Component" (that is how it skips the header), so seven lane C rows that name `NewComponentProseLineHeightTests` drop out and it counts 75 rows, not 82; the suite is renamed so no tracker row contains the word. | ✅ merged with G2-74 as `bfdbb16` (28 Dec 2026): whole test plan 2052 passed across 9 targets; the gate's tracker parser returns no problems (82 rows) |
| G2-70 | Lane A's merge round (code-reviewer review of G2-59 and G2-66, 18 Dec 2026: changes required; reviewer's own run 621 passed plus the known self-test) | A | G2-66, G2-65 | `Quiz`, `Path`, `SchoolsCompare` | §6.4, §6.6, §6.13 | Merge the phase head (lane C is in) and rebuild lane A's history so every commit compiles and passes its own snapshots (39 commits do not compile between `500c41c` and `ffe3637`; three carry black-bottom baselines fixed only in `27328f4`). **Blocking:** (1) that history; (2) the StageAccordion bar test probes only the bar's own rect: gold in the partial bar, green.700 in the complete bar, controls in the same rect, plus a `barStyle` unit test (today the badge and lesson discs satisfy it whatever the bar is); (3) docs/11 LessonRow row says 60 pt, not 56; (4) `SnapshotRenderer`: drop lane A's one-pixel bleed and keep lane C's renderer, with `PixelSnapped` rounding a real fraction up and noise to the nearest pixel (the reviewer's code), lane C's test rewritten to match, a kit-renderer control that a real band is still reported; one full run with no baseline moving. **Should:** (5) one `WordFit.swift` for lanes A and C with lane A's splitting rule; (6) the `titleM` declared test also beats the natural pitch; (7) the verdict tripwire also asserts the old width breaks by at least 1 pt; docs/03:152 lower-case "at" | ✅ merged as `2246e73` (26 Dec 2026): five commits that each build; 894 component and 37 lesson tests; the one `PixelSnapped` mechanism (real fractions round up). Splitting after a hyphen in the shared `WordFit` is looser, not stricter (pieces are never wider than words) |
| G2-71 | Lane B's merge round (code-reviewer merge-readiness review of G2-61 and G2-68, 26 Dec 2026: changes required; both G2-43/48 blockers fixed and sound; rule B correct; merge with the phase head clean) | B | G2-68 | `Home`, `Times`, `Qibla`, `Heart`, `Words`, `Names` | §6.3, §6.9 to §6.12 | **Blocking:** (1) `TwoStyleTitle` applies the ADR 025 tracking rule (the shared `usoolTracking` arithmetic, a 1000 reference, no 1/3 pt rounding): the Next prayer title is -0.60 pt in `display` and -0.22 pt in `titleM`, `PrayerTimeHeader` -0.18 pt in `headline`, where they draw +0.01 today; test first, re-record only NextPrayerCard and PrayerTimeCard title baselines; the doc comment and docs/11 row corrected. **Required:** (3) alpha 254 in `FrameCoverage` reverted to 255 (`PixelSnapped` is the one mechanism; with 255 every lane B suite passes); (4) docs/11 WordCard and NameCard rows lose the stale geometry and "another branch" sentences. **Also:** (2) `BorderedList` reads `rows.first`/`rows.last` only inside the highlight branch and draws rules without knowing the last row, so the strict "the last Name is not built" assertion comes back, and the two comments are corrected; (6) `QiblahStatsLayout` uses the same 0.01 tolerance, with a 0.3 pt-over test; (7) the tautological `HeartPhrasePanelTests` line goes; (8) `ArabicPanel.words(in:)` splits on U+0020 only, `compactPanelStaysNatural` checks the meaning line too, `call-sites.md` line numbers. History is kept; the merge message says `ad09df8` does not compile and `fdd4fbe` fixes it Built at `3fa58eb` (26 Dec 2026); re-check: ready to merge, 1024 component and 37 lesson tests; merged through G2-72 | ✅ merged through G2-72 (`16c9d20`) |
| G2-72 | Merge lane B into the phase head, with a full run (after the G2-71 re-check, 26 Dec 2026: ready to merge) | B | G2-71 | all | 03 §4.1 | Three conflicts with lane A need code: `Card.swift` keeps both lanes (`init(_:compact:sides:)`; vertical padding from `CardMetrics.padding(variant, compact:)`, horizontal `scale[4]` when `sides == .narrowAtAccessibilitySizes` at an accessibility size, else `CardMetrics` leading; both lanes' `CardTests` helpers unchanged), docs/11 Card row keeps both sentences, `call-sites.md` keeps both sections with recounted headers and the stale lane B line numbers fixed. Build the merge, run every suite, re-record only lane B baselines that fail (lane A's `PixelSnapped` may move one bottom row), regenerate `HeartStateCard.png` with the single renderer. The merge message says `ad09df8` does not compile and `fdd4fbe` fixes it. The orchestrator fast-forwards the phase branch to the result. For G3: the lazy Names screen checks, scrolled to the end at default and AX5, that the list's bottom has no `Border.subtle` run | ✅ fast-forwarded to `d2adb64` (27 Dec 2026): reviewed; 1226 component and 37 lesson tests, no baseline re-recorded |
| G2-75 | Fix the component defects the final catalog audit found (G2-22b, 27 Dec 2026) | B | G2-22b | `Qibla`, `Times`, `Home`, `Prayer`, `Opening`, `Report` | 11 §1, 03 §8 | QiblahDial fits the screen at every heading; TextArea named when its placeholder is empty; static elements carry static traits; NextPrayerCard one element per prayer whose activation point is the tick; AvoidTimesList one layout tree; audit page exposes only the current section; Qiblah readouts uncapped (H-42 c); PermissionPrompt title proven unclipped or `UsoolText` fixed; docs/11 rows updated | 🟡 9 commits on `agent/swiftui-builder/G2-75`; code-reviewer: changes required (activation point, action test, Qiblah readout element, docs, PermissionPrompt proof); fix round running |
| G2-76 | Follow-ups from the G2-75 review | all | G2-75 | `Qibla`, all | 13 | (1) test-runner sweeps every snapshot baseline that differs from a fresh render by more than 0 and less than the 0.1% tolerance, so drift from G2-50 tracking is found on purpose, not absorbed; (2) the Qiblah screen joins the G3 hitch measurement, since the rose now redraws its Canvas each animation frame; (3) in the G3 Today journey, `tap()` a prayer tick through its accessibility element and assert the selected trait flips, proving a real touch at the activation point reaches the tick through the overlay; (4) `NextPrayerCardElementTests` ink search: guard a null or empty search area and clamp it to the render, so a regression fails one test instead of crashing the run; take the card colour from `UsoolColor.Brand.black`, the width from `SnapshotDevice.iPhoneSE.width`, and check the ink height too (re-review of G2-75, 27 Dec 2026) | ⬜ |
| G2-77 | Audit findings that remain after the G2-22b part plan (27 Dec 2026) | B | G2-22b | `Words`, `Tour`, `Home`, `Qibla`, `Times` | 11 §1, 03 §8 | Each of these is checked against the screenshot the audit attaches before any change: NameCard section 1 "Text clipped" on an element with no label (standard size); TourOverlay 'TAB 2 OF 5 · BOTTOM BAR' "Text clipped" in sections 2 and 3 (standard size); QiblahMiniCard 'N' contrast in sections 1 and 2 (all sizes; the cap stays, H-42 c); PermissionPrompt section 3 body text contrast at AX3. A real defect is fixed test first; a finding with proof that the render is correct is reported, never approved by the builder. | ⬜ |
| G2-78 | The audit ignores a finding on an element wholly off screen in a part, with a coverage check (H-42 e, f) | test-runner | G2-22b | catalog audit | 13 | A pure, unit-tested coverage model: a finding is ignored only when its element lies wholly outside the visible area of that part, and the section fails unless the same element is audited wholly on screen in another part. An element taller than the visible area is reported, not ignored. The H-42 (a) approvals cover the same element in TourOverlay (H-42 f). Then the full `make test-ui` at default, AX3 and AX5. | ⬜ |
| G2-44 | Lane C's last fix round, after ADR 025 merges (re-review, 14 Dec 2026: changes required, one item; every earlier blocker and the privacy gate closed) | C | G2-42 merged | `Circle`, none (new) | §6.10, §6.16 | **Blocking:** content drawn outside the measured frame at accessibility sizes: `placepicker_error_ax5_se.png` (the "Try again" pill about 43 pt around a label that needs about 60, about 15 pt drawn outside the frame), smaller in `errorinline_variants_ax3_se.png` and as hairlines in three `EmptyState` AX3 images; the same black bands are in `usoolbutton_variants_ax3.png` with one-line labels, so the cause is not the wrapping capsule; G2-47 finds and fixes it on the design-change branch and adds the kit-wide check, and this task applies the result to lane C. `StateAction` stays as the value; `StateActionChrome`, its style, label and metrics, and `MentorCardActionChrome` go, and the actions draw `UsoolButton` (with a width option that does not depend on the variant); a kit-wide test fails when drawn content is taller than the measured frame; the affected baselines are re-recorded. **Follow-ups:** the masjid glyph uses butt caps as the frame does; the `PlacePicker` height test measures the text field itself, the whole 44 pt box focuses the field, and the placeholder uses a token colour; `PackageImportsTests` catches `;`-joined and comment-prefixed imports and denies `UIPasteboard`, `identifierForVendor`, `@SceneStorage`, `NSUbiquitousKeyValueStore`, `URLRequest`, `Data(contentsOf:`, `NSLog(`, `debugPrint(`, `dump(`; the confirm test checks the shortcut is the default action; the `Skeleton` preview stops calling `Circle/`; the typed report text moves into the generated samples as SYNTHETIC with an AX5 sample whose words fit; word-fit tests in the four G2-18/G2-20 components measure the rendered view; `MentorCard`'s secondary button loses the border the frame does not have; one reflection helper survives the merge (`ViewProbe`, absorbing `ViewReflection`'s hints, values and hidden-by-ancestor) In progress on `agent/swiftui-builder/G2-44`: lane C (`G2-57`, which holds every lane C branch) merged onto the phase head with ADR 025, then this row. Built at `30cb21e` (17 Dec 2026): 150 lane C baselines re-recorded, the state actions draw `UsoolButton`, `ViewProbe` absorbs the readers; 660 component tests pass. In review. Josh decided 17 Dec 2026 (H-39 (al)): the dedication draws the frame's 1.5 line height as a named exception; built in G2-65. Review 17 Dec 2026: privacy gate passed, re-record confirmed; small items in G2-65 | 🟡 |
| G2-45 | Fix round for G2-06 and G2-08 (code-reviewer, 14 Dec 2026: changes required, one item; G2-40's six follow-ups confirmed) | A | G2-07 | `SchoolsCompare`, `Path` | §6.4, §6.13 | **Blocking:** `SchoolFilter`'s samples use the frame's own words, byte-identical and marked "frame text, no key": "All four" for the first chip and "Show rulings for" for the group label (`SchoolsCompare.dc.html:73` and `:35`); the fidelity image's prototype half shows the frame's own text, not a hand-filled "All"; its docs/11 row is corrected; only `SchoolFilterTests` baselines are re-recorded. **Follow-ups:** two tests that pass on an empty tree get a count check, and the accessibility-tree helper records an issue when the private symbol is missing and restores the automation flag it changes; counts in tests and previews come from the generated samples, never typed; an exact 60 pt row-height test; synthetic dummy titles in tests; the longest-title tie resolved by rendered width; the done tick drawn as the frame's stroke-3 path, not the SF symbol; one key for "Lesson n of m". **Also, from the G2-07 review (changes required, 15 Dec 2026):** `ResultCard` draws its two finished titles with `VerbatimPillButton` (they are resolved strings, never localised again); `docs/fidelity/g2/AnswerOption.png` is redone at 1:1, uncropped, all four states (the orchestrator approved it from the question's image without opening it); the score gets its own key `ResultCard.score` with a default; the icons use `UsoolFont`; no option text typed in tests; snapshots of the longest why, the longest pass message at AX5, and lesson 7.5's question at AX5 on 375 pt; the size test measures the 56 and 44 pt targets; the icon test covers the disabled state; the seal is the frame's 72 pt and the result message is capped at the frame's 300 pt, each as a named metric; the fidelity images render the prototype with the bundled fonts loaded by `@font-face`. Default until Josh answers (H-40 n): VoiceOver announces the verdict and the why exactly as shown Built on `agent/swiftui-builder/G2-45` (`805d7a9`, 15 Dec 2026). Review: changes required, fix round G2-55. | 🟡 |
| G2-46 | `SegmentedFilter` (new docs/11 row, 14 Dec 2026) | A | G2-45 | `Path` | §6.4 | The Path's lesson filter as the frame draws it (`Path.dc.html:30-38`): track `#ECEAE3` with radius 14 and 4 pt padding and gap; equal segments 44 pt tall with radius 11; selected white with green 700 13.5 bold, unselected transparent with `#4A4A4A` 13.5 semibold; nearest tokens where none match. Generic options, selection in, `onSelect` out, `.isSelected` and "n of m", 44 pt, segments stack at accessibility sizes. Samples use the frame's words ("All lessons", "Essentials first", group "Lesson filter") marked "frame text, no key" | ✅ merged with G2-73 (27 Dec 2026): track 52 pt with 4 pt padding and gap, as the frame; tap and weight tests proven by mutation; 1345 component tests pass. Optional tidy: `selection` and `select(_:)` can be private |
| G2-40 | Follow-ups from the lane A re-review | A | G2-27 | `Home` | §6.3 | `DimensionCardRow` becomes a public, tested component in `Learning/` (three equal columns while the widest word fits, otherwise a stack; today it is a debug-only preview sample, so G3 could not use it), with its docs/11 note; the `DhikrCounter` haptic trigger is `taps` alone and the tests again assert the `.increase` kind and the button trait; a pressed surface under `.disabled(true)` does not dim (pixel test); the dhikr value key gets a key-style name with a default value so a failed lookup still speaks approved words; `Reported` in `FittedSize.swift` goes; docs/11 corrections (the trait claim, the relative radius check, the API path in the toast row) | ⬜ with the next lane A build |
| G2-35 | Fix round for G2-19 and G2-17 (code-reviewer, 14 Dec 2026: changes required, four small items) | C | G2-18, G2-20 | `Circle` | §6.10, §6.16 | **Blocking:** (1) `NearYouList` draws the frame's own masjid glyph as a `Shape` (`Circle.dc.html:57`, 24-unit grid, stroke 1.8, round joins), not `building.columns`. (2) `EmptyState` takes an optional second action (09 §7.7 gives two for `empty.noLocation` and `empty.circleNoPartners`), drawn as a secondary pill 8 pt below the first, with a two-action snapshot. (3) `NearYouList` rows have no action (neither PRD §6.16 nor the frame gives one): `onSelect`, `isEnabled`, the row style and face and their snapshots go. (4) The `MentorCard` test fixture no longer repeats the primary title as the secondary; the card has one action (PRD §6.16 makes the two alternatives), fills the row, and its body is `captionS` 12.5 with the declared line height. **Follow-ups:** `ErrorInline` uses the kit's `exclamationmark.circle.fill`, makes retry optional, and its samples pair the compass message with "Open Settings"; the two joins in `NearYouList` go through the UsoolUI catalog; sample times are built with `Date.FormatStyle`; the constant-echo accessibility tests read the view with `ViewReflection` (with positive controls); the word-fit tests measure the rendered view; `withoutAnActionNothingFires` asserts something; rows say that screens announce a failed retry or a lost connection. After G2-29 merges: `StateActionChrome` and its style go and `StateAction` draws a `UsoolButton` | ⬜ |
| G2-38 | Fix round for G2-18 and G2-20 (code-reviewer, 14 Dec 2026: changes required; privacy gate passed on data for all three gated components) | C | G2-35 | none (new) | §6.3, §6.5, §6.11, §6.17 | **Blocking:** (1) `PermissionPrompt` has no Face ID kind: 10 §2.2 says Face ID is asked only by the system prompt when the Settings toggle is switched on, and the borrowed title ("Locked") said something false; the kind, its catalog entry, tests and baselines go, and the disabled snapshot moves to the location kind. (2) `PlacePicker`'s no-results and error samples are plainly synthetic placeholders, not approved lines that say false things in a city search ("No partner masjids near you yet", "Times calculated on your phone…"). (3) `PlaceSearch` (an `@Observable` model that fetches) and the `PlaceSuggesting` protocol leave UsoolUI (ARCHITECTURE: view models and data access live in UsoolFeatures; UsoolPlatform cannot see a UsoolUI protocol); the view, its `State` and `PlaceSuggestion` stay; the search model is built in G3. **Follow-ups:** one package-wide import test with an allow-list and a deny-scan (attributes and access modifiers included); the one-`TextArea` test counts instances; the text field's minimum height is reserved by a hidden one-line text and measured in a window, not a number; `ConfirmSheet` drops its six stand-in baselines and stand-in tests, keeps the role and modifier tests, marks Cancel as the default action, and its row says the real dialog is checked by a G3 UI test; `Toast` cites PRD §6.3 for the 5 s, announces when its message changes, and shares its motion policy with `LessonCompleteToast` when the lanes meet; the `PlacePicker` field loses its 5 pt inset; generated samples replace the hand-typed ones; docs/11 rows corrected (`PermissionPrompt` variants are location and notifications: the compass needs no permission on iOS, 09 §7.5). **For G3 (recorded, not built here):** the live `MKLocalSearchCompleter` adapter keeps one completer, never biases by a location fix, returns localities only, logs and stores nothing, rounds the chosen city to 2 decimal places, and has its own privacy review; the report screen prevents a double send | ⬜ |
| G2-31 | Rose-angle accumulator and alignment hysteresis in `UsoolDomain` | formulas-engineer | G1-10 | `Qibla` | §6.11 | A pure, tested accumulator that keeps the rose angle continuous (first heading after off takes the short way from rest; going off rests at the nearest multiple of 360; QB-15), and hysteresis on the ±5° aligned threshold so jitter at the edge does not flip the state; used by G3-12. Doubt review (qiblah maths) | ✅ merged 14 Dec 2026 (`Qiblah.RoseAngle`, `Qiblah.AlignmentTracker`); doubt review: approve with follow-ups; the 6° exit is proposed and waits for Josh (H-39 y); follow-ups: pin or drop the half-turn rest rule, the doc comment on the 1° margin says what is assumed, the tracker is replaced on a place change, `dialRotation` in UsoolPlatform is redundant |
| G2-32 | Lesson renderer and card fidelity gaps found while measuring line heights (owed fidelity gate of G1-45 and G1-48) | A | G2-26 | `Wudu` and the lesson frames | §6.5 | Against the frames: lesson step cards are spaced about 13 pt where the frames have 16; `Card` draws its 1 pt border inside where the frames add it outside (2 px taller); lesson prose is `body` 15 where Wudu uses 13.5 px; lesson titles are `titleL` 26 where the frames have 28 px at 1.15. Each is checked against at least three frames before anything changes; token changes go through 03 §10 | ⬜ |

### Platform services and the component audit

#### G2-22 · Accessibility audit of the full component catalog · 🟡 harness on `agent/test-runner/G2-22` (`d1b6263`, 17 Dec 2026): pages read from the catalog, audited per section and per part at default, AX3 and AX5; no full green run yet (machine load 160 to 645). Seen on earlier runs, to confirm on a quiet machine and file to swiftui-builder: `LessonHeader` title clipped at AX3/AX5 (exact titleL line height shorter than the font's line box?), `NextLessonButton` Dynamic Type partially unsupported at AX3/AX5, `PrayerStep` text clipped at AX3, contrast findings in `PrayerStructureTable`, `QuranBlock`, `DataTable`, `SchoolDiffCard`. Rerun after the lanes merge, on a quiet machine
- **Owner:** test-runner · **Gate:** a11y · **Depends:** G2-01 to G2-21
- **Skills:** test-driven-development, constraint-driven-development, design:accessibility-review
- **Read:** 11 UI Kit §1 (A11y column); QA §4.4, §6
- **Prototype:** n/a
- **Inputs:** catalog
- **Deliverable:** catalog audit UI test at default, AX3 and AX5 with Reduce Motion on; A11y column ticks in docs/11 for every component that passes, with the checklist in the PR
- **Acceptance criteria:**
  - [ ] `performAccessibilityAudit()` 0 issues for all 80 components
  - [ ] Any failure filed back to swiftui-builder as a failing test
- **Tests to write first:** `CatalogAuditTests` extended to every catalog page and text size
- **Out of scope:** screen audits (G3 journeys)
- **Write:** `ios/UsoolUITests/**`, `docs/11` (A11y column only)

#### G2-23 · Haptics, idle timer and network monitor in `UsoolPlatform` · ✅ merged in `b79af24` (17 Dec 2026) after G2-51
- **Note (ADR 026, 14 Dec 2026):** the types are `NetworkMonitor` (the gate's name), `Haptics` with `HapticMoment`, and `IdleTimerControlling`; they live under `Sources/UsoolPlatform/{IdleTimer,Network,Haptics}/`. `DhikrCounter` and `QiblahDial` already play their two haptics with `.sensoryFeedback`, so `Haptics` has no caller yet and must not be called as well (it would buzz twice).
- **Owner:** swiftui-builder · **Gate:** none · **Depends:** G0-03
- **Skills:** test-driven-development, source-driven-development
- **Read:** PRD §3 (keep awake, haptics); 11 UI Kit `OfflineBanner`
- **Prototype:** n/a
- **Inputs:** none
- **Deliverable:** `IdleTimerControlling` (restores the previous value on exit), `NetworkMonitoring` (`NWPathMonitor`), haptic helpers; live + mock implementations
- **Acceptance criteria:**
  - [ ] Idle timer always restored, including when the view disappears unexpectedly
- **Tests to write first:** mock-based tests for restore and network transitions
- **Out of scope:** UI
- **Write:** `ios/Packages/UsoolPlatform/Sources/{IdleTimer,Network,Haptics}/**`, tests

#### G2-24 · Opt-in analytics and scrubbed crash reporting · 🟡 protocols, typed client, scrubber and tests merged in `b79af24` (17 Dec 2026); partly built on `agent/swiftui-builder/G2-23-24` (`b9ac5fb`): protocols, typed events, the client behind `RequestSending`, the scrubber, SP-3 to SP-5 tests, no-key factories; fix round G2-51. Waiting on H-41 (2) to (8), (10) to (12) and H-11: live sender, Sentry package, live reporter
- **Note (ADR 026, Proposed, 14 Dec 2026; H-41):** the types are `AnalyticsClient` and `CrashReporter` (the gate's names) under `Sources/UsoolPlatform/{Analytics,Crash}/`. Protocols, the typed `AnalyticsEvent` enum (20 cases from 10 §6), mocks, the allowlist scrubber and tests SP-3, SP-4, SP-5 can be built now; no package and no live transport until Josh answers H-41. `Biometrics` (for `NotesLockGate`, G2-21) is the gate's name for the `Authenticating` seam; `UsoolUI` cannot see `UsoolPlatform`, so the gate takes a lock state and an unlock closure.
- **Owner:** swiftui-builder (schema-architect adds ADR lines for PostHog iOS and sentry-cocoa) · **Gate:** privacy · **Depends:** G0-03, G0-37; H-11 (keys)
- **Skills:** test-driven-development, observability-and-instrumentation, security-and-hardening
- **Read:** 10 Onboarding §6; ARCHITECTURE §7 (sensitive data), §9; PRD §8
- **Prototype:** n/a
- **Inputs:** event table
- **Deliverable:** `AnalyticsEvent` enum with typed associated values (no `String` payloads); `Analytics` protocol with PostHog live implementation that starts opted out, never identifies, no person profiles, IP capture off, no session replay; `CrashReporting` with sentry-cocoa, `sendDefaultPii = false`, `beforeSend` strips intention and reflection text and coordinates; both disabled when keys are absent
- **Acceptance criteria:**
  - [ ] Nothing is sent before opt-in (mock transport test, SP-3)
  - [ ] Every 10 Onboarding §6 event exists with exactly its properties (SP-4 schema)
  - [ ] `beforeSend` test removes planted note text (SP-5)
- **Tests to write first:** the three tests above
- **Out of scope:** consent UI (G3-19)
- **Write:** `ios/Packages/UsoolPlatform/Sources/{Analytics,Crash}/**`, tests

---

## G3 · Screens (5 to 14 Jan 2027)

Every screen in PRD §6 as a feature module with an `@Observable` view model and its loading, empty, error and offline states, built only from components that are Code + Preview + Test ✅ (11 UI Kit §1 rule). Screen tasks carry **fidelity** and **a11y** gates; the fidelity snapshot goes side by side with the prototype frame in the PR. Common fields for swiftui-builder screen tasks:

- **Skills:** frontend-ui-engineering, test-driven-development, incremental-implementation, design:accessibility-review, performance-optimization
- **Context:** PRD §6 section for the screen; 09 §7 copy keys; ARCHITECTURE §4.2
- **Tests to write first:** view-model tests (Swift Testing, mocks for repositories and platform) for every AC; screen snapshot per state at iPhone 17 and iPhone SE (3rd gen), default and AX3
- **Write:** `ios/Packages/UsoolFeatures/Sources/<Feature>/**`, matching tests

A task below that lists its own Skills, Tests or Write replaces these defaults.

### G3 execution plan (31 Dec 2026)

**The gate.** `make verify-g3` (`tools/verify/verify_g3.py`, frozen) has 10 checks. At `2db2503` it reports `GATE G3: FAIL (2/10)`:

| # | Check | State at `2db2503` | What makes it pass | Tasks |
|---|---|---|---|---|
| 1 | `earlier-gates` | PASS | `verify_g2` still passes (it runs G0 and G1 too) | every slice keeps it |
| 2 | `frozen-gates` | PASS | `tools/verify/**` and `CONSTRAINTS.md` unchanged since `g0-complete` | never edit them |
| 3 | `screens` | FAIL: none of the 19 types | a type named `OpeningView`, `WelcomeView`, `TourView`, `TodayView`, `PathView`, `LessonView`, `CheckInView`, `WuduGuideView`, `HowToPrayView`, `PrayerReferenceView`, `PrayerView`, `QiblahView`, `ZakahView`, `SchoolsCompareView`, `WordsView`, `NamesView`, `HeartView`, `CircleView`, `SettingsView` in `UsoolFeatures/Sources` | G3-02 to G3-19 |
| 4 | `e2e-journeys` | FAIL: no test names E2E-1 to E2E-8 | a UI test naming each id | G3-22 to G3-25 |
| 5 | `e2e-iphone-17` | FAIL in the full run | `make test-ui` green | every slice |
| 6 | `e2e-iphone-se` | FAIL in the full run | `make test-ui SIM="iPhone SE (3rd generation)"` green | every slice; layouts checked at 375 pt |
| 7 | `ios-tests` | FAIL in the full run | `make test-ios` green | every slice |
| 8 | `app-coverage` | FAIL: no report | `build/coverage/coverage.json` (from `make test-ios`) at ≥ 70 % lines overall | view-model tests in every slice |
| 9 | `fidelity-baselines` | FAIL: no `docs/fidelity/approved.md` | the orchestrator's side-by-side approval of every screen baseline | G3-26 |
| 10 | `testflight` | FAIL: no `ios/fastlane/Fastfile` | the fastlane lanes | G3-27 (H-05, H-10) |

**Order.** Thin vertical slices, each one screen or one piece of wiring, test first, one commit per logical change, in the order the journeys reach them (E2E-1 first run, then E2E-7, E2E-2 and E2E-3, then E2E-4 to E2E-6, E2E-8 last):

| Slice | Task | Why here | Blocked by |
|---|---|---|---|
| S1 | G3-01 shell: typed routes, root phases, tab view with `UsoolTabBar`, one `NavigationStack` per tab, dependency container, launch arguments (fixed clock, fresh in-memory store, seeded returning profile); the other mocks come with the screen that needs them | everything routes through it | nothing |
| S2 | G3-02 Opening: startup, routing, the 30-minute resume rule, tap to advance, launch signpost | first screen of every journey | nothing (every string has a key) |
| S3 | G3-03 Welcome | E2E-1 step 2 | ~~H-40 (p)~~ settled by H-43 (c), 31 Dec 2026: Next and Back from `TourBody` |
| S4 | G3-04 Tour | E2E-1 step 3 | built 31 Dec 2026; H-40 (q) open (start-lesson titles) |
| S5 | G3-06 Path | E2E-1 ends on the Path; no copy gaps | nothing |
| S6 | G3-05 Today (without the "pray now" bridge) | E2E-1, E2E-7 | H-40 (g) default stands |
| S7 | G3-22 E2E-1 and E2E-7 | first journeys green on both simulators | S1 to S6 |
| S8 | G3-07 Lesson, G3-08 Check-in, G3-09 Wudu guide mode, G3-10 How to pray and Large steps, the 3.6 reference | E2E-2, E2E-3 | H-40 (b), (c) for the report sheet |
| S9 | G3-11 Prayer tab, G3-12 Qiblah | E2E-4, E2E-5 | H-40 (a) for the fasting card and avoid times, (d) for city search |
| S10 | G3-13 Zakah, G3-14 Schools, G3-15 Words and Names, G3-16 Heart | no journey of their own; the screens check | H-40 (j), (k), (m) |
| S11 | G3-17 Circle, G3-18 and G3-19 Settings, G3-20 notifications, G3-21 deep links | E2E-6, E2E-8 | H-12, H-13, H-40 (e), (i), H-41 |
| S12 | G3-23 to G3-25, G3-26 baselines, G3-27 fastlane | checks 4, 9 and 10 | H-05, H-10; Josh approves the baselines |

**Rules for every slice.** Screens compose `UsoolUI` components only; copy comes from the app catalog (`ios/Usool/Resources/Localizable.xcstrings`) through `AppCopy`, and tests read the same catalog file, so no screen string is typed twice; a string with no key is a copy gap for Josh (H-40), never invented. View models are `@MainActor @Observable` and take repositories, the clock and platform services as inputs; their tests use fixed dates (Toronto, 29 Nov 2026). The long simulator suites run on GitHub (`gh workflow run ios --ref <branch>`); the Mac runs one simulator target at a time. Xcode 26.6 on CI is stricter than 27.3 about main-actor isolation in `Sendable` closures, so each slice is built on CI before the next starts.

#### G3-01 · App shell: tab view, custom tab bar, navigation and mock injection · 🟡 shell, typed routes, navigator, root phases, startup and the first launch arguments (in-memory store, returning seed, fixed clock, Opening hold) built 31 Dec 2026 with Swift Testing and `AppShellTests`; mock location, heading, notification centre, authenticator and local API come with the screens that use them; fidelity and a11y gates owed
- **Owner:** swiftui-builder · **Gate:** fidelity, a11y · **Depends:** G0-23, G1-36
- **Skills:** frontend-ui-engineering, test-driven-development, source-driven-development
- **Read:** ARCHITECTURE §4.1 (navigation), §4.4; PRD §4; QA §4.8 (launch arguments)
- **Prototype:** `Home`, `Path`, `Times`, `Words`, `Heart`
- **Inputs:** components, repositories, platform protocols
- **Deliverable:** `UsoolApp`, `RootView`, `TabView` with the system bar hidden and `UsoolTabBar`, one `NavigationStack` per tab with typed paths, a dependency container, launch arguments that swap in a fixed clock, mock location (Toronto), scripted heading, recording notification centre, mock authenticator and the local API base URL
- **Acceptance criteria:**
  - [ ] App target files ≤ 60 lines each, no logic
  - [ ] Every PRD §4.2 destination is a typed route
- **Tests to write first:** a UI test that switches all five tabs under mocks; route enum tests
- **Out of scope:** individual screens
- **Write:** `ios/Usool/**`, `ios/Packages/UsoolFeatures/Sources/App/**`

#### G3-02 · Opening · 🟡 model, words and screen built 31 Dec 2026 (`OpeningModelTests`, `OpeningContentTests`, `AppShellTests`); a failed startup offers Try again (H-43 (a), 31 Dec 2026; UI `testAFailedStartupOffersTryAgainWhichRecovers`); prayer-times readiness joins with G3-05; fidelity, a11y and founder gates owed
- **Owner:** swiftui-builder · **Gate:** fidelity, a11y, founder · **Depends:** G3-01, G2-15, G1-14
- **Read:** PRD §6.0; ARCHITECTURE §4.4; QA OP-1, OP-2
- **Prototype:** `Splash`
- **Inputs:** `Opening.shouldShow` / `shouldRoute`, startup `TaskGroup`
- **Deliverable:** Opening screen with the startup sequence and routing (first launch → Welcome, else Today); background > 30 min shows it again
- **Acceptance criteria:**
  - [ ] Shows on every cold launch and after > 30 min in background; never twice within 30 min
  - [ ] Advances at max(2.0 s, data ready), cap 3.0 s; tap after 0.5 s
  - [ ] First frame with no awaits before it; signpost for launch metrics
- **Out of scope:** Welcome

#### G3-03 · Welcome (three steps) · 🟡 built 31 Dec 2026 (`WelcomeModelTests`, `WelcomeContentTests`, `WelcomeHeaderTests`, UI `WelcomeTests`); words keyed under H-43 (c); fidelity and a11y gates owed. Known differences for the fidelity pass: the step label sits under the header (the frame puts it in the wordmark row), and the intention callout is drawn in the screen as the G2 catalog page draws it
- **Owner:** swiftui-builder · **Gate:** fidelity, a11y · **Depends:** G3-01, G2-01, G2-02, G2-16, G1-16
- **Read:** PRD §6.1; 09 §7.2
- **Prototype:** `Main`
- **Inputs:** Profile repository
- **Deliverable:** one step per screen with "Step n of 3" and Back; "What's this?" opens 1.4 in a sheet
- **Acceptance criteria:**
  - [ ] Defaults `new` and `unsure`; Back keeps answers; writes `Profile` fields and `welcomeCompletedAt`
  - [ ] "Begin the path" opens the tour for the chosen profile; Welcome never shows again unless reset
  - [ ] The screen draws the wordmark and the Bismillah header above `WelcomeStep` (`Main.dc.html:22-31`); the component does not
- **Out of scope:** tour

#### G3-04 · Quick tour · 🟡 built 31 Dec 2026 (`TourModelTests`, `TourContentTests`, `TourPreviewsTests`, UI `TourTests`); controls keyed in 09 §7.12 under H-43 (c); stops and profiles from the pack with the lesson count derived; Skip, Go to Today and a start lesson set `tourCompletedAt` and go to Today (a start lesson also opens). Previews drawn: intro, Continue (Today), Path, start list; the Prayer, Words, Heart and Circle mock-ups are owed (their sample times, Arabic and mentor placeholder have no source). Start lessons show the lessons' own titles (H-40 (q) still open). Replay from "?" on Today starts at stop 1 (built with G3-05). Fidelity and a11y gates owed
- **Owner:** swiftui-builder · **Gate:** fidelity, a11y · **Depends:** G3-03, G2-16
- **Read:** PRD §6.2; 09 §7.3
- **Prototype:** `Tour`, `TourBody`, `TourMonths`, `TourRefresh`
- **Inputs:** `Tour.profile`, content tour data
- **Deliverable:** tour with 8 stops per profile, skip, replay from "?" on Today
- **Acceptance criteria:**
  - [ ] Lesson count derived (49); each profile's intro, Continue preview, Path view and three start lessons
  - [ ] Skip → Today and sets `tourCompletedAt`
  - [ ] The screen draws the logo and "Usool" wordmark in the tour header (`TourBody.dc.html:20-22`) and fills the overlay's preview slot (tab mini-screens hidden from VoiceOver; `TourStartList` on the last stop); the overlay scrolls at accessibility sizes
  - [ ] Uses `TourOverlay`'s defaults for Reduce Motion and the step announcement (the system setting and VoiceOver); both, and the tour tabs' large content viewer, are checked by hand in the H-37 VoiceOver pass
- **Out of scope:** none

#### G3-05 · Today · 🟡 built 31 Dec 2026 (`TodayModelTests`, `TodayContentTests`, `TodayPrayersTests`, `TodayPrayerWordsTests`, `PrayerScheduleLoaderTests`, `DailyRemembranceCardTests`, UI `TodayTests` and `TodayPrayerTests`): header (Hijri date when the API names the month, "?" replays the tour, Circle); Next prayer card from `PrayerScheduleLoader` (the repository's cache and API window, the device calculator for every other day; shared with G3-11), ticks saved per local day with a 5 s Undo, a not-started tick says when it starts, the button opens the prayer-steps lesson; the no-location card (actions open `.settings(section: .prayerTimes)` until the location flow exists); Continue, the dimensions and the daily remembrance. UI tests use the `returning-toronto` seed and never the network. The tab bar now sits inside each tab's screens so their safe area ends above it (it hid a toast's Undo). Open: H-44 (Arabic prayer names, the API host, the Settings gear). Owed: the welcome-back line, the first-Friday card, "May God accept it from you" on a first tick, the 300 ms signpost; fidelity and a11y gates
- **Owner:** swiftui-builder · **Gate:** fidelity, a11y · **Depends:** G3-01, G2-03, G2-04, G2-05, G1-01, G1-02, G1-13, G1-17, G1-18
- **Read:** PRD §6.3; 10 Onboarding §4, §5.3
- **Prototype:** `Home`
- **Inputs:** schedule, progress, repositories
- **Deliverable:** header (Hijri greeting, "?", Circle, Settings), NextPrayerCard with ticks and undo, Continue, dimensions, dhikr; first-run variants (no location, returning > 7 days, first Friday)
- **Acceptance criteria:**
  - [ ] Times equal the Prayer tab; ticks persist and reset at local midnight; future tick shows the toast
  - [ ] Renders in ≤ 300 ms from cache (signpost)
- **Out of scope:** "pray now" bridge (G3-10)

#### G3-06 · The Path · 🟡 built 31 Dec 2026 (`PathModelTests`, `PathContentTests`, UI `PathTests`); words keyed in 09 §7.11 under H-43 (c); Welcome saves the first filter for the starting point; the screen type is `PathView` (the gate names it; the domain type is aliased `PathLayout`); rows push `.lesson(id:)` (a stand-in until G3-07); the filter's VoiceOver group name reuses "Your path" (the frame has none); fidelity and a11y gates owed
- **Owner:** swiftui-builder · **Gate:** fidelity, a11y · **Depends:** G3-01, G2-06, G1-13
- **Read:** PRD §6.4; 09 §1.1
- **Prototype:** `Path`
- **Inputs:** `PathView.build`, progress
- **Deliverable:** Path with filter chips (default by start point, persisted), seven accordions
- **Acceptance criteria:**
  - [ ] Order and titles exactly as 09 §1.1; state updates on return from a lesson
- **Out of scope:** none

#### G3-07 · Lesson screen · 🟡 first slice 31 Dec 2026 (`LessonModelTests`, `AppNavigatorTests`, `NewTemplateSnapshotTests` listening check, UI `LessonTests`): top bar (place in the stage, back to where it was opened), the renderer with the reader's school and Show Arabic, progress started on open and the furthest block saved as blocks scroll into view (not the imams cards or an empty live slot), completion on the final button (check-in pushed; next or previous lesson in place; end of stage back), links and word chips routed, the Reflect note saved a second after typing and on leaving, behind the notes lock (one unlock until the app goes to the background, `LiveBiometrics`). The school footer is part of each lesson's text. "Report an issue" (`LessonReportTests`, `ReportIssueSheetTests`, UI `LessonTests`): the link under the lesson opens the sheet; Send posts exactly lesson id, the block reached (the first before any scrolling), content version, app version and the trimmed text; a sent report closes the sheet with a thank-you toast, one that fails keeps the sheet and the text with `report.failed` (Josh, 31 Dec 2026), announced to VoiceOver; nothing is stored to send later. Every report fails until a build names the API host (H-44 (b)). Owed: Path scroll position on back (UI test), swipe-back with the hidden navigation bar, fidelity and a11y gates
- **Owner:** swiftui-builder · **Gate:** fidelity, a11y, privacy · **Depends:** G1-45, G1-48, G2-20, G2-21, G1-16
- **Read:** PRD §6.5
- **Prototype:** `Lesson` and all lesson frames
- **Inputs:** renderer, repositories, settings
- **Deliverable:** top bar, header, blocks, key points, words, Reflect with private note behind `NotesLockGate`, school footer, primary button, "Report an issue"; progress saved on scroll; completion on the final button; Show Arabic setting
- **Acceptance criteria:**
  - [ ] All 49 lessons open; back returns to the same Path scroll position
  - [ ] User's school highlighted in every `schoolDiff` (none when `unsure`)
  - [ ] Report sends only lesson id, block id, content version, message, app version
- **Out of scope:** check-in (G3-08)

#### G3-08 · Check-in · 🟡 built 31 Dec 2026 (`CheckinModelTests`, `CheckinContentTests`, UI `CheckinTests` covering E2E-3 and CI-1, CI-3, CI-4; CI-2 in the unit tests): close, segmented progress and "1 / 3" ("Done" on the results) on top; `QuizQuestion` driven by `Checkin.reduce`, the verdict and why after a choice, "Next question" or "See results", the no-penalty line before answering; `ResultCard` with the score, the pass message on 2 or 3 right and the gentle one on 0 or 1, the reader's next lesson (as Today's Continue picks it, opened in place of the lesson, so back goes to the Path; "Back to Today" once everything is complete) and Try again. Each finished attempt is saved with its answers. Frame words keyed as docs/09 §7.13 (H-43 (c)). Owed: fidelity and a11y gates
- **Owner:** swiftui-builder · **Gate:** fidelity, a11y · **Depends:** G2-07, G1-12, G1-16
- **Read:** PRD §6.6; QA CI-1 to CI-4
- **Prototype:** `Quiz`
- **Inputs:** reducer, check-in content
- **Deliverable:** check-in flow saving `CheckinAttempt`
- **Acceptance criteria:**
  - [ ] Behaviour equals the reducer; verdict announced to VoiceOver; Try again resets
- **Out of scope:** none

#### G3-09 · Wudu guide and guide mode · 🟡 built 31 Dec 2026 (`GuideModelTests`, `GuideStepPageTests`, UI `GuideModeTests` with an accessibility audit): "Step through it" above the steps of a guide lesson (wudu 3.3, ghusl 3.4) opens guide mode as a full-screen cover: the pack's steps one per page (`GuideStepPage`), swipe or Next/Previous, Done on the last, close back to the lesson; the screen is held awake through `IdleTimerControlling` (`.guideMode`) and put back on close or when the model goes. Words docs/09 §7.14, layout PRD §9 #18 (H-46). Owed: fidelity gate, VoiceOver pass, a catalog page for `GuideStepPage`
- **Owner:** swiftui-builder · **Gate:** fidelity, a11y · **Depends:** G3-07, G2-23
- **Read:** PRD §6.7
- **Prototype:** `Wudu`
- **Inputs:** lesson 3.3
- **Deliverable:** "Step through it" one-step-per-screen mode with big type and idle timer disabled
- **Acceptance criteria:**
  - [ ] 9 steps with tags and counts; duʿaʾ text identical to the reviewed content
  - [ ] Idle timer restored on exit
- **Out of scope:** none

#### G3-10 · How to pray, Large steps and the "pray now" bridge · 🟡 built 31 Dec 2026 (`InProgressTests` in UsoolDomain, `LargeStepsTests`, `LargeStepPageTests`, UI `LargeStepsTests` covering E2E-2 with an accessibility audit): the walkthrough's twelve steps from the pack one per screen (al-Fatihah and al-Ikhlas unchanged), tap anywhere or Next to advance, screen held awake under `.largeSteps` and put back on exit; the bridge while a prayer's time is in progress (`PrayerSchedule.inProgress`); Done goes to Today, which offers "Mark {prayer} as prayed" and answers "May God accept it from you." Words docs/09 §7.15, layout PRD §9 #19, open questions H-47. Owed: fidelity gate, VoiceOver pass, the school notes are not shown in Large steps
- **Owner:** swiftui-builder · **Gate:** fidelity, a11y · **Depends:** G3-07, G3-05, G2-23
- **Read:** PRD §6.8; 10 Onboarding §3.1
- **Prototype:** `Prayer`
- **Inputs:** lesson 3.5, schedule
- **Deliverable:** walkthrough, `.largeSteps` full-screen cover (transliteration 24 pt, tap to advance, no tab bar), exit to Today offering "Mark {prayer} as prayed"
- **Acceptance criteria:**
  - [ ] 12 steps in order; al-Fatihah and al-Ikhlas from the verified source
  - [ ] Screen stays awake in Large steps and restores the setting on exit
- **Out of scope:** none

#### G3-11 · Prayer tab (lesson 3.7) · 🟡 built 31 Dec 2026 (`PrayerTabTests` unit and UI, with an accessibility audit at the top, the bottom and with no place): header with place, date, Hijri date and "How to pray"; five `PrayerTimeCard`s with the next outlined; device-calculated note; legend; `QiblahMiniCard` and `FastingCard`; `AvoidTimesList`; lesson 3.7's checklist; method footnote; "Mark this lesson as learned" (completes 3.7, opens its check-in); placeholders while loading; no-location state. Words docs/09 §7.16; PRD §9 #20; H-48 open. Journey audits allow only the two caps CatalogAuditFindings records (`UsoolUITests/JourneyAudit.swift`). Owed: the exact-snapshot AC needs the API mock (offline the times are the device's, within ±2 min), fidelity gate, VoiceOver pass, catalog page for PillLink
- **Owner:** swiftui-builder · **Gate:** fidelity, a11y · **Depends:** G2-09, G2-11, G2-12, G1-06, G1-18
- **Read:** PRD §6.10
- **Prototype:** `Times`
- **Inputs:** repository, schedule, qiblah
- **Deliverable:** Prayer tab with all states (loading placeholders, no location, cached with "Updated", device-calculated note) and "Mark this lesson as learned"
- **Acceptance criteria:**
  - [ ] Toronto 29 Nov 2026 under mocks equals the prototype snapshot exactly
- **Out of scope:** compass screen

#### G3-12 · Qiblah compass · 🟡 built 31 Dec 2026 (`QiblahTests` unit and UI, E2E-4 with a scripted heading, audits off, turning, aligned and with no compass): back header, the dial following the compass the short way, turn words and aligned state, stats (Toronto 54.6° NE, 10,496 km), Turn on compass, Use my location (with the location explanation first), the note line (waiting, no reading after 3 s, no compass, magnetic north, location not shared), the manual dial, the tips. Words docs/09 §7.17; PRD §9 #21; H-49 open. Launch switches `-usool-heading`, `-usool-no-compass`. Owed: real-iPhone check of the live heading and haptic, fidelity gate, VoiceOver pass, formulas-engineer review of the heading wiring, catalog page for BackHeader
- **Owner:** swiftui-builder (formulas-engineer reviews the heading wiring) · **Gate:** fidelity, a11y, doubt · **Depends:** G2-10, G2-11, G2-18, G1-15
- **Read:** PRD §6.11; ARCHITECTURE §5.3
- **Prototype:** `Qibla`
- **Inputs:** heading and location services
- **Deliverable:** compass with live heading, manual dial, failure copy, VoiceOver announcements throttled to one per 2 s and only on ≥ 5° change, haptic once per alignment
- **Acceptance criteria:**
  - [x] Toronto → 54.6°, 10,496 km; short-way rotation; works with location off using the chosen city (unit and UI tests)
- **Out of scope:** none

#### G3-13 · Zakah lesson with live nisab · 🟡 built 31 Dec 2026 (`ZakatTests` unit 13 and UI 2): the nisab from `/nisab` behind the 12 h cache (stale value with `error.nisabFailed` and Try again), the currency (Settings, else region, else CAD; unsupported falls back to CAD), the calculator from 8,000 with the three results. Words docs/09 §7.18; PRD §9 #22; H-50 open (the per-gram audit finding fails the UI journey until decided). Launch switch `-usool-nisab gold,silver`. Owed: H-50 (b), fidelity gate, VoiceOver pass, the Settings currency picker (G3-18)
- **Owner:** swiftui-builder · **Gate:** fidelity, a11y · **Depends:** G1-44, G1-48, G1-18
- **Read:** PRD §6.12
- **Prototype:** `Zakat`
- **Inputs:** `/nisab` via repository, currency setting
- **Deliverable:** nisab slot filled with live data, currency from region or CAD, "Updated {date}"
- **Acceptance criteria:**
  - [x] PRD §6.12 AC values under mocks (8,000 / 20,000 / 1,000) (unit tests and the UI journey)
- **Out of scope:** none

#### G3-14 · Four schools (1.4) and Schools compared · 🟡 built 31 Dec 2026 (`SchoolsCompareTests` unit 10 and UI 2): both parts from the pack under `BackHeader` ("Reference" over the pack's kicker), the filter opening on the user's school (all four when unsure) and showing only the rows that include the chosen school, tagged with it alone, the summary line, the groups as `SchoolDiffCard`s, the sources note and the link on (part 2 ends at the top of the Path; new link `path`). Lesson 1.4 was already built by the renderer (G3-07). Words docs/09 §7.19. Owed: H-51 and the AC's content test, fidelity gate, VoiceOver pass
- **Owner:** swiftui-builder · **Gate:** fidelity, a11y · **Depends:** G2-08, G1-48
- **Read:** PRD §6.13
- **Prototype:** `Schools`, `SchoolsCompare`, `SchoolsCompare2`
- **Inputs:** content
- **Deliverable:** both compare pages with filter defaulting to the user's school
- **Acceptance criteria:**
  - [ ] Filter shows only rows including the chosen school; every issue appears in at least one lesson's `schoolDiff` (content test, backend-builder adds it to CT)
- **Out of scope:** none

#### G3-15 · Words and the 99 Names · 🟡 built 31 Dec 2026 (`WordsTests` unit 7, UI 2): the Words tab (count line from the pack, the Names card with the pack's Allah and lesson 2.4's title, the three sets as `WordSetHeader` over `BorderedList` of `WordCard`s) and the 99 Names as one list with "Go to a Name" (`JumpMenu`, NEW). A lesson's word link selects Words, scrolls to the word, tints it and moves VoiceOver to it. Words docs/09 §7.20 and §7.21. Owed: H-52 ((b) fails the Names journey audit until decided), the QA §8 scroll test, fidelity gate, VoiceOver pass
- **Owner:** swiftui-builder · **Gate:** fidelity, a11y · **Depends:** G2-13
- **Read:** PRD §6.14
- **Prototype:** `Words`, `Names`, `NamesMore`
- **Inputs:** content
- **Deliverable:** Words tab (three sets) and Names as one lazy list with jump-to-number
- **Acceptance criteria:**
  - [x] 58 words and 99 names in prototype order; deep link scrolls to and highlights a word
  - [ ] No scroll hitches in the perf test (QA §8)
- **Out of scope:** flashcards (Phase 2)

#### G3-16 · Heart · 🟡 built 31 Dec 2026 (`HeartTests` unit 6, UI 2): the pack's page (kicker, title, intro; the four states; the vices, virtues and noble character as `SectionHeading` over `BorderedList`; "Study the heart, lesson by lesson" to lesson 4.1). The states are a check-in: none open at first, choosing one opens it and saves a `HeartCheckin`, choosing it again closes it; no score or history. PRD §9 #24. Owed: H-53 (fails the chosen-state journey audit until decided), fidelity gate, VoiceOver pass
- **Owner:** swiftui-builder · **Gate:** fidelity, a11y · **Depends:** G2-14, G1-17
- **Read:** PRD §6.15
- **Prototype:** `Heart`
- **Inputs:** content, `HeartCheckin` repository
- **Deliverable:** Heart tab with the selectable state check-in
- **Acceptance criteria:**
  - [x] No score or history shown; selection saved
- **Out of scope:** journal (Phase 2)

#### G3-17 · Circle · 🟡 built 31 Dec 2026 (`CircleTests` unit 5, UI 3; `NearYouTests` 3; UsoolAPI directory tests): back and "Your circle", the intro, the mentor card ("Find a mentor", scrolls to Near you), Near you from `/directory` behind its cache, within 50 km of the saved city or position and verified in the last 12 months, nearest first, on the phone; the no-location and no-partners states. The generated client had dropped `jumuah`, `newMuslimCircle` and `contactUrl` (fixed in `normalize_contract.py`). PRD §9 #25. Owed: H-54 (Tell us address), H-55 (fails two journey audits until decided), H-12b partners, fidelity gate, VoiceOver pass
- **Owner:** swiftui-builder · **Gate:** fidelity, a11y, privacy · **Depends:** G2-17, G2-18, G1-24, G1-18; H-12 (verified partners)
- **Read:** PRD §6.16; 09 §7.8; ARCHITECTURE §5.5
- **Prototype:** `Circle`
- **Inputs:** `/directory` cache, device location
- **Deliverable:** mentor section (partner set / find a mentor; no "Ask a teacher" section, H-15), Near you within 50 km sorted by distance computed on the device, "Tell us" mail compose
- **Acceptance criteria:**
  - [x] Location never sent for this screen (SP-2 check in the network mock)
  - [x] No placeholder text possible; empty states from 09 §7
- **Out of scope:** mentor matching (Phase 2)

#### G3-18 · Settings: prayer times, learning and zakah · 🟡 built 31 Dec 2026 (`SettingsTests` unit 10, UI 4; `PlaceSearchTests` 3; `AsrTimeTests` 4): opened from a new gear on Today and from every "Choose a city"; Location (city search with MapKit, or Use my location after the in-context explanation), method, ʿAsr time (`AsrTime`, stored as `asrTime`, changes Today, the Prayer tab and "pray now"), the five reminders and quiet hours (22:00 to 05:00), school, starting point, Show Arabic, Replay the tour, currency. Reminders are stored but not scheduled until G3-20. PRD §9 #26. Owed: H-56, H-57, fidelity gate, VoiceOver pass
- **Owner:** swiftui-builder · **Gate:** fidelity, a11y · **Depends:** G2-08, G2-18, G1-17
- **Read:** PRD §6.17; 09 §7.9
- **Prototype:** none (new)
- **Inputs:** settings repository
- **Deliverable:** location, method, ʿAsr school override, per-prayer notifications, quiet hours, school of law, starting point, Show Arabic, replay tour, currency
- **Acceptance criteria:**
  - [x] Every change applies immediately; notifications rescheduled within 1 s (each change starts a refresh; not timed on a device)
- **Out of scope:** privacy section (G3-19)

#### G3-19 · Settings: privacy and about · 🟡 built 31 Dec 2026 (same tests): Share anonymous usage (off; stored only, analytics are not wired yet), the notes lock (a successful check to turn it on or off; hidden without a passcode), Export my data (JSON through the share sheet), Reset progress (asks first, then Welcome starts at once), Why Usool exists, How content is checked, Version. Share Usool and Licences are left out until they have a link and a text (H-56). Owed: H-56, H-57 (the reset dialog fails its journey audit until decided), privacy.md items 6, 7 and 9, fidelity gate
- **Owner:** swiftui-builder · **Gate:** fidelity, a11y, privacy · **Depends:** G3-18, G2-21, G2-24, G1-19
- **Read:** PRD §6.17; 10 Onboarding §6 (consent copy)
- **Prototype:** none (new)
- **Inputs:** exporter, resetter, analytics, authenticator
- **Deliverable:** analytics opt-in (off by default), notes lock (requires a successful check to turn on; hidden without a passcode; Touch ID wording where relevant), export via share sheet, reset with confirm, About (dedication identical to Opening, how content is checked, share, licences, version)
- **Acceptance criteria:**
  - [x] Reset leaves only the analytics choice and shows Welcome next launch (Welcome shows at once; `testResetStartsWelcomeAgain`, DB-5)
- **Out of scope:** none

#### G3-20 · Notification permission flow and scheduler wiring · 🟡 built 31 Dec 2026 (`PrayerRemindersTests` 5, `ReminderOfferTests` 3, `NotificationTapsTests` 2, Settings and Today UI tests): `PrayerReminders` plans 12 days of each prayer turned on (at most 60, quiet hours and the ʿAsr time applied) and applies them through the one `NotificationScheduler` at launch, on return to the app, on a time zone change, after every Settings change and after Reset; no place, no prayer on or no permission removes them all. Permission is asked only from the reminders prompt: after the first marked prayer's Undo has gone (Today, once), or when a reminder is first turned on in Settings. A tap on a reminder opens Today. Owed: the Wudu guide trigger (needs a lesson exit for the guide's finish), H-58, doubt and privacy gates
- **Owner:** formulas-engineer · **Gate:** doubt, privacy · **Depends:** G1-09, G2-18, G3-05
- **Skills:** test-driven-development, source-driven-development, doubt-driven-development
- **Read:** PRD §7.2; 10 Onboarding §2.2, §5.2; ARCHITECTURE §5.2
- **Prototype:** none
- **Inputs:** scheduler, permission prompt
- **Deliverable:** authorization only from the reminders prompt; scheduling on every trigger; notification tap routes to Today
- **Acceptance criteria:**
  - [x] Never prompts at launch; ≤ 60 pending; text "{Prayer} has begun · {time}" (title and time as the body; H-58 a)
- **Tests to write first:** integration tests with the recording centre for each trigger
- **Out of scope:** none
- **Write:** `ios/Packages/UsoolPlatform/Sources/Notifications/**`, `ios/Packages/UsoolFeatures/Sources/Notifications/**`

#### G3-21 · Deep links, universal links and correction-pack refresh · 🟡 links built 31 Dec 2026 (`DeepLinkTests` unit and UI, `CircleTests` mentor): `usool://lesson/<id>`, `usool://words/<set>/<word>`, `https://usool.app/l/<id>` and `/p/<slug>` parse to typed routes, only for lessons and words the pack has; a link waits for the Opening and first-run screens, then a lesson opens on the Path and a word on Words; a partner link saves the slug only (cleared by Reset) and Circle's mentor card then asks that partner through its https contact link. The `usool` scheme is registered. Owed: the Associated Domains entitlement and AASA (H-13), the partner link's attribution campaign (H-59), and the `/config` correction-pack refresh
- **Owner:** swiftui-builder · **Gate:** fidelity, doubt (correction pack) · **Depends:** G3-01, G1-36, G1-24; H-13 (domain)
- **Read:** PRD §4.2 (deep links); ARCHITECTURE §5.4
- **Prototype:** n/a
- **Inputs:** router, `/config`
- **Deliverable:** `usool://lesson/<id>`, `usool://words/<set>/<word>`, universal links `/l/`, `/p/` (partner sets Circle partner only); `/config` read on launch and newer verified pack downloaded from Supabase Storage
- **Acceptance criteria:**
  - [x] E2E-8 routes; partner link stores no identity (the slug alone, in Settings storage)
- **Out of scope:** AASA hosting (H-13)

### E2E, fidelity and beta (test-runner unless noted)

Common fields: **Skills** test-driven-development, ci-cd-and-automation, debugging-and-error-recovery · **Read** QA §4.8, §4.9; the PRD §6 sections of the screens visited · **Prototype** the frames of the screens visited · **Inputs** the G3-01 launch-argument mocks and `mock_upstream` · **Deliverable** the journeys or lanes named · **Tests to write first** the journey itself, failing until its screens exist · **Out of scope** fixing screens (a failure goes back to the owner as a failing test) · **Write** `ios/UsoolUITests/**`, snapshot baselines, `ios/fastlane/**` · Every journey calls `performAccessibilityAudit()` on each new screen.

| ID | Task | Depends | Acceptance criteria | Gate | Status |
|---|---|---|---|---|---|
| G3-22 | E2E-1 (first run) and E2E-7 (returning user); nightly full-journey workflow on iPhone 17 and iPhone SE (3rd gen) | G3-02 to G3-06 | Opening 2 to 3 s; Path defaults to Essentials; Continue = Wudu; second launch skips Welcome | a11y | 🟡 `JourneyTests` E2E-1 and E2E-7 (31 Dec 2026); the Opening's 2 to 3 s is OpeningTests' timing, not timed here; nightly workflow owed |
| G3-23 | E2E-2 (learn and do) and E2E-3 (check-in) | G3-07 to G3-10 | Lessons completed; ʿAsr tick filled; "May God accept it from you."; CI-1 to CI-4 behaviour | a11y | ⬜ |
| G3-24 | E2E-4 (qiblah) and E2E-5 (offline) | G3-11, G3-12 | "Turn right" → "You're facing the qiblah" at 50° to 59°; offline relaunch renders everything; device note only where cache is missing | a11y | 🟡 E2E-4 in `QiblahTests`; E2E-5 in `JourneyTests` (a throwaway store never reaches the network, so it checks the fully offline case; a relaunch over a kept cache needs a persistent-store test mode) |
| G3-25 | E2E-6 (settings) and E2E-8 (deep links) | G3-18 to G3-21 | Hanafi ʿAsr updates Today; Fajr reminder removed in the recorded schedule; notes "Locked" after background; reset → Welcome; deep links land and highlight | a11y | 🟡 `JourneyTests` E2E-6 and `DeepLinkTests` E2E-8 (31 Dec 2026); the recorded schedule is checked in `PrayerRemindersTests`, and the notes lock needs a scripted Face ID launch switch (owed) |
| G3-26 | Prototype fidelity baselines for every screen (iPhone 17 and SE, default and AX3), reference image exported per frame; orchestrator approves side by side | G3-02 to G3-19 | Every PRD §6 screen has an approved baseline; any difference not in PRD §9 is filed as a bug | fidelity | 🟡 side-by-sides made 1 Jan 2027 (`docs/fidelity/g3/README.md`, from `ios/Scripts/fidelity-g3.sh` and UI `FidelityCaptureTests`): 20 screens, four sizes each (80 screenshots). Fixed from the review: lesson intros drawn (36 lessons), the tour fills the screen, the tour intro card's gold rule. Waiting on Josh: the four differences marked "Not in §9" (H-64) and `docs/fidelity/approved.md` |
| G3-27 | fastlane lanes and the first TestFlight build (internal, then external groups per partner) | G3-22; H-05 (Apple enrolment), H-10 (App Store Connect record) | `fastlane beta` uploads a build from CI on a tag; no secrets in the repo (API key via CI secret) | privacy | 🟡 `ios/fastlane/Fastfile` `beta` lane written 31 Dec 2026, never run (H-05, H-10); version pin, CI workflow and the first build owed (H-61 (c)) |
| G3-28 | Staging configuration for beta builds (owner: backend-builder): app points at the staging API; staging seeded with verified partners only | G1-27, G3-27; H-12 | Beta build hits staging; no example partner rows in staging | privacy | ⬜ |

---

## G4 · Hardening and launch readiness (15 to 22 Jan 2027)

Common fields: **Read** QA §2, §5 to §12; CONSTRAINTS.md · **Inputs** the G3 build and its baselines · **Out of scope** new features; anything a fix needs goes back to the component or screen owner as a failing test · A regression > 10% on any budget blocks the PR (QA §8).

| ID | Task | Owner | Skills | Gate | Depends | Deliverable | Acceptance criteria | Tests to write first | Write | Status |
|---|---|---|---|---|---|---|---|---|---|---|
| G4-01 | AX5 pass on every screen | test-runner, then swiftui-builder for fixes | test-driven-development, design:accessibility-review, frontend-ui-engineering | a11y | G3-26 | AX5 snapshots of every screen state (QA §4.9) and a fix list | No truncation, overlap or horizontal scroll at AX5 on iPhone SE (3rd gen); Arabic wraps correctly | AX5 snapshot tests per screen | `ios/UsoolUITests/**`, baselines; fixes in owners' paths | ⬜ |
| G4-02 | VoiceOver, Reduce Motion, Bold Text and Dark appearance runs | test-runner | design:accessibility-review, debugging-and-error-recovery | a11y | G3-22 to G3-25 | `docs/a11y-scripts.md` (A11Y-1 to A11Y-6) with simulator evidence; manual run on a real iPhone booked with Josh (H-18) | Reduce Motion: Opening bar static, dial without animation, no toast slide; Dark appearance keeps the app light with no broken colours | UI tests with Reduce Motion and Bold Text launch settings | `docs/a11y-scripts.md`, `ios/UsoolUITests/**` | ⬜ |
| G4-03 | Launch and Today performance | test-runner (fixes: swiftui-builder) | performance-optimization, test-driven-development | none | G3-02, G3-05 | Performance test plan: `XCTApplicationLaunchMetric`, Opening → Today signpost, warm start; median of 5 on the oldest available device or simulator | Launch to Opening ≤ 0.8 s; Opening → Today ≤ 3.0 s; lesson open ≤ 300 ms | Perf tests with baselines from CONSTRAINTS.md | `ios/UsoolUITests/Performance/**` | ⬜ |
| G4-04 | Scroll, memory, energy and reschedule performance | test-runner (fixes: swiftui-builder) | performance-optimization | none | G3-15, G3-12, G3-20 | Scroll hitch tests (99 Names, Words, 5.4, Schools compared), `XCTMemoryMetric` 10-minute run, qiblah energy note, reschedule timing | Hitch ratio < 5 ms/s; memory growth ≤ 20%; reschedule < 1 s | Perf tests | `ios/UsoolUITests/Performance/**` | ⬜ |
| G4-05 | Bundle secrets scan and Info.plist checks (SP-1, SP-8, ST-3) | test-runner | security-and-hardening, ci-cd-and-automation | privacy | G3-27 | CI job that unzips the release `.ipa` and scans strings for the key pattern and `api_key=`; Info.plist check for When In Use only, no background location, purpose strings matching 09 §7.5 | 0 findings; download size ≤ 40 MB | Fixture `.ipa` with a planted fake key fails the job | `.github/**`, `tools/security/**` | ⬜ |
| G4-06 | API abuse testing (SP-6) | backend-builder | security-and-hardening, test-driven-development | privacy | G1-25 | Schemathesis run against `openapi.json` in CI; fuzz findings fixed | No 500s; oversize bodies 413; rate limits hold | Schemathesis test module | `api/tests/**` | ⬜ |
| G4-07 | Final privacy review, privacy label and `PrivacyInfo.xcprivacy` (SP-2 to SP-5, SP-7, SP-9) | code-reviewer (manifest file: swiftui-builder) | security-and-hardening, code-review-and-quality | privacy | G2-24, G3-19 | Proxy-run checklist for SP-2 to SP-5 (run by Josh or test-runner on a device, H-18); final `docs/privacy.md`; `PrivacyInfo.xcprivacy` with required-reason APIs | Declarations match observed behaviour line by line; nothing sent to PostHog before opt-in | n/a (review) plus the G2-24 tests re-run | `docs/privacy.md`, `ios/Usool/PrivacyInfo.xcprivacy` | ⬜ |
| G4-08 | Device matrix regression (simulators) | test-runner | test-driven-development, debugging-and-error-recovery | a11y | G3-22 to G3-25 | E2E-1 to E2E-8 on iPhone 17, iPhone 15, iPhone SE (3rd gen) and the oldest available iOS 26 simulator | All green; any failure filed with a failing test | Matrix workflow | `.github/**`, `ios/UsoolUITests/**` | ⬜ |
| G4-09 | Fidelity review of every screen | orchestrator | doubt-driven-development | fidelity | G3-26 | Side-by-side review document listing every difference from the prototype | Every difference is either in PRD §9 or filed as a bug with an owner | n/a (review) | `docs/fidelity-review.md` | ⬜ |
| G4-10 | Content freeze and review status report | code-reviewer | source-driven-development, code-review-and-quality | content | G1-34 | Report of every ReviewRecord (pending / approved / stale) and open questions for Josh | CT-9 green; launch gate needs 49/49 lessons, 58 words, 99 names, 12 check-ins approved by Josh (H-03b) | n/a (review) | `docs/review-packets/status.md`, `content/reviews/**` | ⬜ |
| G4-11 | Launch checklist and rollback runbook | test-runner | shipping-and-launch, ci-cd-and-automation | none | G3-27 | `docs/launch-checklist.md` (QA §12.2) and `docs/rollback.md` (previous build, bundled content pack, previous API image) | Rollback rehearsed once on staging with evidence | n/a (runbook) plus a rehearsal log | `docs/**` | ⬜ |
| G4-12 | App Store metadata via fastlane | test-runner | shipping-and-launch | founder | G3-27; H-14 (store copy) | `ios/fastlane/metadata/**` from 12 Growth §3.2 with Josh's approved wording; screenshot lane | Josh approves every public string | Metadata lint (character limits) | `ios/fastlane/**` | ⬜ |
| G4-13 | Production API readiness and alerts | backend-builder | observability-and-instrumentation, security-and-hardening | privacy | G1-27, G1-28; H-06, H-09 | Production deploy (manual promotion), Sentry alerts (error rate > 2% over 15 min, p95 > 1.5 s), synthetic `/health/upstream` every 15 min, content report daily digest | Alerts fire in a staged test; no secrets in logs | Alert rule tests where the host supports them | `api/**`, deploy workflow via test-runner | ⬜ |
| G4-14 | Constraint and gate sweep | test-runner | constraint-driven-development | none | all G4 tasks | `make verify-g4` run with full output attached | `GATE G4: PASS` | n/a (the gate) | none | ⬜ |
| G4-15 | Launch-readiness report and go/no-go recommendation | orchestrator | shipping-and-launch, doubt-driven-development | founder | G4-01 to G4-14 | `docs/launch-readiness.md`: every PRD §10 release criterion and Roadmap launch-gate item with evidence or the human item still open | A clear go / no-go / beta-only-through-Ramadan recommendation for Josh | n/a (report) | `docs/launch-readiness.md` | ⬜ |

---

## Coverage check

Every PRD §6 screen and every QA case id has an owning task. `verify_g4` fails if a case id below has no passing test.

| Area | Case ids / screens | Tasks |
|---|---|---|
| Static | ST-1, ST-2, ST-3, ST-4, ST-5 | G0-03, G0-05, G0-13, G4-05, G0-15 |
| Content | CT-1 to CT-3, CT-10 · CT-4 to CT-8 · CT-9, CT-12 · CT-11 · CT-13 | G0-30 · G0-31 · G0-32 · G0-33 · G0-11, G1-36 |
| Prayer | PR-1, PR-3, PR-4 · PR-2 · PR-9 · PR-5, PR-7 · PR-8 · PR-6 · parity §4.5 | G1-01 · G1-02 · G1-03 · G1-04 · G1-05 · G1-06 · G1-07 |
| Notifications | NT-1, NT-2, NT-5 · NT-3, NT-4 | G1-08 · G1-09 |
| Qiblah, zakat, check-in, progress, opening | QB-1 to QB-15 · ZK-1 to ZK-5 · CI-1 to CI-4 · PG-1 to PG-4 · PG-5, OP-1, OP-2 | G1-10 · G1-11 · G1-12 · G1-13 · G1-14 |
| API | API-1 to API-3 · API-4 · API-5, API-6 · API-7, API-9 · API-8 | G1-22 · G1-21 · G1-25 · G1-24 · G0-08 |
| Local data | DB-1 · DB-2, DB-3 · DB-4, DB-5 | G0-09 · G1-46 · G1-19 |
| E2E | E2E-1, E2E-7 · E2E-2, E2E-3 · E2E-4, E2E-5 · E2E-6, E2E-8 | G3-22 · G3-23 · G3-24 · G3-25 |
| Security and privacy | SP-1, SP-8 · SP-2 to SP-5, SP-7, SP-9 · SP-6 | G4-05 · G4-07 (with G2-24, G2-21) · G4-06 |
| Accessibility | A11Y-1 to A11Y-6 | G4-02 |
| Screens (PRD §6.0 to §6.17) | Opening, Welcome, Tour, Today, Path, Lesson, Check-in, Wudu, How to pray, Prayer reference, Prayer tab, Qiblah, Zakah, Schools, Words + Names, Heart, Circle, Settings | G3-02, G3-03, G3-04, G3-05, G3-06, G3-07, G3-08, G3-09, G3-10, G1-48 + G3-07 (3.6 renders as a lesson), G3-11, G3-12, G3-13, G3-14, G3-15, G3-16, G3-17, G3-18 + G3-19 |
| Components | All 80 in docs/11 | G0-20 to G0-24 (10) · G1-37 to G1-44 (22) · G2-01 to G2-21 (48) |
