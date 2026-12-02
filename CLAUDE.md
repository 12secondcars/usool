# CLAUDE.md · Usool

Usool ("roots") is a free, ad-free, offline-first iPhone app (SwiftUI, iOS 26+) that gives new Muslims a structured path through the basics of Islam: 7 stages, 49 lessons in the order of *Being Muslim: A Practical Guide*, with a wudu guide, prayer walkthrough, prayer times, qiblah compass and zakah calculator built in, and the four Sunni schools shown wherever they differ. A small FastAPI server keeps the prayer-times key secret. It is built as **Sadaqah on behalf of the Rehman family**. Treat the work, and the people it's for, with that in mind.

## Read first (in this order)
1. This file
2. `ARCHITECTURE-ESSENTIALS.md` (one page)
3. Your agent definition in `.claude/agents/`, your section in `AGENTS.md`, and the task packet you were given
4. The doc sections the packet names (`docs/01` to `docs/13`)
5. The prototype frame(s) named in the packet (`prototype/project/*.dc.html`, exported from the Claude Design canvas; plain text in `prototype/txt/`)

## Commands
```bash
make setup               # brew bundle (swiftlint, gitleaks, xcbeautify), uv sync, supabase start
make ios                 # build the app for the simulator
make test-ios            # xcodebuild test -scheme Usool -destination 'platform=iOS Simulator,name=iPhone 17'
make test-domain         # swift test in ios/Packages/UsoolDomain (fast, no simulator)
make test-ui             # XCUITest journeys E2E-1 to E2E-8
make snapshots           # snapshot tests; RECORD=1 only when design-approved
make api                 # uv run uvicorn app.main:app --reload (api/), with mock_upstream
make test-api            # uv run pytest (api/)
make lint                # swiftlint --strict, ruff, mypy
make content-extract     # one-off: prototype dc.html → content/ (don't rerun without asking)
make content             # validate content/, emit the hashed pack + JSON Schema, copy into the app
make content-check       # validation only (counts, links, Arabic integrity, style lint, reviews)
make openapi             # export api openapi.json and regenerate UsoolAPI
make secrets-scan        # gitleaks detect
make verify-g0 … verify-g4   # phase gates (frozen after G0)
```
If a command here doesn't exist yet, `test-runner` creates it in the Makefile; don't invent alternatives.

## Repo map
`ios/Usool` (app target, routing only) · `ios/Packages/` (UsoolDesign, UsoolUI, UsoolDomain, UsoolContent, UsoolData, UsoolAPI, UsoolPlatform, UsoolFeatures) · `ios/UsoolUITests` · `api/` (FastAPI) · `supabase/migrations` · `content/` (YAML + Markdown source of all lesson text) · `tools/` · `docs/` · `prototype/`.
Dependencies go one way: `app → UsoolFeatures → UsoolUI | UsoolDomain | UsoolAPI | UsoolData | UsoolContent | UsoolPlatform → UsoolDesign`.

## Rules

### 1. Religious content is sacred data
- **Never** type, retype, "fix" or reformat Arabic text, Quran verses, duʿaʾs, hadith references or rulings by hand. Quran Arabic comes only from the pinned Uthmani snapshot (quranenc.com). Duʿaʾ text comes from the reviewed content.
- **Never** invent a ruling, hadith, reference, scholar or school position. If content is missing, leave a `TODO(content)` and tell the orchestrator.
- **Never** use a language model (Foundation Models or any other) to generate, summarise or rephrase religious content shown to users.
- Rulings are always attributed: "in the Maliki school". Where schools differ, show all four (`schoolDiff` block) and end with the standard footer.
- Any change under `content/` that touches meaning needs the **content gate**: `code-reviewer` checks it against the pinned sources (09 §6.1) and builds the review packet, Josh approves, the ReviewRecord is updated. There is no separate scholar review (decision log, 1 Dec 2026). CI blocks merges with stale ReviewRecords.
- Lesson text lives in `content/`, never in Swift.

### 2. Privacy
- No account needed, ever. No user identifiers in the MVP.
- Precise location never leaves the device. Round to 2 decimal places before any network call. When In Use permission only.
- Analytics are opt-in (PostHog stays opted out until the user says yes), typed, never identified, and never contain free text, coordinates, intention text, reflection notes or quiz answers.
- Religious affiliation is sensitive personal data. When unsure, collect nothing and ask `code-reviewer` for a privacy review.

### 3. Secrets
- The islamicapi.com key exists only in the API server's environment. Never in the app, a test fixture, a log or a commit. gitleaks runs in CI. Never read `.env*` files.

