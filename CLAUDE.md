# CLAUDE.md · Usool

Usool ("roots") is a free, ad-free, offline-first mobile app (Expo, iOS + Android) that gives new Muslims a structured path through the basics of Islam: 7 stages, 49 lessons in the order of *Being Muslim: A Practical Guide*, with a wudu guide, prayer walkthrough, prayer times, qiblah compass and zakah calculator built in, and the four Sunni schools shown wherever they differ. It is built as **Sadaqah on behalf of the Rehman family**. Treat the work, and the people it's for, with that in mind.

## Read first (in this order)
1. This file
2. `ARCHITECTURE-ESSENTIALS.md` (one page)
3. Your section in `AGENTS.md`, and the task packet you were given
4. The doc sections the packet names (`docs/01`…`docs/13`)
5. The prototype frame(s) named in the packet (`prototype/project/*.dc.html`, exported from the Claude Design canvas)

## Commands
```bash
pnpm install
pnpm dev                 # Expo dev client (apps/mobile)
pnpm storybook           # component library (RN); pnpm storybook:web for the web build
pnpm test                # all unit + component tests (Jest)
pnpm test:domain         # pure logic only, fast
pnpm content:extract     # one-off: prototype dc.html → content/ (don't rerun without asking)
pnpm content:build       # validate content/ and emit the hashed content pack
pnpm content:check       # validation only (counts, links, Arabic integrity, style lint, reviews)
pnpm lint && pnpm typecheck
pnpm e2e                 # Maestro flows (needs an emulator or simulator)
pnpm supabase:start      # local Supabase + mock islamicapi
pnpm supabase:test       # Edge Function tests
```
If a command here doesn't exist yet, the release-devops agent creates it; don't invent alternatives.

## Repo map
`apps/mobile` (routes in `app/`, features in `src/features`, device APIs in `src/platform`, SQLite in `src/db`, strings in `src/i18n`) · `packages/design-tokens`, `ui`, `domain`, `content`, `api-client` · `content/` (YAML + Markdown source of all lesson text) · `supabase/` · `tools/` · `docs/` · `e2e/`.
Imports go one way: `app → features → ui | domain | api-client | db | platform → design-tokens`.

## Rules

### 1. Religious content is sacred data
- **Never** type, retype, "fix" or reformat Arabic text, Quran verses, duʿaʾs, hadith references or rulings by hand. Quran Arabic comes only from the pinned Uthmani snapshot (quranenc.com). Duʿaʾ text comes from the reviewed content.
- **Never** invent a ruling, hadith, reference, scholar or school position. If content is missing, leave a `TODO(content)` and tell the orchestrator.
- Rulings are always attributed: "in the Maliki school". Where schools differ, show all four (`schoolDiff` block) and end with the standard footer.
- Any change under `content/` that touches meaning needs the **content gate**: content-integrity prepares, the human scholar approves, the ReviewRecord is updated. CI blocks merges with stale ReviewRecords.
- Lesson text lives in `content/`, never in components.

### 2. Privacy
- No accounts in the MVP. No user identifiers anywhere.
- Precise location never leaves the device. Round to 2 decimal places before any network call.
- Analytics are opt-in, typed, and never contain free text, coordinates, intention text, reflection notes or quiz answers.
- Religious affiliation is sensitive personal data. When unsure, collect nothing and ask security-privacy.

### 3. Secrets
- The islamicapi.com key exists only in Supabase secrets and Edge Functions. Never in the app, never in a test fixture, never in a log. CI scans the bundle.

### 4. Design
- Values come from `packages/design-tokens` only (lint enforces: no raw hex, no font size under 12).
- Build screens from `packages/ui` components that have stories and tests. No one-off styled views.
- Match the prototype. Every intentional difference is listed in PRD §9; anything else is a bug.
- Green buttons and small green text use `#007A00`, small gold text `#7A6635` (contrast).

### 5. Accessibility is part of done
44 pt targets · labels on every icon button · 200% text without overlap · Reduce Motion respected · Arabic blocks tagged `ar` with right-to-left direction · colour never the only signal.

### 6. Copy
Plain, warm, second person. "God" in English copy; ﷺ after "the Prophet". Gloss Arabic terms on first use. No guilt, no streak-loss language, no "you missed". **No em dashes** in any UI copy or content (the content linter rejects them). All UI strings go through `src/i18n/en.json`.

### 7. Product guardrails
No ads. No paywall. No streaks that can be lost. No notifications the user didn't opt into. No in-app chat with strangers. The Opening dedication shows on every launch; don't remove or shorten it.

## How to work
- Use the skills named in your task packet (agent-skills plugin). Default flow: tests first (**test-driven-development**), thinnest slice (**incremental-implementation**), one logical change per commit (**git-workflow-and-versioning**).
- Domain logic is pure TypeScript with injected `now`; test it with fixed dates (fixtures: Toronto, 29 Nov 2026).
- Before using any library API, check its official docs for the pinned version (**source-driven-development**). Don't add a dependency without an ADR line from the architect.
- Stay inside your owned paths (AGENTS.md §3.5).
- Don't weaken a test, skip a test, lower a threshold in `CONSTRAINTS.md`, or add `@ts-ignore` / `eslint-disable` to get to green. Fix the cause or report it.
- Finish with the report format in AGENTS.md §3.3.

## Definition of done
Acceptance criteria met with evidence · tests written first and passing · lint and types clean · gates approved (content, privacy, fidelity, accessibility as applicable) · UI Kit tracker and docs updated in the same PR · code-reviewer approved.

## Known gotchas
- **iOS allows 64 pending local notifications.** We schedule 12 days × 5 prayers = 60. Don't add more without changing the window.
- **Hanafi ʿAsr** is later (twice the shadow length). Hanafi users see Hanafi ʿAsr as the main time; everyone else sees the standard time with the Hanafi time in the description. Fetch both (`school=1` and `school=2`).
- **Prayer ticks and the dhikr counter reset at local midnight,** not at Maghrib. The Hijri date shown is the one the API returns for the civil date (matches the prototype).
- **After ʿIshaʾ, "next prayer" is tomorrow's Fajr.** Test the 23:59 → 00:00 boundary and DST changes (Toronto: second Sunday of March, first Sunday of November).
- **High latitudes** (northern Canada) can make Fajr/ʿIshaʾ undefined in summer; use the method's high-latitude rule and test it.
- **Compass:** prefer `trueHeading`; correct for screen orientation; the dial must rotate the short way round.
- **Arabic in RN `Text`:** set `writingDirection: 'rtl'` on the Arabic element only, not the screen; test line breaking at 200% text.
- **The prototype's tour says 52 lessons; the real number is 49.** Always derive counts from the content pack.
- **Lesson 1.3 in the prototype shows "2 / 4".** It's lesson 3 of 4.

## Key references
PRD: `docs/04-product-requirements-doc.md` · Design System: `docs/03-design-system.md` · UI Kit: `docs/11-ui-kit-component-library.md` · Content Spec: `docs/09-content-spec.md` · QA Plan: `docs/13-qa-and-testing-plan.md` · Architecture: `ARCHITECTURE.md` · Agents: `AGENTS.md`