### 4. Design
- Values come from `UsoolDesign` only (SwiftLint custom rules: no `Color(red:` / hex literals, no `.font(.system(size:` outside tokens, no font size under 12).
- Fonts are Plus Jakarta Sans (UI) and Amiri (Arabic), bundled. Every text style scales with Dynamic Type (`relativeTo:`).
- Build screens from `UsoolUI` views that have previews and tests. No one-off styled views.
- Match the prototype. Every intentional difference is listed in PRD §9; anything else is a bug. The custom tab bar matches the prototype, not the iOS 26 system bar.
- Green buttons and small green text use `#007A00`, small gold text `#7A6635` (contrast).

### 5. Accessibility is part of done
44 pt targets · labels on every icon-only button · Dynamic Type to AX5 without clipping · Reduce Motion respected · Arabic runs tagged with `accessibilitySpeechLanguage = "ar"` and right-to-left layout on that view only · colour never the only signal · `performAccessibilityAudit()` passes in UI tests.

### 6. Copy
Plain, warm, second person. "God" in English copy; ﷺ after "the Prophet". Gloss Arabic terms on first use. No guilt, no streak-loss language, no "you missed". **No em dashes** in any UI copy or content (the content linter rejects them). All UI strings go through `Localizable.xcstrings`.

### 7. Product guardrails
No ads. No payments, StoreKit or subscriptions. No AI chat. No streaks that can be lost. No notifications the user didn't opt into. No in-app chat with strangers. No account required for anything in the MVP. The Opening dedication shows on every launch; don't remove or shorten it.

## How to work
- **Tests first, always.** Write the failing test (Swift Testing `@Test` for logic, snapshot or XCUITest for UI, pytest for the API), watch it fail, then make it pass (`test-driven-development`). Thinnest slice (`incremental-implementation`), one logical change per commit (`git-workflow-and-versioning`).
- Domain logic is pure Swift with injected `now`, `TimeZone` and `Calendar`; test with fixed dates (fixtures: Toronto, 29 Nov 2026).
- Before using any framework API, check Apple's or the library's official docs for the pinned version (`source-driven-development`). Don't add a Swift package or Python dependency without an ADR line from `schema-architect`.
- Stay inside your owned paths (AGENTS.md §3.4).
- Don't weaken a test, skip a test (`.disabled`, `XCTSkip`, `pytest.mark.skip`), re-record a snapshot to hide a change, lower a threshold in `CONSTRAINTS.md`, or add `// swiftlint:disable` or `# type: ignore` to get to green. Fix the cause or report it.
- Finish with the report format in AGENTS.md §3.2.

## Definition of done
Acceptance criteria met with evidence · tests written first and passing · lint and types clean · gates approved (content, privacy, fidelity, accessibility as applicable) · UI Kit tracker and docs updated in the same PR · `code-reviewer` approved.

## Known gotchas
- **iOS allows 64 pending local notifications.** We schedule 12 days × 5 prayers = 60. Don't add more without changing the window.
- **Hanafi ʿAsr** is later (twice the shadow length). Hanafi users see Hanafi ʿAsr as the main time; everyone else sees the standard time with the Hanafi time in the description. Fetch both (`school=1` and `school=2`).
- **Prayer ticks and the dhikr counter reset at local midnight,** not at Maghrib. The Hijri date shown is the one the API returns for the civil date (matches the prototype).
- **After ʿIshaʾ, "next prayer" is tomorrow's Fajr.** Test the 23:59 → 00:00 boundary and DST changes (Toronto: second Sunday of March, first Sunday of November).
- **High latitudes** (northern Canada) can make Fajr and ʿIshaʾ undefined in summer; use the method's high-latitude rule in Adhan Swift and test it.
- **Compass:** use `trueHeading` when it's ≥ 0, otherwise `magneticHeading`; set `headingOrientation` from the interface orientation; the dial must rotate the short way round. `trueHeading` needs location to be running.
- **Arabic in SwiftUI:** set `.environment(\.layoutDirection, .rightToLeft)` on the Arabic view only, not the screen; test wrapping at AX sizes. Amiri needs extra line spacing (token `arabicLineSpacing`).
- **SwiftData:** every schema change is a new `VersionedSchema` with a migration stage and a test that opens a store written by the previous version.
- **Swift 6 strict concurrency:** CLLocationManager delegates arrive on the thread the manager was created on; create it on the main actor.
- **The prototype's tour says 52 lessons; the real number is 49.** Always derive counts from the content pack.
- **Lesson 1.3 in the prototype shows "2 / 4".** It's lesson 3 of 4.
- **iOS 26 minimum** excludes iPhone XS and XR. That's accepted (ADR 011).

## Key references
PRD: `docs/04-product-requirements-doc.md` · Design System: `docs/03-design-system.md` · UI Kit: `docs/11-ui-kit-component-library.md` · Content Spec: `docs/09-content-spec.md` · QA Plan: `docs/13-qa-and-testing-plan.md` · Architecture: `ARCHITECTURE.md` · Agents: `AGENTS.md`
