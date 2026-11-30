# Backlog · Usool build (G0 to G4)

**Owner:** orchestrator · **Status:** v1.0 · **Created:** 30 Nov 2026 · **Updated by:** docs-keeper after every merge
**Reads with:** AGENTS.md §3 (packet, report, gates, paths), docs/02 Roadmap §4, docs/04 PRD, docs/13 QA Plan, BUILD-PROMPT.md §3 (phase goals)

Every task below is one task packet (AGENTS.md §3.2), sized at 1 day or less. The orchestrator dispatches it by expanding the shorthand in §0 into a full packet. Nothing here overrides CLAUDE.md, AGENTS.md or the PRD; if a task and a doc disagree, the doc wins and the task is fixed.

---

## 0. How to read a task

### 0.1 Shorthand used in packets

| Shorthand | Expands to |
|---|---|
| **BASE** | Context to read: `CLAUDE.md`, `ARCHITECTURE-ESSENTIALS.md`, your own section of `AGENTS.md`, AGENTS.md §3.2 to §3.5 and §6 |
| **Reviewer** `code-reviewer` | Always. Extra reviewers after `+`: `+sec` security-privacy (privacy gate), `+arch` architect (dependency, boundary or contract change), `+doubt` fresh-context code-reviewer doubt review, `+fid` design-system fidelity gate, `+a11y` accessibility gate, `+ci` content-integrity |
| **Gate** | One of `none`, `content`, `privacy`, `founder` (AGENTS.md §3.4). Fidelity and accessibility gates are shown under Reviewer |
| **frontend-ui-engineering[a11y]** | The skill `frontend-ui-engineering` plus its `references/accessibility-checklist.md`. Used wherever AGENTS.md names `accessibility-engineering`, which is not in the installed agent-skills pack (see HUMAN-PENDING H-17) |
| **Paths** | `write:` = owned paths for this task (AGENTS.md §3.5, or a one-time grant marked **grant**). Everything else is read-only |
| **Done when** (default) | PR open from `agent/<agent-id>/<task-id>`, CI green, every listed reviewer approved, docs/11 tracker or docs updated in the same PR, report (AGENTS.md §3.3) posted. Only listed when it differs |
| **Est** | Agent-days. Nothing over 1 |

### 0.2 Rules that apply to every task
- Tests first (test-driven-development), thinnest slice (incremental-implementation), one logical change per commit (git-workflow-and-versioning).
- No skipped or focused tests, no new `@ts-ignore`, `eslint-disable` or `any`, no lowered thresholds. After `g0-complete`, nobody edits `tools/verify/**` or `CONSTRAINTS.md`.
- No Arabic, Quran text, duʿaʾ, hadith reference or ruling is typed, retyped or "fixed" by anyone except content-writer, and every such change passes content-integrity and the content gate. ReviewRecords stay `pending`.
- No secrets read or printed. The islamicapi.com key exists only in Supabase secrets.
- At most 6 builders run at once, each in its own worktree.

### 0.3 Status legend
⬜ not started · 🟡 in progress · 🔵 PR open · ✅ merged · ⛔ blocked (reason in the row)

### 0.4 Target windows (Roadmap §4)
| Phase | Window | Goal | Tasks |
|---|---|---|---|
| G0 Foundations | 1 to 14 Dec 2026 | `GATE G0: PASS`, tag `g0-complete` | 34 |
| G1 Engine | 15 to 23 Dec 2026 | `GATE G1: PASS` | 42 |
| G2 Components | 24 Dec 2026 to 2 Jan 2027 | `GATE G2: PASS` | 33 |
| G3 Screens | 3 to 14 Jan 2027 | `GATE G3: PASS` | 38 |
| G4 Hardening | 15 to 22 Jan 2027 | `GATE G4: PASS`, LAUNCH-READINESS.md | 20 |

Closed beta starts 5 Jan 2027 (Roadmap §4), in the middle of G3. G3-37 produces a TestFlight beta build from whatever is merged by then; see HUMAN-PENDING H-09 and H-10.

---

## G0 · Foundations

**Exit criteria (the checks `pnpm verify:g0` prints, one `CHECK <name>` line each):**

| Check | Passes when |
|---|---|
| `layout` | Every directory in ARCHITECTURE.md §3 exists with a package.json where one is expected |
| `install` | `pnpm install --frozen-lockfile` succeeds |
| `typecheck` / `lint` / `test` | Each exits 0 across the workspace |
| `ios-build` | Expo dev build compiles and launches on the iOS simulator (success line captured). The MVP is iOS only (H-01, 30 Nov 2026), so there is no Android check |
| `storybook` | Storybook web build succeeds and lists the 10 primitives |
| `supabase-local` | `pnpm supabase:start` is up and the mock islamicapi health endpoint returns 200 |
| `ci-workflow` | `.github/workflows/ci.yml` has jobs for typecheck, lint, test, content build, gitleaks |
| `lint-rules` | Fixture files prove each custom rule fires: raw hex, font size under 12, inline UI string, boundary violation, `console.log` |
| `gitleaks` | Clean on the repo |
| `tokens-exact` | `packages/design-tokens` deep-equals the token block parsed from docs/03 §9 |
| `primitives` | Text, ArabicText, Button, IconButton, Card, Tag, ProgressBar, TabBar, ScreenHeader, LessonHeader each have component, stories and passing tests |
| `content-zod` | Every file under `content/` validates against the Zod schema |
| `content-extracted` | 47 lessons, 58 words (16/25/17), 99 Names, 3 tour profiles × 8 stops, prototype check-in, Schools compared parts 1 and 2, 4 imams present |
| `ct-11-parity` | CT-11 passes for all 47 extracted lessons |
| `constraints` | `CONSTRAINTS.md` contains every row of docs/13 §2 |
| `verify-scripts` | `verify:g1` to `verify:g4` exist and run to completion (they print FAIL now) |
| `adrs` | `docs/adr/001` to `010` exist with status Accepted |
| `human-pending` | `docs/HUMAN-PENDING.md` exists and was updated in this phase |

**Critical path:** G0-01 → G0-04 → G0-08 → G0-10 → G0-11 → G0-13 · G0-01 → G0-15 → G0-16 → G0-17 → G0-21 · G0-26 → G0-28.

### Repo and tooling

#### G0-01 · Scaffold the pnpm + Turborepo monorepo ⬜
- **Owner** release-devops · **Reviewer** code-reviewer +arch · **Gate** none · **Depends** H-02 (toolchain) · **Est** 1d
- **Skills** ci-cd-and-automation, git-workflow-and-versioning, source-driven-development
- **Context** BASE · ARCHITECTURE.md §3, §8 · CLAUDE.md "Commands" and "Repo map"
- **Prototype** none
- **Inputs** none
- **Deliverable** root `package.json`, `pnpm-workspace.yaml`, `turbo.json`, `tsconfig.base.json` (strict), `.gitignore` (includes `.env*`), `.nvmrc`, `.editorconfig`; empty workspaces `apps/mobile`, `apps/storybook`, `packages/{design-tokens,ui,domain,content,api-client}`, `tools/`, `e2e/`, `supabase/`
- **Acceptance criteria**
  - [ ] Fresh clone: `pnpm install` then `pnpm typecheck && pnpm lint && pnpm test` exit 0 through Turborepo
  - [ ] Every command in CLAUDE.md "Commands" exists as a root script; not-yet-built ones print `not implemented: <task-id>` and exit 1
  - [ ] Layout matches ARCHITECTURE.md §3 exactly
- **Tests** CI smoke (install + typecheck)
- **Out of scope** Expo app, lint rules, CI workflow, Storybook
- **Paths** write: root config files, `*/package.json` of new workspaces

#### G0-02 · Pin the stack for the chosen Expo SDK ⬜
- **Owner** architect · **Reviewer** code-reviewer +sec · **Gate** none · **Depends** G0-01 · **Est** 0.5d
- **Skills** source-driven-development, documentation-and-adrs, api-and-interface-design
- **Context** BASE · PRD §3 (tech stack) · ARCHITECTURE.md §1, §3
- **Prototype** none
- **Inputs** current Expo SDK release notes and the versions each library's docs recommend for it
- **Deliverable** `docs/adr/versions.md`: exact version for every dependency in PRD §3 (Expo SDK, React Native, Expo Router, expo-sqlite, Drizzle, TanStack Query, Zustand, FlashList, expo-location, expo-notifications, expo-haptics, expo-keep-awake, expo-localization, adhan, Zod, Storybook RN + web, Jest, RNTL, Maestro, Playwright, Sentry RN, PostHog RN, Supabase CLI), each with the doc URL that recommends it; minimum iOS version the SDK supports vs PRD §2
- **Acceptance criteria**
  - [ ] Every version has a source link; no `^` or `~` ranges
  - [ ] Any conflict with PRD §2 (iOS 16+) is written up as an open question in HUMAN-PENDING
  - [ ] No dependency is chosen in a way that rules out Android later (the code stays Expo cross-platform; only the gates are iOS only)
- **Tests** none (document)
- **Out of scope** installing anything
- **Paths** write: `docs/adr/**`

#### G0-03 · Write ADRs 001 to 010 ⬜
- **Owner** architect · **Reviewer** code-reviewer · **Gate** none · **Depends** G0-02 · **Est** 1d
- **Skills** documentation-and-adrs, source-driven-development, doubt-driven-development
- **Context** BASE · ARCHITECTURE.md §11 (list), §1 to §10 · Roadmap §7
- **Prototype** none
- **Inputs** `docs/adr/versions.md`
- **Deliverable** `docs/adr/001-expo-react-native.md` … `010-design-tokens-only.md` (template from documentation-and-adrs), `docs/adr/README.md` index
- **Acceptance criteria**
  - [ ] One ADR per row of ARCHITECTURE.md §11, status Accepted, dated 29 Nov 2026, context/decision/consequences/alternatives filled
  - [ ] Index lists all ten with one-line summaries
- **Tests** none (document)
- **Out of scope** new decisions not in ARCHITECTURE.md §11
- **Paths** write: `docs/adr/**`

#### G0-04 · Expo app skeleton that boots on simulators ⬜
- **Owner** release-devops · **Reviewer** code-reviewer +arch · **Gate** none · **Depends** G0-01, G0-02 · **Est** 1d
- **Skills** ci-cd-and-automation, source-driven-development, git-workflow-and-versioning
- **Context** BASE · ARCHITECTURE.md §3, §4.1, §4.4 · PRD §3, §4.1
- **Prototype** none
- **Inputs** pinned versions
- **Deliverable** `apps/mobile` with Expo Router, typed routes enabled, one placeholder route per tab group (no screens), `src/i18n/en.json` with a single key, `app.config.ts` (scheme `usool`, portrait only, iOS location/motion purpose strings left as TODO keys for G3), dev client config; `pnpm dev` works
- **Acceptance criteria**
  - [ ] `npx expo run:ios` builds and launches on the iOS simulator; success line captured in the PR
  - [ ] No background location entitlement or permission in the generated config
- **Tests** a render test of the root layout (Jest + RNTL)
- **Out of scope** fonts, tokens, real screens, EAS
- **Paths** write: `apps/mobile/**` (**grant** until G3; screens owners take over `app/` and `src/features/` after)

#### G0-05 · ESLint base config and module boundaries ⬜
- **Owner** architect · **Reviewer** code-reviewer · **Gate** none · **Depends** G0-01 · **Est** 0.5d
- **Skills** api-and-interface-design, documentation-and-adrs
- **Context** BASE · ARCHITECTURE.md §3 dependency rule, §4.1
- **Prototype** none
- **Inputs** none
- **Deliverable** `packages/eslint-config` (**grant**, root config) with eslint-plugin-boundaries encoding `app → features → ui | domain | api-client | db | platform → design-tokens`; `domain` may not import React, React Native or Expo; `ui` may not import features, db or api-client; screens may not import db; `no-console`
- **Acceptance criteria**
  - [ ] A fixture file for each forbidden import fails lint; allowed imports pass
  - [ ] Config consumed by every workspace
- **Tests** lint fixture tests under `packages/eslint-config/__fixtures__`
- **Out of scope** design and i18n rules (G0-06, G0-07)
- **Paths** write: `packages/eslint-config/**`, root `.eslintrc*`

#### G0-06 · Design lint rules: no raw hex, no font size under 12 ⬜
- **Owner** design-system · **Reviewer** code-reviewer · **Gate** none · **Depends** G0-05 · **Est** 0.5d
- **Skills** constraint-driven-development, frontend-ui-engineering[a11y]
- **Context** BASE · docs/03 §2, §3.2, §9 · CLAUDE.md §4
- **Prototype** none
- **Inputs** eslint config package
- **Deliverable** custom rules `usool/no-raw-hex` (any hex outside `packages/design-tokens`) and `usool/min-font-size` (literal or token font sizes under 12) in `packages/eslint-config/rules`
- **Acceptance criteria**
  - [ ] Fixtures: `#007A00` in `packages/ui` fails; same in `packages/design-tokens` passes; `fontSize: 11` fails; `fontSize: 12` passes
- **Tests** rule unit tests (RuleTester)
- **Out of scope** contrast tests (G0-10)
- **Paths** write: `packages/eslint-config/rules/**` (**grant**)

#### G0-07 · i18n lint rule and string loader ⬜
- **Owner** release-devops · **Reviewer** code-reviewer · **Gate** none · **Depends** G0-05, G0-04 · **Est** 0.5d
- **Skills** ci-cd-and-automation, constraint-driven-development
- **Context** BASE · PRD §8 (i18n) · CLAUDE.md §6 · docs/09 §7 (key names)
- **Prototype** none
- **Inputs** eslint config package
- **Deliverable** rule `usool/no-inline-ui-strings` (string literals as JSX children or `accessibilityLabel`/`title`/`placeholder` props outside tests and stories); typed `t()` helper in `apps/mobile/src/i18n` with key autocompletion from `en.json`
- **Acceptance criteria**
  - [ ] `<Text>Hello</Text>` in a feature fails; `<Text>{t('opening.begin')}</Text>` passes
  - [ ] Unknown key is a type error
- **Tests** RuleTester + a type test
- **Out of scope** writing the copy (G1-29)
- **Paths** write: `packages/eslint-config/rules/**` (**grant**), `apps/mobile/src/i18n/**`

#### G0-08 · Storybook: on-device and web build ⬜
- **Owner** release-devops · **Reviewer** code-reviewer +arch · **Gate** none · **Depends** G0-04 · **Est** 1d
- **Skills** ci-cd-and-automation, source-driven-development
- **Context** BASE · docs/11 §1, §4 · docs/13 §4.9
- **Prototype** none
- **Inputs** pinned Storybook versions
- **Deliverable** `apps/storybook` (RN on device + web build via react-native-web) loading stories from `packages/ui/**/*.stories.tsx`; scripts `pnpm storybook`, `pnpm storybook:web`, `pnpm storybook:build`
- **Acceptance criteria**
  - [ ] `pnpm storybook:build` produces a static site with a sample story
  - [ ] On-device Storybook opens in the iOS simulator
- **Tests** build in CI
- **Out of scope** visual regression and axe (G2-01, G2-02)
- **Paths** write: `apps/storybook/**`, root scripts

#### G0-09 · CI workflow ⬜
- **Owner** release-devops · **Reviewer** code-reviewer +sec · **Gate** privacy · **Depends** G0-05, G0-06, G0-07 · **Est** 1d
- **Skills** ci-cd-and-automation, security-and-hardening, git-workflow-and-versioning
- **Context** BASE · ARCHITECTURE.md §7, §8 · docs/13 §2, §4.1 (ST-1 to ST-4)
- **Prototype** none
- **Inputs** lint config, scripts
- **Deliverable** `.github/workflows/ci.yml`: install (cached) → typecheck → lint → unit tests → `pnpm content:build` → gitleaks on the diff and on the built JS bundle (patterns for the islamicapi key and `api_key=`) → `pnpm audit`; `.gitleaks.toml`; branch protection notes for Josh in the PR
- **Acceptance criteria**
  - [ ] A planted fake key in a fixture branch makes gitleaks fail; removing it passes
  - [ ] Each job fails the run on error; no `continue-on-error`
  - [ ] Runs on every PR to `12secondcars/usool`; the same steps also run locally via `pnpm ci:local`
- **Tests** workflow runs green on the PR
- **Out of scope** Storybook visual jobs, Maestro, bundle size (added by G2-01, G3-29, G4-05)
- **Paths** write: `.github/**`, `.gitleaks.toml`, root scripts

#### G0-10 · Design tokens package ⬜
- **Owner** design-system · **Reviewer** code-reviewer +a11y · **Gate** none · **Depends** G0-01 · **Est** 0.5d
- **Skills** frontend-ui-engineering[a11y], constraint-driven-development
- **Context** BASE · docs/03 §2 to §4, §9, §10
- **Prototype** palette note on the canvas (`prototype/canvas.json` → notes.palette)
- **Inputs** none
- **Deliverable** `packages/design-tokens/src/tokens.ts` exactly as docs/03 §9 (with `border.subtle` = `#E7E5DE`), type scale from §3.2, a test that parses the §9 code block from the doc and deep-equals the export, and a contrast table test for every text/background pairing used in docs/03
- **Acceptance criteria**
  - [ ] Token test passes against the doc, so any drift between doc and code fails CI
  - [ ] Contrast table in the PR: every small-text pairing ≥ 4.5:1, large text ≥ 3:1
- **Tests** unit (tokens, contrast)
- **Out of scope** fonts (G0-11), dark mode
- **Paths** write: `packages/design-tokens/**`

#### G0-11 · Fonts, Text and ArabicText ⬜
- **Owner** design-system · **Reviewer** code-reviewer +fid +a11y · **Gate** none · **Depends** G0-10, G0-08 · **Est** 1d
- **Skills** frontend-ui-engineering[a11y], test-driven-development, constraint-driven-development
- **Context** BASE · docs/03 §3 · docs/11 §3.1, §4 · CLAUDE.md "Known gotchas" (Arabic in RN Text)
- **Prototype** Splash (00), Main (01), Prayer (08), Belief1 (2.1)
- **Inputs** tokens; Plus Jakarta Sans and Amiri font files (OFL) with licences
- **Deliverable** font loading in `apps/mobile`; `packages/ui/src/primitives/{Text,ArabicText}` with `.tsx`, `.stories.tsx`, `.test.tsx`; docs/11 rows updated
- **Acceptance criteria**
  - [ ] Text supports every variant in docs/11 §3.1 and refuses sizes under 12
  - [ ] ArabicText sets `writingDirection: 'rtl'` on itself only and `accessibilityLanguage="ar"`; `hidden` variant renders nothing visible but keeps the reveal slot
  - [ ] Stories at 100% and 200% text show no truncation
- **Tests** component (render each variant, a11y props, 200% layout snapshot)
- **Out of scope** PhraseBlock and QuranBlock (G2)
- **Paths** write: `packages/ui/src/primitives/{Text,ArabicText}/**` (**grant**), `apps/mobile/assets/fonts/**` (**grant**), docs/11 rows

#### G0-12 · Button, Card and Tag ⬜
- **Owner** design-system · **Reviewer** code-reviewer +fid +a11y · **Gate** none · **Depends** G0-11 · **Est** 1d
- **Skills** frontend-ui-engineering[a11y], test-driven-development, incremental-implementation
- **Context** BASE · docs/03 §2, §4, §6 · docs/11 §3.1, §4
- **Prototype** Lesson (04), Quiz (05), Splash (00), Home (02), Path (03), Wudu (06)
- **Inputs** Text, tokens
- **Deliverable** `packages/ui/src/primitives/{Button,Card,Tag}` with stories and tests; docs/11 rows
- **Acceptance criteria**
  - [ ] Button variants primary (green pill 56, `#007A00`), secondary, on-dark, ghost link; pressed opacity 0.82; disabled; 44 pt minimum hit area
  - [ ] Card variants default, feature, tint-gold, tint-green, outlined-gold
  - [ ] Tag variants essential, recommended, school ×5, neutral; text always present
- **Tests** component (variants, press, disabled, a11y role/label/state)
- **Out of scope** other primitives
- **Paths** write: `packages/ui/src/primitives/{Button,Card,Tag}/**` (**grant**), docs/11 rows

#### G0-13 · IconButton and ProgressBar ⬜
- **Owner** ui-builder-a · **Reviewer** code-reviewer +fid +a11y · **Gate** none · **Depends** G0-11 · **Est** 0.5d
- **Skills** frontend-ui-engineering[a11y], test-driven-development, incremental-implementation, git-workflow-and-versioning
- **Context** BASE · docs/11 §3.1, §4
- **Prototype** Home (02) header, Lesson (04) back button, Path (03)
- **Inputs** Text, tokens
- **Deliverable** `packages/ui/src/primitives/{IconButton,ProgressBar}` with stories and tests; docs/11 rows
- **Acceptance criteria**
  - [ ] IconButton requires `accessibilityLabel` at the type level (missing label is a type error)
  - [ ] ProgressBar green and gold, heights 5 and 6, announces "27 percent"
- **Tests** component + type test
- **Out of scope** icon set beyond what these two need
- **Paths** write: `packages/ui/src/primitives/{IconButton,ProgressBar}/**`, docs/11 rows

#### G0-14 · TabBar, ScreenHeader and LessonHeader ⬜
- **Owner** ui-builder-a · **Reviewer** code-reviewer +fid +a11y · **Gate** none · **Depends** G0-12, G0-13 · **Est** 1d
- **Skills** frontend-ui-engineering[a11y], test-driven-development, incremental-implementation, git-workflow-and-versioning
- **Context** BASE · docs/11 §3.2 · PRD §4.1, §6.3, §6.5
- **Prototype** Home (02), Path (03), Times (07), Words (09), Heart (10), Lesson (04)
- **Inputs** primitives
- **Deliverable** `packages/ui/src/navigation/{TabBar,ScreenHeader,LessonHeader}` with stories and tests; docs/11 rows
- **Acceptance criteria**
  - [ ] TabBar: 5 tabs with icon + label, active `green.700` weight 700, 78 pt + safe area, tab role and selected state
  - [ ] ScreenHeader: greeting line + title + up to 3 right IconButtons
  - [ ] LessonHeader: kicker, title, meta; all text from props
- **Tests** component
- **Out of scope** LessonTopBar (G2-10)
- **Paths** write: `packages/ui/src/navigation/{TabBar,ScreenHeader,LessonHeader}/**`, docs/11 rows

### Content pipeline

#### G0-15 · Content schema v1 ⬜
- **Owner** content-pipeline (with architect) · **Reviewer** code-reviewer +arch +ci · **Gate** none · **Depends** G0-01 · **Est** 1d
- **Skills** api-and-interface-design, source-driven-development, test-driven-development
- **Context** BASE · PRD §5.1 · docs/09 §2, §6.3 · ARCHITECTURE.md §5.4, §6
- **Prototype** none
- **Inputs** none
- **Deliverable** `packages/content/schema.ts` (Zod) for Stage, Lesson, every Block type, Step, Word, DivineName, CheckIn, TourProfile, ReviewRecord (with `lessonId`, `contentHash`, `reviewedBy`, `reviewedAt`, `sources`, `schoolsCovered`, `notes`, and status `pending | signed`), SchoolsCompared, Imam, Manifest; exported TS types; field rules from docs/09 §2.2 as refinements
- **Acceptance criteria**
  - [ ] Types match PRD §5.1 field for field; additions are listed in the PR and approved by architect
  - [ ] A ReviewRecord cannot be `signed` without a non-empty `reviewedBy` and `reviewedAt`
- **Tests** unit (valid and invalid fixtures for each type)
- **Out of scope** loaders, validators beyond Zod
- **Paths** write: `packages/content/**`

#### G0-16 · Extractor core on three sample lessons ⬜
- **Owner** content-pipeline · **Reviewer** code-reviewer +ci · **Gate** none · **Depends** G0-15 · **Est** 1d
- **Skills** source-driven-development, test-driven-development, incremental-implementation
- **Context** BASE · ARCHITECTURE.md §6.2 · docs/09 §0, §2.1 · PRD §5.1
- **Prototype** Lesson (1.3), Wudu (3.3), Belief1 (2.1); `prototype/*.dc.html` (the docs say `prototype/project/`; the real path is `prototype/`, G0-34 fixes the docs)
- **Inputs** prototype HTML, schema
- **Deliverable** `tools/extract-prototype` (Node, TS): strips `<script>`/`<svg>`, walks the DOM in order, maps step cards → `steps`, `lang="ar"` + transliteration + English → `phrase`/`quran`, four-schools blocks → `schoolDiff`, Key points, Words from this lesson, Reflect; writes Markdown + front matter per docs/09 §2.1; writes `tools/extract-prototype/report.md` of unmapped residue
- **Acceptance criteria**
  - [ ] The three sample lessons validate against the schema
  - [ ] Every character of Arabic in the source appears unchanged (byte-equal) in the output
  - [ ] Nothing is reworded; the residue report lists anything not mapped
- **Tests** unit per mapper; golden-file test for the three lessons
- **Out of scope** the other 44 lessons
- **Paths** write: `tools/extract-prototype/**`, `content/lessons/{1.3,2.1,3.3}*`

#### G0-17 · Extract all 47 prototype lessons ⬜
- **Owner** content-pipeline · **Reviewer** code-reviewer +ci · **Gate** content (extraction only; ReviewRecords stay pending) · **Depends** G0-16 · **Est** 1d
- **Skills** source-driven-development, incremental-implementation, test-driven-development
- **Context** BASE · docs/09 §1.1 (ids, titles, templates, minutes), §2 · PRD §5.1
- **Prototype** the 47 lesson frames listed in docs/09 §1.1 (Lesson, Schools, Belief1–8, Worship1/2/4/8/10–13, Wudu, Prayer, PrayerMore, Times, Zakat, Heart1–5, Prophet1–4, Quran1–3, Year1–4, Life1–8)
- **Inputs** extractor core
- **Deliverable** `content/lessons/<id>-<slug>.md` for 47 lessons; `content/stages.yaml` (7 stages, verbatim "about" lines, dim labels, ordered lesson ids incl. 1.1 and 1.2); residue resolved by hand **without changing wording**; `pnpm content:extract` script (one-off, documented as "don't rerun without asking")
- **Acceptance criteria**
  - [ ] 47 lesson files validate; ids, titles, templates and `essential` flags match docs/09 §1.1 and the Path frame data
  - [ ] Residue report is empty or every remaining item is explained
  - [ ] No wording differs from the prototype (proved by G0-21)
- **Tests** content validation in CI
- **Out of scope** lessons 1.1 and 1.2 (G1-26), check-ins (G1-27)
- **Paths** write: `content/lessons/**`, `content/stages.yaml`, `tools/extract-prototype/**`

#### G0-18 · Extract Words, 99 Names and the Heart page ⬜
- **Owner** content-pipeline · **Reviewer** code-reviewer +ci · **Gate** content (extraction only) · **Depends** G0-16 · **Est** 1d
- **Skills** source-driven-development, test-driven-development
- **Context** BASE · docs/09 §1.2 · PRD §5.1 (Word, DivineName), §6.14, §6.15
- **Prototype** Words (09), Names (09b), NamesMore (09c), Heart (10)
- **Inputs** extractor core
- **Deliverable** `content/words.yaml` (58: 16 iman, 25 islam, 17 ihsan, prototype order), `content/names.yaml` (99, numbered, prototype order), `content/heart.yaml` (4 states, 7 vices with remedies, 7 virtues)
- **Acceptance criteria**
  - [ ] Counts exact; Arabic byte-equal to source; order matches the frames
  - [ ] Word ids stable and slugged (used by deep links `/words/[setId]#[wordId]`)
- **Tests** count and order tests
- **Out of scope** flashcards
- **Paths** write: `content/{words,names,heart}.yaml`, `tools/extract-prototype/**`

#### G0-19 · Extract tour, check-in, Schools compared, imams and snapshots ⬜
- **Owner** content-pipeline · **Reviewer** code-reviewer +ci · **Gate** content (extraction only) · **Depends** G0-16 · **Est** 1d
- **Skills** source-driven-development, test-driven-development
- **Context** BASE · ARCHITECTURE.md §6.2 step 3 · docs/09 §1.2, §7.3 · PRD §6.2, §6.13
- **Prototype** TourBody (`PROFILES`, `S`), Quiz (05), SchoolsCompare (13), SchoolsCompare2 (13b) `DATA`, Schools (1.4) imams, Home (02) and Times (07) snapshot values, Splash (00), Main (01), Circle (11), Qibla
- **Inputs** extractor core
- **Deliverable** `content/tour.yaml` (3 profiles × 8 stops, verbatim; the "52 lessons" string kept as extracted and flagged for G1-29), `content/checkins/prototype-1.3.yaml` (the prototype's 3 questions, reference only), `content/schools-compared.yaml` (parts 1 and 2), `content/imams.yaml`, `packages/domain/__fixtures__/toronto-2026-11-29.json` (times, Hijri, avoid windows, fasting, nisab, qiblah from the prototype)
- **Acceptance criteria**
  - [ ] Data read from the scripts as JSON, not re-typed
  - [ ] Toronto fixture equals PRD §6.10, §6.11, §6.12 values (Fajr 6:04 … ʿIshaʾ 6:08, Hanafi ʿAsr 3:01, sunrise 7:29, 54.6°, 10,496 km, gold 14,223.36, silver 1,192.01)
- **Tests** schema validation + fixture value test
- **Out of scope** the 12 Essential check-ins (G1-27)
- **Paths** write: `content/{tour,schools-compared,imams}.yaml`, `content/checkins/prototype-1.3.yaml`, `packages/domain/__fixtures__/**` (**grant**), `tools/extract-prototype/**`

#### G0-20 · Content validators (CT-1 to CT-8, CT-10) ⬜
- **Owner** content-pipeline · **Reviewer** code-reviewer +ci · **Gate** none · **Depends** G0-15 · **Est** 1d
- **Skills** test-driven-development, api-and-interface-design
- **Context** BASE · docs/13 §4.2 · docs/09 §2.2, §3 · ARCHITECTURE.md §5.4
- **Prototype** none
- **Inputs** schema
- **Deliverable** `packages/content/validate/*` and `pnpm content:check`: CT-1 schema, CT-2 counts, CT-3 links, CT-5 phrase completeness, CT-6 schoolDiff covers four schools once, CT-7 followsSchool + footer, CT-8 style lint (em dash, "the Prophet" + ﷺ, placeholders, simplified transliteration allowed only on Word entries), CT-10 check-in answers; CT-4 and CT-9 as stubs that report "not yet implemented"
- **Acceptance criteria**
  - [ ] Each test has a failing fixture and a passing fixture
  - [ ] Output names the case ID, file and line for every failure
  - [ ] CT-2 is configurable so verify:g0 checks extraction counts (47) and verify:g1 checks final counts (49)
- **Tests** unit per validator
- **Out of scope** CT-4 (G1-25), CT-9 (G1-30), CT-11 (G0-21), CT-12 (G0-22)
- **Paths** write: `packages/content/**`

#### G0-21 · Plain-text renderer and CT-11 parity ⬜
- **Owner** content-pipeline · **Reviewer** code-reviewer +ci · **Gate** none · **Depends** G0-17, G0-20 · **Est** 1d
- **Skills** test-driven-development, source-driven-development
- **Context** BASE · docs/13 §4.2 (CT-11) · ARCHITECTURE.md §6.2 step 5
- **Prototype** `prototype/txt/*.txt` for the 47 lessons
- **Inputs** extracted lessons
- **Deliverable** `packages/content/render/plainText.ts` (Lesson → text in block order), CT-11 test comparing it to the prototype text with whitespace normalised; template chrome the app derives from data (top bar position, kicker) excluded and listed; `content/parity-allowlist.yaml` (empty, each future entry needs a ReviewRecord)
- **Acceptance criteria**
  - [ ] CT-11 passes for all 47 lessons with an empty allowlist
  - [ ] Excluded chrome is listed in the test with the reason (PRD §6.5 derives it)
- **Tests** CT-11
- **Out of scope** the RN renderer (G1-36)
- **Paths** write: `packages/content/**`, `content/parity-allowlist.yaml`

#### G0-22 · build-content: hashed pack and manifest (CT-12) ⬜
- **Owner** content-pipeline · **Reviewer** code-reviewer +doubt · **Gate** none · **Depends** G0-20 · **Est** 0.5d
- **Skills** api-and-interface-design, test-driven-development
- **Context** BASE · ARCHITECTURE.md §5.4 · PRD §8 (content integrity)
- **Prototype** none
- **Inputs** validators
- **Deliverable** `tools/build-content` and `pnpm content:build`: validate → emit `content-pack.json` + `manifest.json` `{version, schemaVersion, sha256, lessonCount, minAppVersion}`; CT-12
- **Acceptance criteria**
  - [ ] Build fails on any validation error; deterministic output (same input → same hash)
  - [ ] CT-12 detects a one-byte change to the pack
- **Tests** unit + CT-12
- **Out of scope** OTA download (G1-35)
- **Paths** write: `tools/build-content/**`, `packages/content/**`

### Backend

#### G0-23 · Local Supabase and a mock islamicapi server ⬜
- **Owner** backend-edge · **Reviewer** code-reviewer +sec · **Gate** privacy · **Depends** G0-01, H-02 (Docker) · **Est** 1d
- **Skills** api-and-interface-design, security-and-hardening, test-driven-development
- **Context** BASE · ARCHITECTURE.md §8 (dev env), §5.1 · PRD §7.1
- **Prototype** canvas note "api" (`prototype/canvas.json` → notes.api)
- **Inputs** Toronto fixture (G0-19)
- **Deliverable** `supabase/` initialised (`config.toml`); `supabase/mock-islamicapi/` serving `/api/v1/prayer-time/`, `/fasting/`, `/zakat-nisab/` from recorded fixtures, with a health endpoint and a switch to simulate 5xx and timeouts; scripts `pnpm supabase:start` and `pnpm supabase:test`
- **Acceptance criteria**
  - [ ] `pnpm supabase:start` brings up Supabase and the mock; health returns 200
  - [ ] The mock rejects requests without an `api_key` param but never logs its value
  - [ ] No real key anywhere in the repo
- **Tests** mock contract tests
- **Out of scope** migrations and functions (G1)
- **Paths** write: `supabase/**`

#### G0-24 · Edge Function and api-client contracts ⬜
- **Owner** architect (with backend-edge) · **Reviewer** code-reviewer +sec · **Gate** privacy · **Depends** G0-15 · **Est** 0.5d
- **Skills** api-and-interface-design, documentation-and-adrs, doubt-driven-development
- **Context** BASE · PRD §7.1, §5.3, §8 · ARCHITECTURE.md §5.1, §5.5
- **Prototype** none
- **Inputs** none
- **Deliverable** `packages/api-client/src/contracts.ts`: Zod request and response schemas for `GET /prayer-times`, `/fasting`, `/nisab`, `POST /report-content`, `GET /config`; error shape (400, 429, 502 with retry-after); `docs/adr/011-edge-contracts.md`
- **Acceptance criteria**
  - [ ] Request schema rejects coordinates with more than 2 decimal places
  - [ ] `days` ≤ 30, `school` ∈ {1, 2}, `method` from an allowlist
- **Tests** schema unit tests
- **Out of scope** implementations
- **Paths** write: `packages/api-client/**` (**grant** for architect), `docs/adr/**`

#### G0-25 · Domain function signatures ⬜
- **Owner** architect · **Reviewer** code-reviewer · **Gate** none · **Depends** G0-15 · **Est** 0.5d
- **Skills** api-and-interface-design, documentation-and-adrs
- **Context** BASE · ARCHITECTURE.md §4.2, §5.2, §5.3 · PRD §5.4
- **Prototype** none
- **Inputs** content types
- **Deliverable** `packages/domain/src/*/index.ts` typed signatures that throw `not implemented` for `opening`, `tour`, `prayer` (`times`, `next`, `avoidWindows`, `hijri`), `progress`, `path`, `checkin`, `qiblah`, `zakat`, `circle`, `notifications`; every function takes `now` (and locale where relevant) as a parameter
- **Acceptance criteria**
  - [ ] Package imports nothing from React, React Native or Expo (boundary lint passes)
  - [ ] Signatures documented with one-line JSDoc each
- **Tests** typecheck only
- **Out of scope** implementations (G1)
- **Paths** write: `packages/domain/src/**` (**grant** for architect)

### Quality bar and gates

#### G0-26 · CONSTRAINTS.md ⬜
- **Owner** qa-automation · **Reviewer** code-reviewer, then orchestrator approval · **Gate** founder (thresholds are Josh's to change) · **Depends** none · **Est** 0.5d
- **Skills** constraint-driven-development, test-driven-development
- **Context** BASE · docs/13 §2 · AGENTS.md §6
- **Prototype** none
- **Inputs** none
- **Deliverable** `CONSTRAINTS.md` at the repo root: every row of docs/13 §2 with dimension, threshold, where enforced (CI / perf job / Sentry), the command that measures it, and "changing this needs Josh + an ADR"
- **Acceptance criteria**
  - [ ] Every docs/13 §2 row present with the same number
  - [ ] Performance rows that docs/13 measures on "low-end Android" are measured on the iPhone SE (3rd gen) instead (iOS-only MVP, H-01); the numbers do not change
  - [ ] Machine-readable block (YAML front matter) that the verify scripts read
- **Tests** a test that parses docs/13 §2 and CONSTRAINTS.md and checks they agree
- **Out of scope** the checks themselves (G0-27)
- **Paths** write: `CONSTRAINTS.md` (**grant**)

#### G0-27 · Constraint checks in CI ⬜
- **Owner** qa-automation · **Reviewer** code-reviewer · **Gate** none · **Depends** G0-26, G0-09 · **Est** 1d
- **Skills** constraint-driven-development, ci-cd-and-automation, test-driven-development
- **Context** BASE · docs/13 §2 · CONSTRAINTS.md
- **Prototype** none
- **Inputs** CI workflow
- **Deliverable** `tools/constraints/` (**grant**): checks for `.skip`/`.only`, new `@ts-ignore`/`eslint-disable`/`any` without an approved exception comment, em dashes in `content/` and `i18n/`, coverage thresholds per package (domain 95/90, ui 80, overall 70) wired into Jest config, bundle size placeholder; CI job `constraints`
- **Acceptance criteria**
  - [ ] Each check has a failing fixture
  - [ ] Coverage thresholds come from CONSTRAINTS.md, not duplicated numbers
- **Tests** unit per check
- **Out of scope** perf and Sentry thresholds (G4)
- **Paths** write: `tools/constraints/**` (**grant**), `.github/workflows/ci.yml` (constraints job only, **grant**), jest configs

#### G0-28 · Verify framework and verify:g0 ⬜
- **Owner** qa-automation · **Reviewer** code-reviewer +doubt · **Gate** founder (locked after G0) · **Depends** G0-26 · **Est** 1d
- **Skills** constraint-driven-development, test-driven-development, ci-cd-and-automation
- **Context** BASE · BUILD-PROMPT.md §3 (all five goals) · this file's G0 exit table
- **Prototype** none
- **Inputs** CONSTRAINTS.md
- **Deliverable** `tools/verify/` (**grant**) with a small runner: each check is a function returning PASS/FAIL with a reason; prints `CHECK <name>: PASS|FAIL` per line and `GATE G0: PASS (n/n)` or `GATE G0: FAIL (n/n)`; exit code 1 on FAIL; `pnpm verify:g0`; every G0 check in the exit table
- **Acceptance criteria**
  - [ ] Output format exactly as above; a check that throws counts as FAIL, never as skipped
  - [ ] Runner itself is unit-tested, including "a missing check is a FAIL"
- **Tests** unit (runner), integration (verify:g0 on the current tree)
- **Out of scope** G1 to G4 checks (G0-29, G0-30)
- **Paths** write: `tools/verify/**`, root `package.json` scripts

#### G0-29 · verify:g1 and verify:g2 ⬜
- **Owner** qa-automation · **Reviewer** code-reviewer +doubt · **Gate** founder (locked after G0) · **Depends** G0-28 · **Est** 1d
- **Skills** constraint-driven-development, test-driven-development
- **Context** BASE · BUILD-PROMPT.md §3 (G1, G2) · G1 and G2 exit tables in this file · docs/13 §4
- **Prototype** none
- **Inputs** runner
- **Deliverable** every G1 and G2 check in their exit tables, including `frozen-gates` (`git diff --stat g0-complete -- tools/verify CONSTRAINTS.md` is empty) and `earlier-gates` (re-runs the earlier verify scripts)
- **Acceptance criteria**
  - [ ] Both run to completion today and print FAIL with a reason per check, not a crash
  - [ ] Checks read thresholds from CONSTRAINTS.md
- **Tests** unit per check with fixtures
- **Out of scope** G3, G4
- **Paths** write: `tools/verify/**`

#### G0-30 · verify:g3 and verify:g4 ⬜
- **Owner** qa-automation · **Reviewer** code-reviewer +doubt · **Gate** founder (locked after G0) · **Depends** G0-28 · **Est** 1d
- **Skills** constraint-driven-development, test-driven-development
- **Context** BASE · BUILD-PROMPT.md §3 (G3, G4) · G3 and G4 exit tables in this file · docs/13 §4.8, §6 to §8, §12.2
- **Prototype** none
- **Inputs** runner
- **Deliverable** every G3 and G4 check in their exit tables, including Maestro summary parsing, the AC-to-test map check, review packet counts and LAUNCH-READINESS parsing
- **Acceptance criteria**
  - [ ] Both run to completion today and print FAIL with a reason per check
  - [ ] Human-only items are checked as "listed in HUMAN-PENDING with owner and date", never auto-passed
- **Tests** unit per check with fixtures
- **Out of scope** nothing else
- **Paths** write: `tools/verify/**`

### Spec, privacy and docs

#### G0-31 · Testable acceptance criteria for every MVP screen ⬜
- **Owner** spec-steward · **Reviewer** code-reviewer · **Gate** none · **Depends** none · **Est** 1d
- **Skills** spec-driven-development, planning-and-task-breakdown, interview-me
- **Context** BASE · PRD §5.4, §6.0 to §6.17, §9 · docs/10 §2 to §5 · docs/13 §4
- **Prototype** every screen frame
- **Inputs** PRD
- **Deliverable** `docs/acceptance.md`: each PRD §6 AC numbered (`AC-6.3.4` style) and rewritten as Given/When/Then; each mapped to a planned test ID (unit, component, Maestro step) and to the G3 task that will satisfy it; conflicts listed for Josh (one question at a time via HUMAN-PENDING)
- **Acceptance criteria**
  - [ ] Every AC sentence in PRD §6 has an ID and a planned test
  - [ ] Every PRD §9 deviation has a planned test
- **Tests** none (document); G3-33 checks the map
- **Out of scope** changing requirements
- **Paths** write: `docs/acceptance.md` (**grant**)

#### G0-32 · Threat model v1 and privacy declarations draft ⬜
- **Owner** security-privacy · **Reviewer** code-reviewer · **Gate** privacy · **Depends** none · **Est** 1d
- **Skills** security-and-hardening, doubt-driven-development
- **Context** BASE · ARCHITECTURE.md §7, §9 · PRD §2, §5, §8 · docs/10 §6 · docs/13 §7
- **Prototype** none
- **Inputs** none
- **Deliverable** `docs/threat-model.md` v1 (assets, data flows, threats, controls, test IDs SP-1 to SP-8), `docs/privacy.md` draft (App Store privacy label answers, data inventory per table in PRD §5.2 and §5.3)
- **Acceptance criteria**
  - [ ] Every data item in PRD §5.2 and §5.3 classified (on device / sent / never sent) with its control
  - [ ] Every analytics event in docs/10 §6 reviewed against "no free text, no coordinates"
- **Tests** none (document)
- **Out of scope** implementation
- **Paths** write: `docs/threat-model.md`, `docs/privacy.md` (**grant**)

#### G0-33 · Prototype reference screenshots ⬜
- **Owner** design-system · **Reviewer** code-reviewer · **Gate** none · **Depends** G0-01 · **Est** 0.5d
- **Skills** frontend-ui-engineering[a11y], browser-testing-with-devtools
- **Context** BASE · docs/13 §4.9 (prototype fidelity baselines)
- **Prototype** all 64 frames
- **Inputs** `prototype/*.dc.html`, `prototype/canvas.json` (frame sizes)
- **Deliverable** `tools/prototype-shots` (**grant**) rendering each frame at 390 pt width in headless Chromium, output to `docs/fidelity/prototype/<frame>.png`, plus a script to place an app screenshot beside it
- **Acceptance criteria**
  - [ ] 64 PNGs, one per frame, full height, named after the canvas title
- **Tests** none (tooling)
- **Out of scope** app screenshots
- **Paths** write: `tools/prototype-shots/**`, `docs/fidelity/**`

#### G0-34 · Docs sync for G0 ⬜
- **Owner** docs-keeper · **Reviewer** code-reviewer · **Gate** none · **Depends** G0-03, G0-28 · **Est** 0.5d
- **Skills** documentation-and-adrs, context-engineering
- **Context** BASE · README.md, CLAUDE.md, ARCHITECTURE.md §6.2, ARCHITECTURE-ESSENTIALS.md
- **Prototype** none
- **Inputs** merged G0 PRs
- **Deliverable** fix the prototype path (`prototype/project/*.dc.html` → `prototype/*.dc.html`) in CLAUDE.md and ARCHITECTURE.md §6.2; mark Android as a later phase wherever the docs promise it for the MVP (CLAUDE.md, ARCHITECTURE*.md, PRD §1, §2, §8, §10, Roadmap §3 to §4, QA §5 to §8 and §12, Growth store sections), keeping the code cross-platform; add `verify:g0`…`g4`, `content:check`, `ci:local` to CLAUDE.md commands; ADR index linked from ESSENTIALS; docs/11 summary counts; this backlog's statuses; Roadmap §7 decision log rows for decisions made in G0
- **Acceptance criteria**
  - [ ] Every command in CLAUDE.md runs
  - [ ] docs/11 summary row counts match the rows
- **Tests** none
- **Out of scope** architecture changes
- **Paths** write: `*.md` at root, `docs/**` (except files other agents own)

### Checkpoint G0
- [ ] `pnpm verify:g0` prints `GATE G0: PASS (n/n)`
- [ ] Orchestrator tags the final G0 commit `g0-complete`
- [ ] HUMAN-PENDING current; Josh reviews before G1 starts

---

## G1 · Engine

**Exit criteria (`pnpm verify:g1`):**

| Check | Passes when |
|---|---|
| `earlier-gates` | `verify:g0` still ends `GATE G0: PASS` |
| `frozen-gates` | `git diff --stat g0-complete -- tools/verify CONSTRAINTS.md` is empty |
| `typecheck` / `lint` / `test` | Exit 0 |
| `domain-suites` | Every case ID PR-1…9, NT-1…5, QB-1…15, ZK-1…5, CI-1…4, PG-1…5, OP-1…2 exists as a named test and passes |
| `domain-coverage` | `packages/domain` ≥ 95% lines, ≥ 90% branches (from CONSTRAINTS.md) |
| `prayer-parity` | Device (adhan) within ±2 min of recorded API fixtures for every city, date, method and ʿAsr school in docs/13 §4.5 |
| `toronto-exact` | Toronto 29 Nov 2026 equals the prototype: 6:04, 7:29, 12:06, 2:24 (Hanafi 3:01), 4:43, 6:08 |
| `db` | 11 tables from PRD §5.2; DB-1…5 pass |
| `supabase` | 6 tables from PRD §5.3 with RLS enabled; EF-1…8 pass against the mock upstream |
| `no-api-key` | gitleaks clean on repo and built JS bundle |
| `content-49` | 49 lessons, 12 check-ins (3 questions each), words, names, copy; CT-1…8 and CT-10…12 pass |
| `ct-9-pending` | CT-9 reports all 49 lessons as "pending scholar review" by name; none signed |
| `renderer-49` | Harness renders all 49 lessons from the pack with no per-lesson layout code |

### Prayer, qiblah and notifications (prayer-sensors; every PR gets `+doubt`)

#### G1-01 · prayer.times: API days merged with the adhan fallback ⬜
- **Owner** prayer-sensors · **Reviewer** code-reviewer +doubt +arch (adds `adhan`) · **Gate** none · **Depends** G0-25, G0-19 · **Est** 1d
- **Skills** test-driven-development, source-driven-development, debugging-and-error-recovery
- **Context** BASE · PRD §5.4, §6.10, §7.1 · ARCHITECTURE.md §5.1 · docs/13 §4.3 (PR-9), §4.5 · CLAUDE.md known gotchas
- **Prototype** Times (07), Home (02)
- **Inputs** Toronto fixture, api-client contracts
- **Deliverable** `packages/domain/prayer/times.ts`: given API days (possibly partial), area, method, school, timezone and `now`, returns 30 days of times with `source` per day; missing days filled by adhan; ADR line for `adhan`
- **Acceptance criteria**
  - [ ] PR-9: a missing date is filled from the device calculation and marked `source=device`
  - [ ] Both ʿAsr times (school 1 and 2) present on every day
  - [ ] Pure: no clock, no I/O
- **Tests** unit (PR-9, Toronto fixture)
- **Out of scope** selection of the next prayer (G1-02), caching
- **Paths** write: `packages/domain/prayer/**`, `docs/adr/**` (one line)

#### G1-02 · prayer.next and Hanafi ʿAsr ⬜
- **Owner** prayer-sensors · **Reviewer** code-reviewer +doubt · **Gate** none · **Depends** G1-01 · **Est** 0.5d
- **Skills** test-driven-development, source-driven-development
- **Context** BASE · PRD §5.4 ("Next prayer", "ʿAsr shown"), §6.3 · docs/09 §7.4 (prayer descriptions) · docs/13 PR-1 to PR-3
- **Prototype** Home (02)
- **Inputs** times
- **Deliverable** `prayer.next(times, school, now)` returning the prayer, time, and the alternate ʿAsr for the description
- **Acceptance criteria**
  - [ ] PR-1, PR-2, PR-3 pass exactly as written in docs/13
- **Tests** unit
- **Out of scope** UI strings
- **Paths** write: `packages/domain/prayer/**`

#### G1-03 · Day boundaries, DST and timezone changes ⬜
- **Owner** prayer-sensors · **Reviewer** code-reviewer +doubt · **Gate** none · **Depends** G1-02 · **Est** 1d
- **Skills** test-driven-development, debugging-and-error-recovery
- **Context** BASE · CLAUDE.md known gotchas (midnight reset, DST) · docs/13 PR-4, PR-5, PR-7
- **Prototype** none
- **Inputs** times, next
- **Deliverable** `prayer.localDate(now, tz)`, reset rules for ticks and dhikr at local midnight, recomputation on timezone change
- **Acceptance criteria**
  - [ ] PR-4: 23:59:59 → 00:00:00 resets ticks and dhikr; next stays Fajr
  - [ ] PR-5: Toronto 14 Mar 2027 and 7 Nov 2027 have no duplicate or missing prayer
  - [ ] PR-7: Toronto → Vancouver recomputes times and flags the notifications plan for rebuild
- **Tests** unit with fixed `now`
- **Out of scope** scheduling
- **Paths** write: `packages/domain/prayer/**`

#### G1-04 · Avoid windows and Hijri date ⬜
- **Owner** prayer-sensors · **Reviewer** code-reviewer +doubt · **Gate** none · **Depends** G1-01 · **Est** 0.5d
- **Skills** test-driven-development, source-driven-development
- **Context** BASE · PRD §6.10 · docs/09 §8 (display rules) · docs/13 PR-6 · CLAUDE.md known gotchas (Hijri)
- **Prototype** Times (07)
- **Inputs** times
- **Deliverable** `prayer.avoidWindows(day)`; `prayer.hijri(day, source)` returning the API's Hijri date, or a device Umm al-Qura calculation flagged `approximate`
- **Acceptance criteria**
  - [ ] PR-6: Sunrise 7:29–7:44, Before noon 11:56–12:06, Sunset 4:28–4:43 for 29 Nov 2026
  - [ ] Toronto 29 Nov 2026 Hijri equals "19 Jumada al-Thani 1448 AH" from the fixture
- **Tests** unit
- **Out of scope** formatting in UI
- **Paths** write: `packages/domain/prayer/**`

#### G1-05 · High-latitude rule ⬜
- **Owner** prayer-sensors · **Reviewer** code-reviewer +doubt · **Gate** none · **Depends** G1-01 · **Est** 0.5d
- **Skills** source-driven-development, test-driven-development
- **Context** BASE · PRD §11 Q4 · docs/13 PR-8 · CLAUDE.md known gotchas
- **Prototype** none
- **Inputs** adhan docs for its high-latitude rules
- **Deliverable** rule selection (conservative default until H-07 is answered: adhan's recommended rule for the latitude, documented), a `ruleNote` on affected days
- **Acceptance criteria**
  - [ ] PR-8: Iqaluit, 21 Jun 2027 has defined Fajr and ʿIshaʾ and a rule note
  - [ ] The chosen rule and its source are recorded in Roadmap §7 and HUMAN-PENDING H-07
- **Tests** unit
- **Out of scope** UI copy for the note (G1-29)
- **Paths** write: `packages/domain/prayer/**`

#### G1-06 · notifications.plan ⬜
- **Owner** prayer-sensors · **Reviewer** code-reviewer +doubt +sec · **Gate** privacy · **Depends** G1-03 · **Est** 1d
- **Skills** test-driven-development, source-driven-development
- **Context** BASE · PRD §7.2 · ARCHITECTURE.md §5.2 · docs/10 §5.2 · docs/09 §7.6 · docs/13 NT-1 to NT-5 · CLAUDE.md (64 pending limit)
- **Prototype** none
- **Inputs** times for 12 days, prefs, quiet hours, `now`
- **Deliverable** `notifications.plan(...)` → ≤ 60 `{prayer, fireAt, titleKey, bodyKey, params}`; `notifications.diff(plan, scheduled)` → `{cancel, schedule}`
- **Acceptance criteria**
  - [ ] NT-1 to NT-5 pass exactly as written
  - [ ] Never more than 60 entries, never in the past
- **Tests** unit
- **Out of scope** the expo-notifications wrapper (G3-26)
- **Paths** write: `packages/domain/notifications/**`

#### G1-07 · Qiblah bearing, distance and turn ⬜
- **Owner** prayer-sensors · **Reviewer** code-reviewer +doubt · **Gate** none · **Depends** G0-25 · **Est** 0.5d
- **Skills** test-driven-development, source-driven-development, performance-optimization
- **Context** BASE · PRD §6.11 · ARCHITECTURE.md §5.3 · docs/13 QB-1 to QB-15
- **Prototype** Qibla, Times (07) mini card
- **Inputs** none
- **Deliverable** `qiblah.bearing`, `qiblah.distanceKm`, `qiblah.turn(bearing, heading)`, `qiblah.shortestRotation(from, to)`, `qiblah.smooth(prev, next, α=0.25)`, `qiblah.orientationCorrect(heading, orientation)`
- **Acceptance criteria**
  - [ ] QB-1 to QB-15 pass; bearings within 0.1° (CONSTRAINTS.md)
  - [ ] At the Kaʿbah: defined result, no NaN
- **Tests** unit
- **Out of scope** sensors
- **Paths** write: `packages/domain/qiblah/**`

#### G1-08 · Record islamicapi fixtures for the QA city set ⬜
- **Owner** backend-edge · **Reviewer** code-reviewer +sec · **Gate** privacy · **Depends** G1-21, H-05 (staging Supabase project with `ISLAMICAPI_KEY` secret) · **Est** 0.5d
- **Skills** api-and-interface-design, security-and-hardening, test-driven-development
- **Context** BASE · docs/13 §4.5 · PRD §7.1, §11 Q2 and Q3
- **Prototype** none
- **Inputs** deployed `prayer-times` function in staging
- **Deliverable** `tools/record-fixtures` (**grant**) that calls the **staging Edge Function** (never islamicapi.com directly, so the key never leaves Supabase) for every city, date, method and school in §4.5; fixtures in `packages/domain/__fixtures__/api/`
- **Acceptance criteria**
  - [ ] Fixtures contain no key, no query strings with keys, coordinates at 2 dp
  - [ ] Methods follow §4.5 (ISNA in North America, MWL elsewhere) until H-06 is answered
- **Tests** fixture schema validation
- **Out of scope** nightly live run (G4)
- **Paths** write: `tools/record-fixtures/**`, `packages/domain/__fixtures__/api/**` (**grant**)

#### G1-09 · Prayer-time parity test ⬜
- **Owner** prayer-sensors · **Reviewer** code-reviewer +doubt · **Gate** none · **Depends** G1-01, G1-05, G1-08 · **Est** 0.5d
- **Skills** test-driven-development, debugging-and-error-recovery
- **Context** BASE · docs/13 §4.5 · CONSTRAINTS.md (±2 min)
- **Prototype** Times (07)
- **Inputs** recorded fixtures
- **Deliverable** parity suite comparing adhan output to fixtures; report of the worst difference per city
- **Acceptance criteria**
  - [ ] Every prayer within ±2 minutes; Toronto 29 Nov 2026 exact
  - [ ] Any failure is investigated, not tolerance-tweaked; method parameters documented
- **Tests** parity suite
- **Out of scope** changing the API side
- **Paths** write: `packages/domain/prayer/**`

#### G1-10 · Platform wrapper interfaces and mocks ⬜
- **Owner** prayer-sensors · **Reviewer** code-reviewer +sec +arch · **Gate** privacy · **Depends** G0-04, G0-25 · **Est** 1d
- **Skills** source-driven-development, test-driven-development
- **Context** BASE · ARCHITECTURE.md §4.1 (Platform), §5.3 · docs/10 §2.2 · PRD §8 (store compliance)
- **Prototype** none
- **Inputs** pinned expo-location, expo-notifications, expo-haptics, expo-keep-awake, expo-localization
- **Deliverable** `apps/mobile/src/platform/{location,heading,haptics,notifications,keepAwake,timezone}` interfaces with thin Expo implementations and in-memory mocks for tests; location rounds to 2 dp in a single exported function used by every network caller
- **Acceptance criteria**
  - [ ] "When in use" location only; no background mode
  - [ ] Every wrapper is mockable in Jest without native modules
- **Tests** unit with mocks
- **Out of scope** permission UI (G3-24)
- **Paths** write: `apps/mobile/src/platform/**`

### Other domain logic (screens owners)

#### G1-11 · zakat.result ⬜
- **Owner** screens-practice · **Reviewer** code-reviewer · **Gate** none · **Depends** G0-25 · **Est** 0.5d
- **Skills** test-driven-development, incremental-implementation
- **Context** BASE · PRD §6.12 · docs/13 ZK-1 to ZK-5 · docs/09 §3.4
- **Prototype** Zakat (12) script (`head`, `due`, `RATE`)
- **Inputs** none
- **Deliverable** `zakat.parseAmount(input, locale)`, `zakat.result(amount, nisab)` returning the state key and amount due
- **Acceptance criteria**
  - [ ] ZK-1 to ZK-5 pass; state text keys match the prototype strings ("Above both nisab levels", "Above silver, below gold", "Below the nisab")
- **Tests** unit
- **Out of scope** currency fetching
- **Paths** write: `packages/domain/zakat/**`

#### G1-12 · progress and path ⬜
- **Owner** screens-learn · **Reviewer** code-reviewer · **Gate** none · **Depends** G0-25, G0-17 · **Est** 1d
- **Skills** test-driven-development, incremental-implementation
- **Context** BASE · PRD §5.4, §6.3, §6.4 · docs/10 §3, §5.1 (Essentials order for `new`) · docs/13 PG-1 to PG-4
- **Prototype** Path (03), Home (02), TourBody (`PROFILES`)
- **Inputs** stages
- **Deliverable** `progress.dimensions`, `progress.continueLesson`, `path.view(stages, progress, filter)`, `path.stageBadge`
- **Acceptance criteria**
  - [ ] PG-1 to PG-4 pass
  - [ ] Continue for a fresh user: `new` → 3.3 Wudu (Essentials order from docs/10 §5.1, as E2E-1 expects); `months` → 1.3; `refresh` → 1.1 then Path order (H-15, decided 30 Nov 2026)
- **Tests** unit
- **Out of scope** UI
- **Paths** write: `packages/domain/{progress,path}/**`

#### G1-13 · checkin.reduce ⬜
- **Owner** screens-learn · **Reviewer** code-reviewer · **Gate** none · **Depends** G0-25 · **Est** 0.5d
- **Skills** test-driven-development
- **Context** BASE · PRD §6.6 · docs/13 CI-1 to CI-4
- **Prototype** Quiz (05) script (state machine, verdict strings)
- **Inputs** none
- **Deliverable** `checkin.reduce(state, action)` and selectors (counter, verdict key, button label key)
- **Acceptance criteria**
  - [ ] CI-1 to CI-4 pass; verdict strings match the prototype exactly ("That’s right.", "Not quite. Here’s why:")
- **Tests** unit
- **Out of scope** UI
- **Paths** write: `packages/domain/checkin/**`

#### G1-14 · tour.profileFor and opening timing ⬜
- **Owner** screens-learn · **Reviewer** code-reviewer · **Gate** none · **Depends** G0-25, G0-19 · **Est** 0.5d
- **Skills** test-driven-development
- **Context** BASE · PRD §6.0, §6.2 · ARCHITECTURE.md §4.4 · docs/13 PG-5, OP-1, OP-2
- **Prototype** TourBody (`PROFILES`, `S`), Splash (00)
- **Inputs** tour content
- **Deliverable** `tour.profileFor(startPoint, content)`, `opening.shouldShow(lastShownAt, now)`, `opening.routeAt(start, dataReadyAt)`
- **Acceptance criteria**
  - [ ] PG-5, OP-1, OP-2 pass; for PG-5, the `months` and `refresh` Continue previews and the `refresh` start list follow H-15 (1.3; 1.1, 1.2, 1.3), everything else is the prototype's
- **Tests** unit
- **Out of scope** UI
- **Paths** write: `packages/domain/{tour,opening}/**`

#### G1-15 · circle.nearby ⬜
- **Owner** screens-practice · **Reviewer** code-reviewer +sec · **Gate** privacy · **Depends** G1-07 · **Est** 0.5d
- **Skills** test-driven-development
- **Context** BASE · PRD §6.16 · docs/09 §7.8
- **Prototype** Circle (11)
- **Inputs** haversine from qiblah module
- **Deliverable** `circle.nearby(partners, place, radiusKm=50)` sorted by distance, excluding rows with `verified_at` older than 12 months
- **Acceptance criteria**
  - [ ] Distance sort, 50 km cut, 12-month verification cut, all tested
- **Tests** unit
- **Out of scope** fetching partners
- **Paths** write: `packages/domain/circle/**`

### Local database (data-local)

#### G1-16 · Drizzle schema and first migration ⬜
- **Owner** data-local · **Reviewer** code-reviewer +sec +doubt · **Gate** privacy · **Depends** G0-04, G0-02 · **Est** 1d
- **Skills** deprecation-and-migration, test-driven-development
- **Context** BASE · PRD §5.2 · ARCHITECTURE.md §4.3, §10 (migration failure) · docs/13 §4.7
- **Prototype** none
- **Inputs** pinned expo-sqlite and Drizzle
- **Deliverable** `apps/mobile/src/db/schema.ts` (11 tables, columns exactly as PRD §5.2), migration 0001, migration runner that runs in a transaction and keeps the old schema on failure
- **Acceptance criteria**
  - [ ] DB-1: fresh install creates all 11 tables
  - [ ] DB-3: a forced failing migration leaves the old schema intact and reports the error
- **Tests** unit with an in-memory SQLite driver
- **Out of scope** repositories
- **Paths** write: `apps/mobile/src/db/**`

#### G1-17 · User-state repositories ⬜
- **Owner** data-local · **Reviewer** code-reviewer +sec · **Gate** privacy · **Depends** G1-16 · **Est** 1d
- **Skills** test-driven-development, performance-optimization
- **Context** BASE · PRD §5.2, §6.1, §6.3, §6.5, §6.15 · ARCHITECTURE.md §4.3
- **Prototype** none
- **Inputs** schema
- **Deliverable** repositories for profile, lesson_progress, checkin_attempt, reflection_note, prayer_log (unmark deletes), dhikr_log, heart_checkin, kv; transactional writes; indexes
- **Acceptance criteria**
  - [ ] Every repository method tested; prayer_log keyed by local date + prayer
  - [ ] Intention and reflection text never leave these repositories except to the export
- **Tests** unit
- **Out of scope** caches (G1-18)
- **Paths** write: `apps/mobile/src/db/**`

#### G1-18 · Cache repositories and the TanStack Query persister ⬜
- **Owner** data-local · **Reviewer** code-reviewer · **Gate** none · **Depends** G1-16 · **Est** 1d
- **Skills** test-driven-development, performance-optimization
- **Context** BASE · PRD §5.2 (`prayer_times_cache`, `remote_cache`, `notification_schedule`) · ARCHITECTURE.md §4.3, §5.1
- **Prototype** none
- **Inputs** schema
- **Deliverable** cache repositories keyed by `(date, area_key, method, school)`; `remote_cache` with expiry; `notification_schedule` repository; SQLite persister for TanStack Query
- **Acceptance criteria**
  - [ ] Persisted queries survive a simulated restart
  - [ ] `area_key` is always the 2 dp rounded value
- **Tests** unit
- **Out of scope** fetching
- **Paths** write: `apps/mobile/src/db/**`

#### G1-19 · Export my data, Reset progress, upgrade harness ⬜
- **Owner** data-local · **Reviewer** code-reviewer +sec · **Gate** privacy · **Depends** G1-17, G1-18 · **Est** 0.5d
- **Skills** deprecation-and-migration, test-driven-development
- **Context** BASE · PRD §6.17 (Reset, Export) · docs/13 DB-2, DB-4, DB-5
- **Prototype** none
- **Inputs** repositories
- **Deliverable** `exportUserData()` → JSON of user tables only; `resetProgress()` clears all user tables except the analytics choice; DB-2 harness that upgrades from every released schema snapshot (one so far)
- **Acceptance criteria**
  - [ ] DB-2, DB-4, DB-5 pass
- **Tests** unit
- **Out of scope** Settings UI
- **Paths** write: `apps/mobile/src/db/**`

### Backend (backend-edge; every PR gets `+sec`)

#### G1-20 · Server tables and RLS ⬜
- **Owner** backend-edge · **Reviewer** code-reviewer +sec +doubt · **Gate** privacy · **Depends** G0-23 · **Est** 0.5d
- **Skills** security-and-hardening, deprecation-and-migration, test-driven-development
- **Context** BASE · PRD §5.3 · ARCHITECTURE.md §7 · docs/13 EF-8
- **Prototype** none
- **Inputs** local Supabase
- **Deliverable** forward-only migrations for the 6 tables with RLS; seed files empty except a fixture partner for tests (clearly marked test-only, never shipped)
- **Acceptance criteria**
  - [ ] EF-8: anon reads active `partner_orgs`, `teacher_services`, `app_config` only; cannot read caches or reports
  - [ ] No column stores a user identifier or IP
- **Tests** SQL/RLS tests via `pnpm supabase:test`
- **Out of scope** real partner data (H-12)
- **Paths** write: `supabase/**`

#### G1-21 · prayer-times Edge Function ⬜
- **Owner** backend-edge · **Reviewer** code-reviewer +sec · **Gate** privacy · **Depends** G1-20, G0-24 · **Est** 1d
- **Skills** api-and-interface-design, test-driven-development, observability-and-instrumentation
- **Context** BASE · PRD §7.1 · ARCHITECTURE.md §5.1 · docs/13 EF-1 to EF-4
- **Prototype** canvas note "api"
- **Inputs** contracts, mock upstream
- **Deliverable** `supabase/functions/prayer-times`: Zod validation, per-date cache lookup, fan-out to upstream with key from secret, normalised response, 400-day TTL
- **Acceptance criteria**
  - [ ] EF-1 to EF-4 pass against the mock
- **Tests** Deno tests
- **Out of scope** rate limit and logging (G1-22)
- **Paths** write: `supabase/**`

#### G1-22 · Shared rate limit and log scrubbing ⬜
- **Owner** backend-edge · **Reviewer** code-reviewer +sec +doubt · **Gate** privacy · **Depends** G1-21 · **Est** 0.5d
- **Skills** security-and-hardening, observability-and-instrumentation, test-driven-development
- **Context** BASE · PRD §8 (60 req/min per IP, IP not stored) · ARCHITECTURE.md §7, §9 · docs/13 EF-5, EF-6
- **Prototype** none
- **Inputs** prayer-times function
- **Deliverable** `supabase/functions/_shared/{rateLimit,log,cors}.ts` used by every function; CORS locked to the app scheme and site
- **Acceptance criteria**
  - [ ] EF-5: 61st request in a minute from one IP gets 429
  - [ ] EF-6: logs contain no query string, coordinates or key (asserted on captured log output)
- **Tests** Deno tests
- **Out of scope** alerting (G4-17)
- **Paths** write: `supabase/**`

#### G1-23 · fasting and nisab Edge Functions ⬜
- **Owner** backend-edge · **Reviewer** code-reviewer +sec · **Gate** privacy · **Depends** G1-22 · **Est** 0.5d
- **Skills** api-and-interface-design, test-driven-development
- **Context** BASE · PRD §7.1, §6.12 · docs/09 §8
- **Prototype** Times (07) fasting card, Zakat (12) nisab card
- **Inputs** shared middleware
- **Deliverable** `supabase/functions/{fasting,nisab}` with caching (400 days; 12 h)
- **Acceptance criteria**
  - [ ] EF-1 to EF-6 equivalents pass for both
- **Tests** Deno tests
- **Out of scope** currency detection on device
- **Paths** write: `supabase/**`

#### G1-24 · report-content and config Edge Functions ⬜
- **Owner** backend-edge · **Reviewer** code-reviewer +sec · **Gate** privacy · **Depends** G1-22 · **Est** 0.5d
- **Skills** security-and-hardening, test-driven-development
- **Context** BASE · PRD §5.3, §7.1 · ARCHITECTURE.md §5.5 · docs/13 EF-7
- **Prototype** none
- **Inputs** shared middleware
- **Deliverable** `supabase/functions/{report-content,config}`
- **Acceptance criteria**
  - [ ] EF-7: rejects > 1000 chars, strips HTML, stores no IP
  - [ ] `config` returns `min_supported_version`, `content_version`, kill switches
- **Tests** Deno tests
- **Out of scope** daily digest email
- **Paths** write: `supabase/**`

#### G1-25 · api-client implementation ⬜
- **Owner** backend-edge · **Reviewer** code-reviewer +sec · **Gate** privacy · **Depends** G0-24, G1-10 · **Est** 0.5d
- **Skills** api-and-interface-design, test-driven-development
- **Context** BASE · ARCHITECTURE.md §5.1 · CLAUDE.md §2
- **Prototype** none
- **Inputs** contracts, location rounding helper
- **Deliverable** typed client in `packages/api-client` with timeouts (2.5 s for prayer times), retries, error mapping; coordinates rounded at the client boundary
- **Acceptance criteria**
  - [ ] A test proves an unrounded coordinate can't be sent (type + runtime)
- **Tests** unit with a mocked fetch
- **Out of scope** query hooks (G3-27)
- **Paths** write: `packages/api-client/**`

### Content

#### G1-26 · Lessons 1.1 and 1.2 ⬜
- **Owner** content-writer · **Reviewer** content-integrity, code-reviewer · **Gate** content · **Depends** G0-17 · **Est** 0.5d
- **Skills** spec-driven-development, source-driven-development, doubt-driven-development
- **Context** BASE · docs/09 §2, §3, §4.1, §4.2, §6.4
- **Prototype** Path (03) stage 1 rows
- **Inputs** docs/09 §4 finished text
- **Deliverable** `content/lessons/1.1-advice-for-the-journey.md`, `content/lessons/1.2-the-human-story.md`, **verbatim** from docs/09 §4; Quran Arabic filled by reference by the build, never typed
- **Acceptance criteria**
  - [ ] Text equals docs/09 §4 word for word (test)
  - [ ] Every reference in docs/09 §6.4 listed in the lesson's sources for the review packet
- **Tests** content validation, a verbatim-equality test against the doc
- **Out of scope** any wording change
- **Paths** write: `content/lessons/{1.1,1.2}*`

#### G1-27 · Check-ins for the 12 Essential lessons ⬜
- **Owner** content-writer · **Reviewer** content-integrity, code-reviewer · **Gate** content · **Depends** G0-17 · **Est** 0.5d
- **Skills** spec-driven-development, doubt-driven-development
- **Context** BASE · docs/09 §5 · PRD §5.1 (CheckIn) · docs/13 CT-10
- **Prototype** Quiz (05)
- **Inputs** docs/09 §5
- **Deliverable** `content/checkins/<lessonId>.yaml` × 12, verbatim from docs/09 §5, linked from each lesson's `checkInId`
- **Acceptance criteria**
  - [ ] 12 files, 3 questions each, CT-10 passes
  - [ ] Each answer cross-checked against its lesson's text by content-integrity
- **Tests** content validation
- **Out of scope** check-ins for other lessons (Phase 2)
- **Paths** write: `content/checkins/**`

#### G1-28 · Pin the Quran Uthmani snapshot ⬜
- **Owner** content-integrity · **Reviewer** code-reviewer · **Gate** content · **Depends** none · **Est** 0.5d
- **Skills** source-driven-development, documentation-and-adrs
- **Context** BASE · docs/09 §6.1, §6.2 · ARCHITECTURE.md §5.4
- **Prototype** canvas note "verified"
- **Inputs** quranenc.com Uthmani text for every surah and verse referenced in content (al-Fatihah, 97, 103, 108 to 114 and every `quran` block reference)
- **Deliverable** `content/sources/quran-uthmani.json` with source URL, retrieval date and SHA-256; a source note in `content/sources/README.md`
- **Acceptance criteria**
  - [ ] Every `quran` block reference in content resolves to an entry
  - [ ] Fetched, not typed; hash recorded
- **Tests** CT-4 (G1-30) uses it
- **Out of scope** translations
- **Paths** write: `content/sources/**` (**grant**)

#### G1-29 · System copy ⬜
- **Owner** content-writer · **Reviewer** content-integrity, code-reviewer · **Gate** founder (Opening and About copy) · **Depends** G0-07, G0-19 · **Est** 1d
- **Skills** spec-driven-development, doubt-driven-development
- **Context** BASE · docs/09 §3, §7 (all), §8 · docs/10 §2.2, §5.2, §5.3
- **Prototype** Splash, Main, Home, Times, Qibla, Circle, Zakat, TourBody
- **Inputs** docs/09 §7
- **Deliverable** `content/copy/*.yaml` with every key in docs/09 §7 verbatim; tour stop "path" body with `{lessonCount}` and the added finish tip (docs/09 §7.3); new tour copy for H-15: `months` Continue preview at 1.3, `refresh` Continue preview at 1.1 and its start list 1.1, 1.2, 1.3 (drafted in house voice, approved by Josh at the founder gate); high-latitude note string; prototype UI strings used by screens (labels, buttons)
- **Acceptance criteria**
  - [ ] Every key named in docs/09 §7 exists with the exact text
  - [ ] No em dash, no placeholder; ﷺ after "the Prophet"
- **Tests** CT-8 on copy; key-coverage test against docs/09 §7
- **Out of scope** store listing copy (G4-12)
- **Paths** write: `content/copy/**`

#### G1-30 · CT-4 and Quran fill by reference ⬜
- **Owner** content-pipeline · **Reviewer** code-reviewer +ci +doubt · **Gate** none · **Depends** G1-28, G0-22 · **Est** 0.5d
- **Skills** test-driven-development, source-driven-development
- **Context** BASE · docs/09 §2.1 (Arabic in `:::quran` is filled by the build) · docs/13 CT-4
- **Prototype** Quran3 (5.7), Prayer (08)
- **Inputs** snapshot
- **Deliverable** build step that fills `quran` block Arabic from the snapshot by `ref`; CT-4 byte-exact check for extracted blocks
- **Acceptance criteria**
  - [ ] CT-4 passes; any mismatch names the reference and the first differing code point
  - [ ] A mismatch is reported to content-integrity, never "fixed" in place
- **Tests** CT-4 with fixtures
- **Out of scope** duʿaʾ text
- **Paths** write: `tools/build-content/**`, `packages/content/**`

#### G1-31 · CT-9 review freshness ⬜
- **Owner** content-pipeline · **Reviewer** code-reviewer +ci · **Gate** none · **Depends** G0-22 · **Est** 0.5d
- **Skills** test-driven-development, api-and-interface-design
- **Context** BASE · docs/09 §6.3 · docs/13 CT-9 · ARCHITECTURE.md §5.4
- **Prototype** none
- **Inputs** schema
- **Deliverable** CT-9: computes each lesson file's hash, compares to `content/reviews/<id>.yaml`; prints `pending scholar review: <id>` for pending records, fails on stale signed records or missing records
- **Acceptance criteria**
  - [ ] Pending is reported, not failed; stale signed fails; missing fails
- **Tests** unit with fixtures
- **Out of scope** writing records
- **Paths** write: `packages/content/**`

#### G1-32 · Pending ReviewRecords for all content ⬜
- **Owner** content-integrity · **Reviewer** code-reviewer · **Gate** content · **Depends** G1-31, G1-26, G1-27 · **Est** 0.5d
- **Skills** documentation-and-adrs, source-driven-development
- **Context** BASE · docs/09 §6.1, §6.3
- **Prototype** none
- **Inputs** all content files
- **Deliverable** `content/reviews/*.yaml` for 49 lessons, 12 check-ins, words, names, heart, schools compared: status `pending`, `contentHash`, `sources` filled from docs/09 §6.1, §6.2, `reviewedBy: []`
- **Acceptance criteria**
  - [ ] CT-9 prints every lesson as pending; none signed
- **Tests** CT-9
- **Out of scope** sign-off (human only)
- **Paths** write: `content/reviews/**`

#### G1-33 · Full content pass at 49 lessons ⬜
- **Owner** content-pipeline · **Reviewer** code-reviewer +ci · **Gate** none · **Depends** G1-26, G1-27, G1-29, G1-30, G1-32 · **Est** 1d
- **Skills** test-driven-development, incremental-implementation
- **Context** BASE · docs/13 §4.2 · docs/09 §1
- **Prototype** none
- **Inputs** all content
- **Deliverable** content build emits the pack and `apps/mobile/src/i18n/en.json` from `content/copy`; CT-1 to CT-12 green except CT-9 pending; any structural residue fixed, any wording issue sent to content-writer
- **Acceptance criteria**
  - [ ] CT-2 counts: 7 / 49 / 12 / 58 (16/25/17) / 99 / 3×8 / 12 prayer steps / 9 wudu steps / 12 check-ins × 3
- **Tests** full content suite
- **Out of scope** wording
- **Paths** write: `tools/build-content/**`, `packages/content/**`, `apps/mobile/src/i18n/en.json` (generated, **grant**)

#### G1-34 · Review packets: the 12 Essential lessons ⬜
- **Owner** content-integrity · **Reviewer** code-reviewer · **Gate** content · **Depends** G1-32, G0-33 · **Est** 1d
- **Skills** source-driven-development, doubt-driven-development, documentation-and-adrs
- **Context** BASE · docs/09 §6 · docs/13 §9
- **Prototype** the 12 Essential lesson frames (screenshots from G0-33)
- **Inputs** content, sources, check-ins
- **Deliverable** `docs/review-packets/<id>.md` × 12: screenshots, a table of every Arabic block, reference and ruling with its source and a ✓/change/question column for the scholar, the lesson's check-in, open questions
- **Acceptance criteria**
  - [ ] Every Arabic block, reference and ruling in the lesson appears in the table
  - [ ] Ready to send to the scholar as soon as H-04 names them (Essentials must be signed before beta, 5 Jan)
- **Tests** packet completeness check
- **Out of scope** signing anything
- **Paths** write: `docs/review-packets/**` (**grant**)

#### G1-35 · Content loader and OTA verification ⬜
- **Owner** content-pipeline · **Reviewer** code-reviewer +doubt +sec · **Gate** privacy · **Depends** G0-22 · **Est** 1d
- **Skills** api-and-interface-design, test-driven-development, security-and-hardening
- **Context** BASE · ARCHITECTURE.md §4.3, §5.4 (OTA rule), §10 · PRD §8
- **Prototype** none
- **Inputs** manifest format
- **Deliverable** `packages/content/load.ts`: loads the bundled pack into a read-only index; accepts a downloaded pack only if `minAppVersion ≤ appVersion`, SHA-256 matches and schema version is supported; falls back to bundled otherwise
- **Acceptance criteria**
  - [ ] Tampered byte, wrong version and unsupported schema each fall back to bundled (tests)
- **Tests** unit
- **Out of scope** the download transport
- **Paths** write: `packages/content/**`

### Lesson renderer (screens-learn)

#### G1-36 · Renderer core and the article template ⬜
- **Owner** screens-learn · **Reviewer** code-reviewer +arch · **Gate** none · **Depends** G1-33, G0-14 · **Est** 1d
- **Skills** frontend-ui-engineering[a11y], incremental-implementation, test-driven-development
- **Context** BASE · PRD §5.1 (Block), §6.5 · ARCHITECTURE.md §6.1
- **Prototype** Lesson (04), Belief1 (2.1)
- **Inputs** content pack, primitives
- **Deliverable** `apps/mobile/src/features/lesson/renderer/`: a block registry mapping every Block type to a renderer; G1 registers renderers built only from the 10 primitives; G2 components replace them in G3-08 without changing the registry API
- **Acceptance criteria**
  - [ ] Every Block type in the schema has a registered renderer (exhaustiveness is a type error otherwise)
  - [ ] No lesson id appears in renderer code
- **Tests** component (each block type renders its text)
- **Out of scope** screen chrome, Show Arabic, progress saving (G3-08)
- **Paths** write: `apps/mobile/src/features/lesson/**`

#### G1-37 · Remaining templates and the all-49 harness ⬜
- **Owner** screens-learn · **Reviewer** code-reviewer · **Gate** none · **Depends** G1-36 · **Est** 1d
- **Skills** incremental-implementation, test-driven-development
- **Context** BASE · PRD §5.1 (templates), §6.7 to §6.13 · ARCHITECTURE.md §6.1
- **Prototype** Wudu (06), Prayer (08), Times (07), Zakat (12), Schools (1.4)
- **Inputs** renderer core
- **Deliverable** template shells `guide`, `prayerSteps`, `prayerTimes`, `zakat`, `schools`; a harness test that renders all 49 lessons and asserts every block's text appears
- **Acceptance criteria**
  - [ ] All 49 render with no per-lesson code
  - [ ] Rendered text equals `plainText()` output for each lesson
- **Tests** component harness
- **Out of scope** live data inside templates (G3)
- **Paths** write: `apps/mobile/src/features/lesson/**`

### Observability

#### G1-38 · Sentry with scrubbing ⬜
- **Owner** analytics-observability · **Reviewer** code-reviewer +sec +arch · **Gate** privacy · **Depends** G0-04 · **Est** 0.5d
- **Skills** observability-and-instrumentation, security-and-hardening
- **Context** BASE · ARCHITECTURE.md §7, §9 · docs/13 SP-5
- **Prototype** none
- **Inputs** Sentry DSN supplied through env at build time (H-11); agents never read it
- **Deliverable** Sentry RN init with `sendDefaultPii: false`, `beforeSend`/`beforeBreadcrumb` scrubbers removing intention, reflection, coordinates, check-in answers; disabled when no DSN
- **Acceptance criteria**
  - [ ] Unit test: an event containing intention text, a reflection note and coordinates comes out scrubbed
- **Tests** unit
- **Out of scope** dashboards
- **Paths** write: `apps/mobile/src/platform/observability/**` (**grant**)

#### G1-39 · Opt-in analytics with typed events ⬜
- **Owner** analytics-observability · **Reviewer** code-reviewer +sec +arch · **Gate** privacy · **Depends** G1-17 · **Est** 1d
- **Skills** observability-and-instrumentation, security-and-hardening
- **Context** BASE · docs/10 §6 · PRD §3 (PostHog), §8 · docs/13 SP-3, SP-4
- **Prototype** none
- **Inputs** `profile.analytics_opt_in`
- **Deliverable** `track(event)` typed from the docs/10 §6 table only (no free-text properties possible); PostHog client created only after opt-in, `$ip` disabled, no person profiles, no session replay
- **Acceptance criteria**
  - [ ] Test: nothing is sent before opt-in; after opt-out the client is shut down
  - [ ] Adding a string property not in the schema is a type error
- **Tests** unit
- **Out of scope** wiring events into screens (G3-28)
- **Paths** write: `apps/mobile/src/platform/analytics/**` (**grant**)

### Docs

#### G1-40 · Docs sync for G1 ⬜
- **Owner** docs-keeper · **Reviewer** code-reviewer · **Gate** none · **Depends** all G1 merges · **Est** 0.5d
- **Skills** documentation-and-adrs, context-engineering
- **Context** BASE
- **Prototype** none
- **Inputs** merged PRs
- **Deliverable** backlog statuses, ADR index, ESSENTIALS key numbers, decision log rows, HUMAN-PENDING refresh
- **Acceptance criteria**
  - [ ] Every merged G1 task marked ✅ with its PR
- **Tests** none
- **Out of scope** code
- **Paths** write: docs

#### G1-41 · Review packets: remaining lessons, Stages 1 to 4 ⬜
- **Owner** content-integrity · **Reviewer** code-reviewer · **Gate** content · **Depends** G1-34 · **Est** 1d
- **Skills** source-driven-development, doubt-driven-development
- **Context** as G1-34
- **Prototype** frames for the non-Essential lessons in Stages 1 to 4
- **Inputs** as G1-34
- **Deliverable** packets for 1.1, 1.2, 1.4, 2.3 to 2.8, 3.1, 3.6, 3.8 to 3.13, 4.1 to 4.5
- **Acceptance criteria**
  - [ ] Same completeness rules as G1-34
- **Tests** packet completeness check
- **Out of scope** signing
- **Paths** write: `docs/review-packets/**`

#### G1-42 · Review packets: Stages 5 to 7, Words, Names, Heart, Schools compared ⬜
- **Owner** content-integrity · **Reviewer** code-reviewer · **Gate** content · **Depends** G1-41 · **Est** 1d
- **Skills** source-driven-development, doubt-driven-development
- **Context** as G1-34
- **Prototype** Prophet1–4, Quran1–2, Year1, Year3–4, Life1, Life3–4, Life6–8, Words, Names, NamesMore, Heart, SchoolsCompare, SchoolsCompare2
- **Inputs** as G1-34
- **Deliverable** remaining lesson packets plus `words.md`, `names.md`, `heart.md`, `schools-compared.md`
- **Acceptance criteria**
  - [ ] 49 lesson packets exist in total; every Name and Word has its Arabic and source listed
- **Tests** packet completeness check
- **Out of scope** signing
- **Paths** write: `docs/review-packets/**`

### Checkpoint G1
- [ ] `pnpm verify:g1` prints `GATE G1: PASS (n/n)` and `verify:g0` still passes
- [ ] All review packets handed to Josh for the scholar (H-04)

---

## G2 · Components

**Exit criteria (`pnpm verify:g2`):**

| Check | Passes when |
|---|---|
| `earlier-gates` | `verify:g0` and `verify:g1` still PASS |
| `frozen-gates` | `git diff --stat g0-complete -- tools/verify CONSTRAINTS.md` is empty |
| `components-81` | Every component named in docs/11 §3 exists in `packages/ui` with `.tsx`, `.stories.tsx`, `.test.tsx` |
| `contract` | Every component follows docs/11 §4 (typed variant unions, `testID`, label rule, pressed/disabled/focus, 44 pt) as checked by lint and a contract test |
| `tokens-only` | No raw hex or magic numbers in `packages/ui` |
| `stories-variants` | Every variant and state listed in docs/11 §3 has a named story |
| `ui-coverage` | `packages/ui` ≥ 80% lines |
| `axe` | Storybook web build: 0 serious or critical violations |
| `visual-baselines` | A baseline exists for every story at 390 and 375 pt, 100% and 200% text |
| `fidelity-approved` | Every component has a prototype vs Storybook side-by-side in `docs/fidelity/components/` and a design-system approval in its PR |
| `tracker` | docs/11: Code, Story, Test ✅ with proof paths for all 81 rows; A11y ✅ or 🟡; summary table matches rows |
| `prototype-issues` | docs/11 §6 issues 1 to 7 handled as described (each has a test or story proving it) |

### G2 packet defaults (apply to G2-03 to G2-31 unless a task says otherwise)
- **Reviewer** code-reviewer +fid +a11y · **Gate** none
- **Skills** frontend-ui-engineering[a11y], test-driven-development, incremental-implementation, git-workflow-and-versioning
- **Context** BASE · docs/11 §3 (the component's row), §4, §5 · docs/03 (tokens, interaction rules) · docs/13 §4.4 (incl. special cases)
- **Deliverable per component** `packages/ui/src/<group>/<Name>/{<Name>.tsx,<Name>.stories.tsx,<Name>.test.tsx}`, exported from `packages/ui`, docs/11 row ticked with proof paths, side-by-side PNG in `docs/fidelity/components/`
- **Tests** component: each variant renders; callbacks fire; disabled blocks; `accessibilityRole`/`Label`/`State` present; 200% text layout snapshot; Arabic elements tagged `ar` and RTL; visual baselines at 4 configs
- **Out of scope** data fetching, navigation, screen layout, any copy not passed in as props
- **Paths** write: `packages/ui/src/<group>/<Name>/**`, the component's docs/11 row, `docs/fidelity/components/<Name>.png`

### Infrastructure

#### G2-01 · Visual regression on Storybook web ⬜
- **Owner** qa-automation · **Reviewer** code-reviewer · **Gate** none · **Depends** G0-08 · **Est** 1d
- **Skills** browser-testing-with-devtools, test-driven-development, constraint-driven-development
- **Context** BASE · docs/13 §4.9 · CONSTRAINTS.md (visual regression)
- **Prototype** none
- **Inputs** Storybook web build
- **Deliverable** Playwright capture of every story at 390 and 375 pt × 100% and 200% text; diff > 0.1% fails until approved; baseline approval flow documented; CI job
- **Acceptance criteria**
  - [ ] A deliberate 1 px change fails the job; approving the baseline makes it pass
- **Tests** the job itself on the 10 primitives
- **Out of scope** prototype screenshots (G0-33)
- **Paths** write: `e2e/visual/**`, CI job (**grant**)

#### G2-02 · axe checks on Storybook web ⬜
- **Owner** accessibility · **Reviewer** code-reviewer · **Gate** none · **Depends** G0-08 · **Est** 0.5d
- **Skills** frontend-ui-engineering[a11y], browser-testing-with-devtools
- **Context** BASE · docs/13 §6 (automated) · docs/03 §8
- **Prototype** none
- **Inputs** Storybook web build
- **Deliverable** axe-core run over every story in CI; serious and critical fail; report artefact
- **Acceptance criteria**
  - [ ] A story with an unlabelled IconButton fails the job
- **Tests** the job itself
- **Out of scope** manual screen-reader scripts (G4-01)
- **Paths** write: `e2e/a11y/**` (**grant**), CI job (**grant**)

### Group A (ui-builder-a): Foundations, Navigation, Learning, Arabic and content blocks

#### G2-03 · Bring the 10 G0 primitives to the full G2 bar ⬜
- **Owner** ui-builder-a · **Depends** G2-01, G2-02 · **Est** 1d · **Prototype** as G0-11 to G0-14 · **Inputs** primitives
- **Components** Text, ArabicText, Button, IconButton, Card, Tag, ProgressBar, TabBar, ScreenHeader, LessonHeader
- **Acceptance criteria**
  - [ ] Every variant and state has a story, baselines at 4 configs, axe clean
  - [ ] Focus ring (3 pt `ring.focus`) on every interactive primitive
- **Paths** add: `packages/ui/src/primitives/**`, `packages/ui/src/navigation/**` (design-system's G0 grant ends; ui-builder-a owns these now)

#### G2-04 · SegmentedProgress, Divider, Chip/ChipGroup ⬜
- **Owner** ui-builder-a · **Depends** G2-03 · **Est** 1d · **Prototype** Quiz (05), lessons, Main (01), Path (03), SchoolsCompare (13) · **Inputs** primitives
- **Acceptance criteria**
  - [ ] Divider uses `border.subtle` only (docs/11 §6 issue 3)
  - [ ] ChipGroup has radio semantics; selected chip takes its school colour from tokens

#### G2-05 · OptionCard and TextArea ⬜
- **Owner** ui-builder-a · **Depends** G2-03 · **Est** 0.5d · **Prototype** Main (01) · **Inputs** primitives
- **Acceptance criteria**
  - [ ] OptionCard selected state 2 pt green with radio role and checked state
  - [ ] TextArea 3 to 5 lines, character limit prop (500 for intention), placeholder from props

#### G2-06 · PhraseBlock ⬜
- **Owner** ui-builder-a · **Reviewer** add +ci · **Depends** G2-03 · **Est** 1d · **Prototype** Wudu (06), Prayer (08), Belief1 (2.1), Life5 (7.5) · **Inputs** ArabicText
- **Acceptance criteria**
  - [ ] Arabic, transliteration, English, optional source line, in that reading order for screen readers (Arabic voice, then the others)
  - [ ] `showArabic=false` hides Arabic and shows the "Show Arabic" reveal, which reveals in place (docs/13 §4.4)
  - [ ] Text renders exactly the props it is given; no transformation of Arabic

#### G2-07 · QuranBlock and QuoteBlock ⬜
- **Owner** ui-builder-a · **Reviewer** add +ci · **Depends** G2-06 · **Est** 0.5d · **Prototype** Prayer (08), Belief2 (2.2), Quran3 (5.7), Year2 (6.2) · **Inputs** ArabicText
- **Acceptance criteria**
  - [ ] Multi-verse with ۝ separators and "Quran 62:9" style reference
  - [ ] Hide-Arabic behaviour identical to PhraseBlock

#### G2-08 · StepCard, ChecklistCard, Callout ⬜
- **Owner** ui-builder-a · **Depends** G2-03 · **Est** 1d · **Prototype** Wudu (06), Worship4 (3.4), Year2 (6.2), Times (07), Prayer (08), Zakat (12) · **Inputs** primitives, Tag
- **Acceptance criteria**
  - [ ] StepCard: number badge, title, count, Essential/Recommended tag, body; announced as "Step 5 of 9, Face, three times, Essential"
  - [ ] Callout tones note and aid (learning-aid disclaimer)

#### G2-09 · KeyPoints, WordLinks, ReflectCard ⬜
- **Owner** ui-builder-a · **Depends** G2-04, G2-05 · **Est** 1d · **Prototype** lesson frames (Key points, Words from this lesson, Reflect) · **Inputs** Chip, TextArea
- **Acceptance criteria**
  - [ ] WordLinks emits `onPressWord(setId, wordId)` (deep link target, not the top of Words)
  - [ ] ReflectCard optional private note with "Only you can see this" style hint passed as a prop

#### G2-10 · NextLessonButton, SectionHeading, LessonTopBar ⬜
- **Owner** ui-builder-a · **Depends** G2-03 · **Est** 0.5d · **Prototype** Lesson (04), Life8 (7.8), lesson frames · **Inputs** Button, Text
- **Acceptance criteria**
  - [ ] LessonTopBar takes `position` and `count` numbers and renders "3 / 4"; no string input (docs/11 §6 issue 2)
  - [ ] SectionHeading exposes header role at levels 2 and 3
  - [ ] NextLessonButton variants: next lesson, check your understanding, end of path

#### G2-11 · DataTable and PrayerStep ⬜
- **Owner** ui-builder-a · **Depends** G2-06 · **Est** 1d · **Prototype** PrayerMore (08b), Life2 (7.2), Prayer (08) · **Inputs** PhraseBlock
- **Acceptance criteria**
  - [ ] DataTable becomes stacked rows at narrow width or ≥ 135% text
  - [ ] PrayerStep: "Step n of 12 · Posture", title, instruction, PhraseBlock(s), school note

#### G2-12 · NextPrayerCard and PrayerTick ⬜
- **Owner** ui-builder-a · **Depends** G2-03 · **Est** 1d · **Prototype** Home (02) · **Inputs** Card, ArabicText
- **Acceptance criteria**
  - [ ] PrayerTick toggles, exposes checked state, label from props ("ʿAsr, 2:24 PM, prayed"); disabled for prayers not yet started with `onPressDisabled` for the toast (docs/11 §6 issue 4)
  - [ ] NextPrayerCard renders entirely from props (no snapshot values inside; docs/11 §6 issue 7); Hanafi ʿAsr description variant; no-location variant

#### G2-13 · ContinueCard, DimensionCard, DhikrCounter ⬜
- **Owner** ui-builder-a · **Depends** G2-03 · **Est** 1d · **Prototype** Home (02) · **Inputs** Card, Tag, ProgressBar
- **Acceptance criteria**
  - [ ] DhikrCounter wraps 10 → 0 and calls an injected haptic callback (docs/13 §4.4)
  - [ ] DimensionCard announces "Islam, Practice, 30 percent"

#### G2-14 · StageAccordion and LessonRow ⬜
- **Owner** ui-builder-a · **Depends** G2-03 · **Est** 1d · **Prototype** Path (03) · **Inputs** Tag
- **Acceptance criteria**
  - [ ] Badge states none / partial / complete; expanded by default, collapsible with expanded state announced
  - [ ] LessonRow states done, now, not started; Essential tag

#### G2-15 · QuizQuestion, AnswerOption, ResultCard ⬜
- **Owner** ui-builder-a · **Depends** G2-04 · **Est** 1d · **Prototype** Quiz (05) · **Inputs** SegmentedProgress, Button
- **Acceptance criteria**
  - [ ] AnswerOption ≥ 56 pt, states idle, correct, wrong, disabled-after-answer; announces the result (docs/13 §4.4)
  - [ ] Wrong state uses `feedback.wrong*` tokens and an icon plus text, never colour alone

#### G2-16 · LessonCompleteToast and SettingsList ⬜
- **Owner** ui-builder-a · **Depends** G2-03 · **Est** 1d · **Prototype** none (NEW) · **Inputs** primitives
- **Acceptance criteria**
  - [ ] LessonCompleteToast respects Reduce Motion (no slide)
  - [ ] SettingsList: grouped rows with toggle, picker and navigation row types; switch role and state

### Group B (ui-builder-b): Four schools, Prayer and tools, Words/Names/Heart, Circle and onboarding, System

#### G2-17 · SchoolDiffCard and SchoolFooter ⬜
- **Owner** ui-builder-b · **Reviewer** add +ci · **Depends** G2-03 · **Est** 1d · **Prototype** Worship2 (3.2), Worship4 (3.4), Year2 (6.2), Zakat (12), PrayerMore (08b) · **Inputs** Tag, Card
- **Acceptance criteria**
  - [ ] Grouped chips when schools agree ("Shafiʿi Hanbali"); user's school row highlighted with its colour and a "Your school" label; no highlight for `unsure`
  - [ ] SchoolFooter text from props only

#### G2-18 · ImamCard and SchoolFilter ⬜
- **Owner** ui-builder-b · **Depends** G2-04 · **Est** 0.5d · **Prototype** Schools (1.4), SchoolsCompare (13), SchoolsCompare2 (13b) · **Inputs** ChipGroup
- **Acceptance criteria**
  - [ ] SchoolFilter All + four, default from props, radio semantics

#### G2-19 · PrayerTimeCard and UnitBlocks ⬜
- **Owner** ui-builder-b · **Depends** G2-03 · **Est** 1d · **Prototype** Times (07) · **Inputs** Card
- **Acceptance criteria**
  - [ ] Next variant outlined gold
  - [ ] UnitBlocks has a text alternative ("4 units, recited silently")

#### G2-20 · QiblahDial ⬜
- **Owner** ui-builder-b · **Reviewer** add +doubt · **Depends** G2-03, G1-07 · **Est** 1d · **Prototype** Qibla · **Inputs** `qiblah.shortestRotation`
- **Acceptance criteria**
  - [ ] Rotates the short way (QB-15) via the domain function; aligned state (green ring + tint); no animation with Reduce Motion
  - [ ] Live region text from props, throttled by the caller (documented in the story)

#### G2-21 · QiblahMiniCard, QiblahStats, ManualDial ⬜
- **Owner** ui-builder-b · **Depends** G2-03 · **Est** 1d · **Prototype** Times (07), Qibla · **Inputs** Card
- **Acceptance criteria**
  - [ ] ManualDial has the adjustable role with increment/decrement actions

#### G2-22 · FastingCard, AvoidTimesList, PrayerStructureTable ⬜
- **Owner** ui-builder-b · **Depends** G2-11 · **Est** 1d · **Prototype** Times (07), PrayerMore (08b) · **Inputs** DataTable
- **Acceptance criteria**
  - [ ] PrayerStructureTable stacks at ≥ 135% text (uses DataTable)

#### G2-23 · NisabCard, ZakatCalculator, RecipientGrid ⬜
- **Owner** ui-builder-b · **Depends** G2-03, G1-11 · **Est** 1d · **Prototype** Zakat (12) · **Inputs** `zakat.parseAmount`, `zakat.result`
- **Acceptance criteria**
  - [ ] ZakatCalculator input accepts digits and one decimal separator; three result states; default 8,000 from props
  - [ ] NisabCard currency and updated date from props

#### G2-24 · WordCard, WordSetHeader, NamesEntryCard, NameCard ⬜
- **Owner** ui-builder-b · **Depends** G2-03 · **Est** 1d · **Prototype** Words (09), Names (09b), NamesMore (09c) · **Inputs** ArabicText
- **Acceptance criteria**
  - [ ] WordCard highlighted state (for deep-link arrival) that respects Reduce Motion
  - [ ] Story renders all 99 NameCards in one FlashList (docs/11 §6 issue 6)

#### G2-25 · HeartStateCard, ViceCard, VirtueCard ⬜
- **Owner** ui-builder-b · **Depends** G2-06 · **Est** 1d · **Prototype** Heart (10), Heart3 (4.3), Heart4 (4.4) · **Inputs** PhraseBlock
- **Acceptance criteria**
  - [ ] HeartStateCard selectable, expands when selected, radio semantics across the four

#### G2-26 · SplashDedication and WelcomeStep ⬜
- **Owner** ui-builder-b · **Reviewer** add founder sign-off on the dedication rendering · **Depends** G2-03 · **Est** 1d · **Prototype** Splash (00), Main (01) · **Inputs** ArabicText, Button
- **Acceptance criteria**
  - [ ] Dedication text and Arabic from props; loading bar static under Reduce Motion
  - [ ] WelcomeStep shell: "Step n of 3", Back, content slot

#### G2-27 · TourOverlay and TourStartList ⬜
- **Owner** ui-builder-b · **Depends** G2-03, G0-14 · **Est** 1d · **Prototype** TourBody, Tour (01b), TourMonths (01c), TourRefresh (01d) · **Inputs** TabBar
- **Acceptance criteria**
  - [ ] One component, three profiles via props; tab highlight; Back/Next/Skip; tapping a tab jumps to its stop
  - [ ] Lesson count is a prop (docs/11 §6 issue 1)

#### G2-28 · MentorCard, AskTeacherCard, NearYouList ⬜
- **Owner** ui-builder-b · **Depends** G2-03 · **Est** 1d · **Prototype** Circle (11) · **Inputs** Card, Button
- **Acceptance criteria**
  - [ ] No placeholder strings in any story; MentorCard ships the "Find a mentor" state (docs/11 §6 issue 5)
  - [ ] NearYouList rows: Friday prayer and new-Muslim circle, name · time

#### G2-29 · PermissionPrompt and PlacePicker ⬜
- **Owner** ui-builder-b · **Reviewer** add +sec · **Depends** G2-03 · **Est** 1d · **Prototype** none (NEW) · **Inputs** Button
- **Acceptance criteria**
  - [ ] PermissionPrompt variants location, motion, notifications; copy from props
  - [ ] PlacePicker searches a list passed as props (no network inside)

#### G2-30 · EmptyState, ErrorInline, OfflineBanner, Skeleton ⬜
- **Owner** ui-builder-b · **Depends** G2-03 · **Est** 1d · **Prototype** none (NEW) · **Inputs** primitives
- **Acceptance criteria**
  - [ ] Skeleton line and card; static under Reduce Motion
  - [ ] ErrorInline has a retry action with a label

#### G2-31 · Toast, ConfirmSheet, ReportIssueSheet, ShareCard ⬜
- **Owner** ui-builder-b · **Reviewer** add +sec (ReportIssueSheet) · **Depends** G2-05 · **Est** 1d · **Prototype** none (NEW) · **Inputs** TextArea, Button
- **Acceptance criteria**
  - [ ] ConfirmSheet destructive variant; focus moves into the sheet and back
  - [ ] ReportIssueSheet emits `{lessonId, blockId, message}` only; 1000-char limit
  - [ ] ShareCard renders a guide step as an image-ready view from props

### Close-out

#### G2-32 · Accessibility sweep of all 81 ⬜
- **Owner** accessibility · **Reviewer** code-reviewer · **Gate** none · **Depends** G2-03 to G2-31 · **Est** 1d
- **Skills** frontend-ui-engineering[a11y], browser-testing-with-devtools
- **Context** BASE · docs/13 §4.4, §6 · docs/03 §8
- **Prototype** none
- **Inputs** Storybook
- **Deliverable** checklist per component in its docs/11 row; fixes sent back to the owning builder as tasks
- **Acceptance criteria**
  - [ ] axe clean; 200% stories clean; Reduce Motion honoured; A11y column ✅ or 🟡 with the reason (device checks wait for G4)
- **Tests** existing suites
- **Out of scope** on-device VoiceOver (G4-01)
- **Paths** write: docs/11 A11y column

#### G2-33 · Tracker audit and docs/11 §6 close-out ⬜
- **Owner** docs-keeper (with design-system for §6) · **Reviewer** code-reviewer · **Gate** none · **Depends** G2-32 · **Est** 0.5d
- **Skills** documentation-and-adrs, context-engineering
- **Context** BASE · docs/11 §1, §2, §6
- **Prototype** none
- **Inputs** merged PRs
- **Deliverable** docs/11 summary table recomputed from rows; each §6 issue linked to the test or story that proves it; backlog statuses
- **Acceptance criteria**
  - [ ] Summary matches rows; no ✅ without a proof path
- **Tests** none
- **Out of scope** code
- **Paths** write: docs/11, docs/backlog.md

### Checkpoint G2
- [ ] `pnpm verify:g2` prints `GATE G2: PASS (n/n)`; G0 and G1 still pass
- [ ] docs/11 summary table printed

---

## G3 · Screens

**Exit criteria (`pnpm verify:g3`):**

| Check | Passes when |
|---|---|
| `earlier-gates` | `verify:g0` to `verify:g2` still PASS |
| `frozen-gates` | `git diff --stat g0-complete -- tools/verify CONSTRAINTS.md` is empty |
| `typecheck` / `lint` / `test` | Exit 0 |
| `routes` | Every route in PRD §4.2 exists; route files ≤ 40 lines with no logic (lint) |
| `ui-only` | No style objects with colour, font, border or spacing literals in `apps/mobile` (screens compose `packages/ui`) |
| `states` | Every screen with remote or location data has tests for loading, empty, error and offline using docs/09 §7 copy |
| `ac-map` | Every AC ID in `docs/acceptance.md` maps to a test or Maestro step that passes |
| `e2e-ios` | Maestro E2E-1 to E2E-8 pass on the iOS simulator (summary printed). iOS only (H-01) |
| `deviations` | Each PRD §9 deviation 1 to 12 has a passing test |
| `copy` | All UI strings from `en.json`; no em dash; no placeholder text in the app bundle |
| `notifications` | NT suite passes and the debug screen's scheduled list (from the simulator) shows ≤ 60 correct entries |
| `fidelity` | Every screen has an approved prototype vs app side-by-side in `docs/fidelity/screens/` |
| `not-signed` | No ReviewRecord is marked signed by an agent |

### G3 packet defaults (screens tasks, unless a task says otherwise)
- **Reviewer** code-reviewer +fid +a11y · **Gate** none
- **Skills** frontend-ui-engineering[a11y], incremental-implementation, test-driven-development, git-workflow-and-versioning
- **Context** BASE · the PRD §6 section named · docs/acceptance.md (that section's AC IDs) · docs/09 §7 copy · docs/11 (components used)
- **Deliverable** thin route file in `apps/mobile/app/`, screen and hooks in `apps/mobile/src/features/<feature>/`, data through repositories and query hooks only, all states, a Maestro step for the main path (with qa-automation), side-by-side PNG in `docs/fidelity/screens/`
- **Tests** integration tests with mocked repositories and platform wrappers; states; 200% text; each AC ID named in a test title
- **Out of scope** new components (request one from ui-builder-a/b), domain logic changes (request from the owner), copy changes (content-writer)
- **Paths** write: `apps/mobile/app/<routes>`, `apps/mobile/src/features/<feature>/**`

### Shell and shared data

#### G3-01 · Route map, tabs and deep links ⬜
- **Owner** screens-learn · **Depends** G2 complete · **Est** 1d · **Prototype** Home (02) tab bar · **Inputs** TabBar
- **Context** add PRD §4.1, §4.2 · ARCHITECTURE.md §4.1
- **Deliverable** every route in PRD §4.2 as a thin file (placeholder screens render an EmptyState until their task lands); tab layout; `usool://` scheme and `https://usool.app/l/*`, `/p/*` link config (associated domains wait for H-13)
- **Acceptance criteria**
  - [ ] Every route reachable in a test; unknown lesson id shows an EmptyState
  - [ ] Partner link `/p/{slug}` stores only the partner slug

#### G3-02 · Prayer times query hooks ⬜
- **Owner** prayer-sensors · **Reviewer** code-reviewer +sec +doubt · **Gate** privacy · **Depends** G1-01, G1-18, G1-25 · **Est** 1d · **Prototype** Times (07)
- **Skills** test-driven-development, source-driven-development, performance-optimization
- **Context** BASE · ARCHITECTURE.md §5.1 · PRD §6.3, §6.10 · docs/09 §8
- **Inputs** cache repos, api-client, domain
- **Deliverable** `usePrayerTimes(area, method, school)`: SQLite cache → Edge Function (both ʿAsr schools) → adhan for gaps; 30-day window rolled daily; at most one network call per day per area; drift > 5 min emits a Sentry warning with area key and method only
- **Acceptance criteria**
  - [ ] Offline first launch returns device times marked `source=device`
  - [ ] Cache hit makes zero network calls
- **Tests** integration with mocked client and clock
- **Out of scope** UI
- **Paths** write: `apps/mobile/src/features/prayer/data/**`

#### G3-03 · Location permission flow and city picker data ⬜
- **Owner** prayer-sensors · **Reviewer** code-reviewer +sec +arch · **Gate** privacy · **Depends** G1-10, G2-29 · **Est** 1d · **Prototype** Home (02) no-location state
- **Skills** source-driven-development, test-driven-development
- **Context** BASE · docs/10 §2.2 · docs/09 §7.5 · PRD §6.3 first-run, §8 store compliance · ARCHITECTURE.md §10 (location denied)
- **Inputs** platform wrappers, PermissionPrompt, PlacePicker
- **Deliverable** in-context location flow (pre-prompt, then system dialog; never on launch); offline city list for PlacePicker (source and licence in an ADR line); profile `location_mode`, `place_name`, `lat`, `lon`, `timezone` written; iOS purpose strings from docs/09 §7.5
- **Acceptance criteria**
  - [ ] Declining shows the city picker and never re-asks automatically
  - [ ] Toronto is never assumed silently in a production build
- **Tests** integration with mocked permission results
- **Out of scope** compass permission (G3-18)
- **Paths** write: `apps/mobile/src/platform/location/**`, `apps/mobile/src/features/location/**`, `apps/mobile/app.config.ts` (purpose strings, **grant**)

### Learn screens (screens-learn)

#### G3-04 · Startup sequence and Opening ⬜
- **Owner** screens-learn · **Reviewer** add founder (dedication) · **Gate** founder · **Depends** G3-01, G1-14, G1-35, G3-02 · **Est** 1d · **Prototype** Splash (00)
- **Context** add PRD §6.0 · ARCHITECTURE.md §4.4 · docs/09 §7.1
- **Deliverable** Opening rendered with no awaits before first paint; parallel startup steps; routing rule from `opening.routeAt`; shows again after > 30 min in background
- **Acceptance criteria**
  - [ ] All PRD §6.0 ACs (shown every cold launch, never twice within 30 min, dedication exact, VoiceOver order, tap after 0.5 s)
  - [ ] Offline advances at 2 s; Reduce Motion static bar

#### G3-05 · Welcome, one step per screen ⬜
- **Owner** screens-learn · **Depends** G3-01, G1-17 · **Est** 1d · **Prototype** Main (01)
- **Context** add PRD §6.1 · docs/09 §7.2 · docs/10 §2.1
- **Deliverable** three Welcome steps, "What's this?" opens 1.4 in a sheet and returns, writes profile fields
- **Acceptance criteria**
  - [ ] All PRD §6.1 ACs; school note changes with the chip; intention ≤ 500 chars, stored on device only

#### G3-06 · Quick tour ⬜
- **Owner** screens-learn · **Depends** G3-05, G1-14 · **Est** 1d · **Prototype** Tour (01b), TourMonths (01c), TourRefresh (01d), TourBody
- **Context** add PRD §6.2 · docs/09 §7.3 · docs/10 §3
- **Deliverable** tour screen for three profiles over simulated tab previews; Skip; finish stop with start lessons and "Go to Today"; replay from Today "?"
- **Acceptance criteria**
  - [ ] All PRD §6.2 ACs; the lesson count comes from the content pack (49)

#### G3-07 · Today: header, next prayer and prayer ticks ⬜
- **Owner** screens-learn · **Depends** G3-02, G3-03, G1-17 · **Est** 1d · **Prototype** Home (02)
- **Context** add PRD §6.3 · docs/09 §7.4
- **Deliverable** header (greeting with Hijri, "?", Circle, Settings gear), NextPrayerCard wired, tappable ticks with 5 s undo, not-started toast, midnight reset
- **Acceptance criteria**
  - [ ] Times equal the Prayer tab's; ticks persist and reset at local midnight; renders ≤ 300 ms from cache (integration timing test)

#### G3-08 · Today: Continue, dimensions, remembrance and moments ⬜
- **Owner** screens-learn · **Depends** G3-07, G1-12 · **Est** 1d · **Prototype** Home (02)
- **Context** add PRD §6.3 · docs/10 §3, §4, §5.3 · docs/09 §7.4
- **Deliverable** ContinueCard, three DimensionCards, DhikrCounter with haptic, first-run no-location card, welcome-back line (> 7 days), Friday card, first prayer and Essentials-done moments (once each, via `kv`)
- **Acceptance criteria**
  - [ ] Counter resets at local midnight; moments never repeat; no guilt or streak language

#### G3-09 · The Path ⬜
- **Owner** screens-learn · **Depends** G3-01, G1-12 · **Est** 1d · **Prototype** Path (03)
- **Context** add PRD §6.4 · docs/09 §1.1
- **Deliverable** Path screen with filter chips (default by start point, persisted), StageAccordions, LessonRows
- **Acceptance criteria**
  - [ ] All PRD §6.4 ACs; state updates on return from a lesson; back restores scroll position

#### G3-10 · Lesson screen on real components ⬜
- **Owner** screens-learn · **Depends** G1-37, G2 complete · **Est** 1d · **Prototype** Lesson (04) and lesson frames
- **Context** add PRD §6.5 · docs/09 §2
- **Deliverable** registry swapped to G2 block components; LessonTopBar (derived position, fixes "2 / 4"), LessonHeader, Show Arabic (setting + per-block reveal), user's school highlight in SchoolDiffCard, SchoolFooter
- **Acceptance criteria**
  - [ ] 49 lessons render with no per-lesson layout code; 200% text without overlap; Arabic read with Arabic voice

#### G3-11 · Lesson progress, completion, words, reflect and report ⬜
- **Owner** screens-learn · **Reviewer** add +sec (report) · **Gate** privacy · **Depends** G3-10, G1-24 · **Est** 1d · **Prototype** lesson frames
- **Context** add PRD §6.5, §5.2 · docs/09 §7.10
- **Deliverable** `in_progress` + `last_block_id` on scroll, `completed` on final button, LessonCompleteToast, KeyPoints, WordLinks deep links, ReflectCard private note, NextLessonButton logic, ReportIssueSheet → `report-content`
- **Acceptance criteria**
  - [ ] Report sends lesson id, block id, content version, message, app version only (asserted on the request)

#### G3-12 · Check-in screen ⬜
- **Owner** screens-learn · **Depends** G3-10, G1-13, G1-27 · **Est** 1d · **Prototype** Quiz (05)
- **Context** add PRD §6.6
- **Deliverable** check-in route driven by `checkin.reduce`, attempts saved, results, Try again
- **Acceptance criteria**
  - [ ] All PRD §6.6 ACs; verdicts announced to screen readers

### Practice screens (screens-practice)

#### G3-13 · Wudu guide and guide mode ⬜
- **Owner** screens-practice · **Depends** G3-10 · **Est** 1d · **Prototype** Wudu (06)
- **Context** add PRD §6.7
- **Deliverable** guide template screen for 3.3 (and 3.4); "Step through it" one-step-per-screen view with keep-awake
- **Acceptance criteria**
  - [ ] 9 steps with the right tags and counts; dua Arabic byte-equal to reviewed content; keep-awake restored on exit

#### G3-14 · How to pray and the "pray now" bridge ⬜
- **Owner** screens-practice · **Depends** G3-10, G3-02 · **Est** 1d · **Prototype** Prayer (08)
- **Context** add PRD §6.8 · docs/10 §3.1
- **Deliverable** prayerSteps template for 3.5; bridge shown at the end when a prayer is in its time
- **Acceptance criteria**
  - [ ] 12 steps in order with exact text; al-Fatihah and al-Ikhlas from the verified snapshot

#### G3-15 · Large-steps mode ⬜
- **Owner** screens-practice · **Depends** G3-14 · **Est** 1d · **Prototype** none (NEW)
- **Context** add PRD §6.8 (large steps)
- **Deliverable** `/lesson/3.5/large-steps`: one step per screen, transliteration 24 pt, Arabic optional, tap anywhere to advance, keep-awake, no tab bar; exit to Today offering "Mark {prayer} as prayed"
- **Acceptance criteria**
  - [ ] Keep-awake on during, restored after; mark-prayed offer only inside the prayer's time

#### G3-16 · Prayer reference ⬜
- **Owner** screens-practice · **Depends** G3-10 · **Est** 0.5d · **Prototype** PrayerMore (08b)
- **Context** add PRD §6.9
- **Deliverable** 3.6 screen with PrayerStructureTable
- **Acceptance criteria**
  - [ ] Table becomes stacked rows at ≥ 135% text

#### G3-17 · Prayer tab ⬜
- **Owner** screens-practice · **Depends** G3-02, G3-03 · **Est** 1d · **Prototype** Times (07)
- **Context** add PRD §6.10 · docs/09 §8
- **Deliverable** Prayer tab (also lesson 3.7) with times, QiblahMiniCard, FastingCard, avoid times, checklist, method footnote, "Mark this lesson as learned"
- **Acceptance criteria**
  - [ ] All four states (loading skeleton, no location, API error with cache, API error without cache); Toronto 29 Nov 2026 equals the prototype

#### G3-18 · Compass heading, orientation and haptics ⬜
- **Owner** prayer-sensors · **Reviewer** code-reviewer +doubt +sec · **Gate** privacy · **Depends** G1-07, G1-10 · **Est** 1d · **Prototype** Qibla
- **Skills** source-driven-development, performance-optimization, test-driven-development
- **Context** BASE · PRD §6.11 · ARCHITECTURE.md §5.3 · docs/10 §2.2 (motion) · docs/09 §7.5, §7.7 (compass errors)
- **Inputs** heading wrapper, qiblah domain
- **Deliverable** `useQiblahHeading()`: `trueHeading` preferred, `magHeading` fallback with a note, low-pass α 0.25, orientation corrected, UI at ≤ 30 fps, screen-reader announcements at most every 2 s and only on ≥ 5° change, one light haptic per alignment; motion pre-prompt; failure states (denied, none after 3 s, unavailable)
- **Acceptance criteria**
  - [ ] Haptic fires once per alignment (test with a mocked heading stream)
  - [ ] Listener stops when the screen loses focus
- **Tests** hook tests with mocked streams
- **Out of scope** screen layout
- **Paths** write: `apps/mobile/src/platform/heading/**`, `apps/mobile/src/features/qiblah/data/**`

#### G3-19 · Qiblah screen ⬜
- **Owner** screens-practice · **Depends** G3-18, G3-03 · **Est** 1d · **Prototype** Qibla
- **Context** add PRD §6.11
- **Deliverable** qiblah screen with QiblahDial, offset text, QiblahStats, buttons, manual dial, tips
- **Acceptance criteria**
  - [ ] Toronto → 54.6°, 10,496 km; works with location off using the chosen city; manual dial works with the sensor off

#### G3-20 · Zakah ⬜
- **Owner** screens-practice · **Depends** G3-10, G1-23 · **Est** 1d · **Prototype** Zakat (12)
- **Context** add PRD §6.12 · docs/09 §7.7 (`error.nisabFailed`), §8
- **Deliverable** zakat template for 3.9 with live nisab (12 h cache), currency from region or Settings, calculator, disclaimer
- **Acceptance criteria**
  - [ ] ZK values reproduce in the UI; nisab failure shows the last value and date

#### G3-21 · Four schools and Schools compared ⬜
- **Owner** screens-practice · **Depends** G3-10 · **Est** 1d · **Prototype** Schools (1.4), SchoolsCompare (13), SchoolsCompare2 (13b)
- **Context** add PRD §6.13
- **Deliverable** 1.4 with ImamCards; `/schools/compare/[1|2]` with SchoolFilter defaulting to the user's school
- **Acceptance criteria**
  - [ ] Filter shows only rows that include the chosen school; content test that every compared issue appears in some lesson's schoolDiff

#### G3-22 · Words and the 99 Names ⬜
- **Owner** screens-practice · **Depends** G3-01 · **Est** 1d · **Prototype** Words (09), Names (09b), NamesMore (09c)
- **Context** add PRD §6.14
- **Deliverable** Words tab, `/words/[setId]#[wordId]` deep link with scroll-to and highlight, `/words/names` FlashList with jump-to-number (1 to 99)
- **Acceptance criteria**
  - [ ] All 58 words and 99 Names in prototype order and wording; deep link highlights the word

#### G3-23 · Heart ⬜
- **Owner** screens-practice · **Depends** G3-01, G1-17 · **Est** 0.5d · **Prototype** Heart (10)
- **Context** add PRD §6.15
- **Deliverable** Heart tab with selectable state (saves `heart_checkin`), vices, virtues, link to Stage 4
- **Acceptance criteria**
  - [ ] No score and no history shown

#### G3-24 · Circle ⬜
- **Owner** screens-practice · **Reviewer** add +sec · **Gate** privacy · **Depends** G1-15, G1-20, G3-03 · **Est** 1d · **Prototype** Circle (11)
- **Context** add PRD §6.16 · docs/09 §7.7, §7.8
- **Deliverable** Circle with mentor section (partner from link or "Find a mentor"), Ask a teacher sheet filtered by school (opens in browser), Near you within 50 km, "Tell us" mailto, empty states
- **Acceptance criteria**
  - [ ] No placeholder text ever; only rows verified within 12 months; works with zero partners (H-12 may still be open)

#### G3-25 · Settings: prayer times and reminders ⬜
- **Owner** screens-practice · **Depends** G3-03, G3-27 · **Est** 1d · **Prototype** none (NEW)
- **Context** add PRD §6.17 · docs/09 §7.9
- **Deliverable** Location, calculation method, ʿAsr school override, per-prayer reminders, quiet hours
- **Acceptance criteria**
  - [ ] Every change applies immediately; notifications rescheduled within 1 s

#### G3-26 · Settings: learning, zakah, privacy and about ⬜
- **Owner** screens-practice · **Reviewer** add +sec, founder (About) · **Gate** founder · **Depends** G3-25, G1-19, G1-39 · **Est** 1d · **Prototype** none (NEW)
- **Context** add PRD §6.17 · docs/09 §7.9
- **Deliverable** school (reopens Welcome step 2), starting point, Show Arabic, replay tour, currency, analytics toggle, Export my data (share sheet), Reset progress (ConfirmSheet), About (dedication, how content is checked, share, licences, version)
- **Acceptance criteria**
  - [ ] Reset clears everything except the analytics choice and shows Welcome next launch
  - [ ] About's book attribution follows H-08 (Sandala decision); `{reviewer}` filled only once H-04 is answered

#### G3-27 · Notification scheduling, permission and debug screen ⬜
- **Owner** prayer-sensors · **Reviewer** code-reviewer +doubt +sec · **Gate** privacy · **Depends** G1-06, G1-18, G3-02 · **Est** 1d · **Prototype** none
- **Skills** test-driven-development, source-driven-development
- **Context** BASE · PRD §7.2 · ARCHITECTURE.md §5.2 · docs/10 §2.2, §5.2 · docs/09 §7.5, §7.6
- **Inputs** plan and diff, notifications wrapper
- **Deliverable** scheduler that applies `diff` to the OS and `notification_schedule`; triggers (daily first open, location, method, school, prefs, timezone change); permission pre-prompt after the first marked prayer or finished wudu guide; tap opens Today; dev-only debug screen listing scheduled notifications
- **Acceptance criteria**
  - [ ] Unchanged prefs cause no OS calls (NT-3 end to end)
  - [ ] Debug screen excluded from production builds
- **Tests** integration with a mocked OS scheduler
- **Out of scope** learning nudges and Friday reminder UI beyond the toggle (P2 unless Josh asks)
- **Paths** write: `apps/mobile/src/platform/notifications/**`, `apps/mobile/src/features/notifications/**`

#### G3-28 · Wire analytics events ⬜
- **Owner** analytics-observability · **Reviewer** code-reviewer +sec · **Gate** privacy · **Depends** G1-39 and the screens it touches · **Est** 1d · **Prototype** none
- **Skills** observability-and-instrumentation, security-and-hardening
- **Context** BASE · docs/10 §6
- **Inputs** typed `track()`
- **Deliverable** every event in docs/10 §6 fired from the right place; tour finish opt-in line
- **Acceptance criteria**
  - [ ] Event map test: each docs/10 §6 event has exactly one call site; nothing fires before opt-in
- **Tests** integration
- **Out of scope** dashboards (G4-17)
- **Paths** write: call sites in features (**grant**, one line each), `apps/mobile/src/platform/analytics/**`

### End-to-end, audits and beta

#### G3-29 · Maestro setup, E2E-1 and E2E-7 ⬜
- **Owner** qa-automation · **Reviewer** code-reviewer · **Gate** none · **Depends** G3-04 to G3-09, H-02 (Maestro) · **Est** 1d · **Prototype** Splash, Main, Tour, Home, Path
- **Skills** test-driven-development, debugging-and-error-recovery, ci-cd-and-automation
- **Context** BASE · docs/13 §4.8
- **Inputs** dev build, mocked location (Toronto) and clock
- **Deliverable** `e2e/` Maestro config, test build profile with mock hooks (location, time, heading), E2E-1 and E2E-7; CI smoke job
- **Acceptance criteria**
  - [ ] Both pass on the iOS simulator three runs in a row (no flakes)
- **Tests** Maestro
- **Out of scope** other journeys
- **Paths** write: `e2e/**`

#### G3-30 · E2E-2 and E2E-3 ⬜
- **Owner** qa-automation · **Depends** G3-29, G3-12 to G3-15 · **Est** 1d · other fields as G3-29
- **Acceptance criteria**
  - [ ] E2E-2 (learn and do, mock time inside ʿAsr) and E2E-3 (check-in) pass three runs in a row

#### G3-31 · E2E-4 and E2E-5 ⬜
- **Owner** qa-automation · **Depends** G3-29, G3-19, G3-17, G3-22 · **Est** 1d · other fields as G3-29
- **Acceptance criteria**
  - [ ] E2E-4 (mocked heading 0→60°) and E2E-5 (airplane mode relaunch) pass three runs in a row

#### G3-32 · E2E-6 and E2E-8 ⬜
- **Owner** qa-automation · **Depends** G3-29, G3-25, G3-26, G3-22 · **Est** 1d · other fields as G3-29
- **Acceptance criteria**
  - [ ] E2E-6 (settings) and E2E-8 (deep links) pass three runs in a row on the iOS simulator

#### G3-33 · AC-to-test map audit ⬜
- **Owner** spec-steward · **Reviewer** code-reviewer · **Gate** none · **Depends** G3-01 to G3-32 · **Est** 0.5d · **Prototype** all screen frames
- **Skills** spec-driven-development
- **Context** BASE · docs/acceptance.md · PRD §6
- **Inputs** test reports
- **Deliverable** `docs/acceptance.md` with every AC ID linked to its passing test or Maestro step; gaps sent back as tasks
- **Acceptance criteria**
  - [ ] Zero unmapped ACs
- **Tests** the `ac-map` check
- **Out of scope** writing tests
- **Paths** write: `docs/acceptance.md`

#### G3-34 · PRD §9 deviations audit ⬜
- **Owner** spec-steward · **Reviewer** code-reviewer · **Gate** none · **Depends** G3-33 · **Est** 0.5d · **Prototype** all screen frames
- **Skills** spec-driven-development
- **Context** BASE · PRD §9 · docs/fidelity/screens
- **Inputs** fidelity screenshots
- **Deliverable** each deviation 1 to 12 linked to its proving test; any other prototype difference found filed as a bug or as a proposed deviation for Josh (HUMAN-PENDING)
- **Acceptance criteria**
  - [ ] 12/12 proven; unlisted differences either fixed or in HUMAN-PENDING
- **Tests** the `deviations` check
- **Out of scope** fixing
- **Paths** write: `docs/acceptance.md`

#### G3-35 · Copy sweep ⬜
- **Owner** qa-automation · **Reviewer** code-reviewer · **Gate** none · **Depends** G3-26 · **Est** 0.5d · **Prototype** none
- **Skills** constraint-driven-development
- **Context** BASE · CLAUDE.md §6 · docs/09 §3
- **Inputs** app bundle
- **Deliverable** bundle scan for em dashes, placeholders (`[`, `TBD`, `Lorem`, `TODO`) and inline strings; issues routed to owners
- **Acceptance criteria**
  - [ ] Clean scan
- **Tests** the `copy` check
- **Out of scope** wording changes
- **Paths** write: `tools/constraints/**` (scan only, no threshold changes)

#### G3-36 · Screen fidelity review ⬜
- **Owner** design-system · **Reviewer** code-reviewer · **Gate** none · **Depends** all screens · **Est** 1d · **Prototype** all 64 frames
- **Skills** frontend-ui-engineering[a11y]
- **Context** BASE · docs/13 §4.9, §10 (Fidelity) · PRD §9
- **Inputs** app screenshots at 390 and 375 pt
- **Deliverable** approved side-by-side for every screen in `docs/fidelity/screens/`; diffs filed as P2/P3 bugs; baselines approved
- **Acceptance criteria**
  - [ ] Every screen approved or has an open bug
- **Tests** the `fidelity` check
- **Out of scope** fixing
- **Paths** write: `docs/fidelity/**`

#### G3-37 · Closed beta build on TestFlight ⬜
- **Owner** release-devops · **Reviewer** code-reviewer +sec · **Gate** founder · **Depends** H-09, H-10, H-11 and whatever is merged by 3 Jan · **Est** 1d · **Prototype** none
- **Skills** ci-cd-and-automation, shipping-and-launch
- **Context** BASE · ARCHITECTURE.md §8 · docs/13 §12.1, §13 · docs/02 §4 (beta 5 Jan)
- **Inputs** Apple Developer account, App Store Connect app record, EAS project (all Josh)
- **Deliverable** `eas.json` preview/staging profiles (production in G4-11), staging build uploaded to TestFlight internal testing, beta notes
- **Acceptance criteria**
  - [ ] Build installs on a device from TestFlight; no secrets in the IPA (SP-1 quick scan)
  - [ ] Beta only goes to testers once the 12 Essentials are scholar-signed (QA §12.1) or Josh decides otherwise in writing
- **Tests** SP-1 scan
- **Out of scope** store submission
- **Paths** write: `eas.json`, `.github/**`

#### G3-38 · Docs sync for G3 ⬜
- **Owner** docs-keeper · **Reviewer** code-reviewer · **Gate** none · **Depends** all G3 merges · **Est** 0.5d · **Prototype** none
- **Skills** documentation-and-adrs, context-engineering
- **Context** BASE
- **Inputs** merged PRs
- **Deliverable** backlog statuses, docs/11 tracker, CLAUDE.md commands (`pnpm e2e`), decision log, HUMAN-PENDING refresh
- **Acceptance criteria**
  - [ ] Every merged G3 task ✅ with its PR
- **Tests** none
- **Out of scope** code
- **Paths** write: docs

### Checkpoint G3
- [ ] `pnpm verify:g3` prints `GATE G3: PASS (n/n)`; G0 to G2 still pass

---

## G4 · Hardening and launch readiness

**Exit criteria (`pnpm verify:g4`):**

| Check | Passes when |
|---|---|
| `earlier-gates` | `verify:g0` to `verify:g3` still PASS |
| `frozen-gates` | `git diff --stat g0-complete -- tools/verify CONSTRAINTS.md` is empty |
| `a11y-automated` | axe clean; RN accessibility prop tests pass |
| `a11y-scripts` | `docs/a11y-scripts.md` has A11Y-1 to A11Y-6; every automatable step has a passing automated test |
| `text-and-motion` | Every screen has a passing 200% text test and a Reduce Motion test |
| `perf` | `docs/perf-report.md` records every budget in CONSTRAINTS.md, measured on release builds on the iPhone SE (3rd gen) simulator profile, the budget device for the iOS-only MVP, all within budget |
| `bundle-size` | JS bundle ≤ 6 MB, download ≤ 60 MB |
| `security` | SP-1 to SP-8 pass or are documented with evidence |
| `privacy-docs` | `docs/threat-model.md` and `docs/privacy.md` complete (no TODO) |
| `review-packets` | `docs/review-packets/` has 49 lesson packets plus check-ins, Words and Names, each listing every Arabic block, reference and ruling with its source |
| `release` | EAS preview, staging and production profiles exist; staging build succeeded; store metadata files exist; `docs/runbook-release.md` has a tested rollback |
| `launch-readiness` | Every docs/13 §12.2 item in `docs/LAUNCH-READINESS.md` is DONE, or HUMAN-PENDING with owner and date; nothing else open |
| `bugs` | Open P0 = 0 and P1 = 0 |
| `not-signed` | No ReviewRecord signed by an agent |

### G4-01 · Screen-reader scripts and automation ⬜
- **Owner** accessibility · **Reviewer** code-reviewer · **Gate** none · **Depends** G3 complete · **Est** 1d
- **Skills** frontend-ui-engineering[a11y], browser-testing-with-devtools
- **Context** BASE · docs/13 §6 · PRD §2 (WCAG 2.2 AA)
- **Prototype** none
- **Inputs** app, Maestro
- **Deliverable** `docs/a11y-scripts.md` with A11Y-1 to A11Y-6 step by step for VoiceOver; every step that can be automated (focus order, labels, announcements) automated in component or Maestro tests; the rest marked for the human device run (H-19)
- **Acceptance criteria**
  - [ ] Each script step is marked automated (with test name) or manual
- **Tests** new a11y tests
- **Out of scope** physical-device runs
- **Paths** write: `docs/a11y-scripts.md` (**grant**), tests anywhere

### G4-02 · 200% text and Reduce Motion on every screen ⬜
- **Owner** accessibility · **Reviewer** code-reviewer · **Gate** none · **Depends** G3 complete · **Est** 1d
- **Skills** frontend-ui-engineering[a11y]
- **Context** BASE · docs/13 §6 · CLAUDE.md §5
- **Prototype** none
- **Inputs** screens
- **Deliverable** one 200% text test and one Reduce Motion test per screen; fixes routed to owners
- **Acceptance criteria**
  - [ ] No truncation, overlap or horizontal scroll at 200%; Opening bar, dial and toasts static with Reduce Motion
- **Tests** integration
- **Out of scope** visual baselines
- **Paths** write: tests

### G4-03 · Startup performance on release builds ⬜
- **Owner** performance · **Reviewer** code-reviewer · **Gate** none · **Depends** G3 complete · **Est** 1d
- **Skills** performance-optimization, observability-and-instrumentation
- **Context** BASE · docs/13 §2, §8 · ARCHITECTURE.md §4.4
- **Prototype** none
- **Inputs** release builds
- **Deliverable** `docs/perf-report.md` section: cold start → Opening painted, Opening → Today interactive, warm start; 5 runs each, medians; iPhone SE (3rd gen) simulator profile (budget device for the iOS-only MVP)
- **Acceptance criteria**
  - [ ] ≤ 1.0 s and ≤ 3.0 s, or a fix task opened and completed
- **Tests** perf scripts in `tools/perf/` (**grant**)
- **Out of scope** physical device numbers (H-19)
- **Paths** write: `docs/perf-report.md`, `tools/perf/**`

### G4-04 · Lesson, scroll, memory and reschedule performance ⬜
- **Owner** performance · **Reviewer** code-reviewer · **Gate** none · **Depends** G4-03 · **Est** 1d
- **Skills** performance-optimization
- **Context** BASE · docs/13 §8
- **Prototype** none
- **Inputs** release builds
- **Deliverable** lesson open (5.4 and the walkthrough), scroll fps (99 Names, Words, 5.4, Schools compared), memory after 10 minutes, notification rescheduling time; battery method written for the device run
- **Acceptance criteria**
  - [ ] Lesson open ≤ 300 ms; ≥ 55 fps p90; memory growth ≤ 20%; reschedule < 1 s
- **Tests** perf scripts
- **Out of scope** battery on hardware (H-19)
- **Paths** write: `docs/perf-report.md`, `tools/perf/**`

### G4-05 · Bundle and app size budget ⬜
- **Owner** performance · **Reviewer** code-reviewer +arch · **Gate** none · **Depends** G3 complete · **Est** 0.5d
- **Skills** performance-optimization, ci-cd-and-automation
- **Context** BASE · docs/13 §2 · PRD §2 (app size)
- **Prototype** none
- **Inputs** builds
- **Deliverable** CI bundle-size job reading the budget from CONSTRAINTS.md; size report
- **Acceptance criteria**
  - [ ] JS ≤ 6 MB, download ≤ 60 MB
- **Tests** CI job
- **Out of scope** changing budgets
- **Paths** write: CI job (**grant**), `docs/perf-report.md`

### G4-06 · SP-1 and SP-8: build artefact scans ⬜
- **Owner** security-privacy · **Reviewer** code-reviewer · **Gate** privacy · **Depends** G4-11 · **Est** 0.5d
- **Skills** security-and-hardening, doubt-driven-development
- **Context** BASE · docs/13 §7
- **Prototype** none
- **Inputs** staging IPA
- **Deliverable** scan of the unzipped builds and JS bundle for secrets; Info.plist and entitlements inspection (location when in use only, no background location); evidence in `docs/threat-model.md`
- **Acceptance criteria**
  - [ ] SP-1 and SP-8 pass with evidence
- **Tests** scripted scans
- **Out of scope** fixes (routed to owners)
- **Paths** write: `docs/threat-model.md`, `tools/security/**` (**grant**)

### G4-07 · SP-2, SP-3, SP-5: traffic and crash payloads ⬜
- **Owner** security-privacy · **Reviewer** code-reviewer · **Gate** privacy · **Depends** G3 complete · **Est** 1d
- **Skills** security-and-hardening, doubt-driven-development
- **Context** BASE · docs/13 §7 · ARCHITECTURE.md §7
- **Prototype** none
- **Inputs** E2E journeys on the simulator through an intercepting proxy
- **Deliverable** captured request log for E2E-1 to E2E-8 checked for coordinates beyond 2 dp, identifiers, intention or reflection text; fresh install sends nothing to PostHog; a test crash on a screen with notes produces a scrubbed Sentry event
- **Acceptance criteria**
  - [ ] All three pass with the logs attached (no personal data in the logs)
- **Tests** scripted
- **Out of scope** physical-device proxy run (H-19)
- **Paths** write: `docs/threat-model.md`, `tools/security/**`

### G4-08 · SP-4 and SP-6: analytics schema and Edge Function abuse ⬜
- **Owner** security-privacy · **Reviewer** code-reviewer · **Gate** privacy · **Depends** G3-28 · **Est** 0.5d
- **Skills** security-and-hardening
- **Context** BASE · docs/13 §7 · docs/10 §6
- **Prototype** none
- **Inputs** PostHog test project (H-11), local Supabase
- **Deliverable** opted-in events compared to the docs/10 §6 schema (no `$ip`, no person profile); fuzzing of every Edge Function input, oversize bodies, rate limit
- **Acceptance criteria**
  - [ ] SP-4 and SP-6 pass with evidence
- **Tests** fuzz suite in `supabase/` (with backend-edge)
- **Out of scope** production project
- **Paths** write: `docs/threat-model.md`, `tools/security/**`

### G4-09 · Threat model and store privacy declarations, final (SP-7) ⬜
- **Owner** security-privacy · **Reviewer** code-reviewer · **Gate** privacy, founder · **Depends** G4-06, G4-07, G4-08 · **Est** 1d
- **Skills** security-and-hardening, code-review-and-quality
- **Context** BASE · docs/13 §7 · PRD §8 · docs/12 §3.5 ("Data Not Collected" goal)
- **Prototype** none
- **Inputs** SP evidence
- **Deliverable** final `docs/threat-model.md`, `docs/privacy.md` (App Store privacy label), privacy policy text for Josh to host (H-14)
- **Acceptance criteria**
  - [ ] SP-7: declarations match observed behaviour row by row
- **Tests** none (document)
- **Out of scope** submitting forms
- **Paths** write: `docs/threat-model.md`, `docs/privacy.md`

### G4-10 · Review packets, final ⬜
- **Owner** content-integrity · **Reviewer** code-reviewer · **Gate** content · **Depends** G3 complete · **Est** 1d
- **Skills** source-driven-development, doubt-driven-development, documentation-and-adrs
- **Context** BASE · docs/09 §6 · docs/13 §9
- **Prototype** all lesson frames
- **Inputs** frozen content pack, app screenshots at 100% and 200% text
- **Deliverable** packets regenerated with **app** screenshots for the 49 lessons, 12 check-ins, Words and Names; scholar responses so far recorded as notes; Arabic on-device proofread sheet and recitation check sheet for the human reviewers (QA §9.3, §9.4)
- **Acceptance criteria**
  - [ ] Every Arabic block, reference and ruling listed with its source; nothing marked signed
- **Tests** packet completeness check
- **Out of scope** signing
- **Paths** write: `docs/review-packets/**`

### G4-11 · EAS build profiles and a staging build ⬜
- **Owner** release-devops · **Reviewer** code-reviewer +sec · **Gate** none · **Depends** G3-37, H-09, H-10 · **Est** 1d
- **Skills** ci-cd-and-automation, shipping-and-launch
- **Context** BASE · ARCHITECTURE.md §8
- **Prototype** none
- **Inputs** Expo and Apple accounts (Josh)
- **Deliverable** `eas.json` preview, staging, production profiles; runtime version policy for EAS Update; staging build succeeds; tag-to-build workflow
- **Acceptance criteria**
  - [ ] Staging build succeeds (log line in the PR); production profile builds locally without submitting
- **Tests** build
- **Out of scope** store submission (never automated)
- **Paths** write: `eas.json`, `.github/**`

### G4-12 · Store listing metadata ⬜
- **Owner** release-devops · **Reviewer** code-reviewer · **Gate** founder · **Depends** G4-11 · **Est** 0.5d
- **Skills** shipping-and-launch
- **Context** BASE · docs/12 §3.2, §3.5 · docs/09 §7.9
- **Prototype** none
- **Inputs** docs/12 §3.2 text
- **Deliverable** listing text in EAS metadata (or fastlane) files, screenshot plan from the reference devices, featuring nomination draft for Josh (due 15 Jan, H-16)
- **Acceptance criteria**
  - [ ] Text verbatim from docs/12 §3.2; book wording follows H-08
- **Tests** none
- **Out of scope** uploading
- **Paths** write: `store/**` (**grant**)

### G4-13 · Release runbook with a tested rollback ⬜
- **Owner** release-devops · **Reviewer** code-reviewer · **Gate** none · **Depends** G4-11 · **Est** 0.5d
- **Skills** shipping-and-launch, ci-cd-and-automation
- **Context** BASE · ARCHITECTURE.md §8 · docs/13 §12.2 (rollback)
- **Prototype** none
- **Inputs** staging channel
- **Deliverable** `docs/runbook-release.md`: build, submit (by Josh), EAS Update publish, rollback, content OTA within 24 h of scholar approval; rollback rehearsed on the staging channel with the log attached
- **Acceptance criteria**
  - [ ] Rollback rehearsal log shows the previous update restored
- **Tests** rehearsal
- **Out of scope** production
- **Paths** write: `docs/runbook-release.md`

### G4-14 · Alerts, synthetic check and nightly live parity ⬜
- **Owner** analytics-observability (with backend-edge) · **Reviewer** code-reviewer +sec · **Gate** privacy · **Depends** G1-22, H-05, H-11 · **Est** 1d
- **Skills** observability-and-instrumentation, security-and-hardening
- **Context** BASE · ARCHITECTURE.md §9 · docs/13 §2 (nightly parity), §14
- **Prototype** none
- **Inputs** staging Supabase, Sentry
- **Deliverable** alerts (crash-free < 99.5%, EF error rate > 2% over 15 min, p95 > 1.5 s, 3 synthetic failures, drift > 10/day); synthetic Toronto check every 15 min; nightly live parity job against staging; PostHog funnel and North Star dashboards
- **Acceptance criteria**
  - [ ] Each alert fires in a test trigger; no coordinates in any payload
- **Tests** triggered alerts
- **Out of scope** paging rota
- **Paths** write: `supabase/**` (with backend-edge), `.github/workflows/nightly.yml` (**grant**)

### G4-15 · Full regression and bug triage ⬜
- **Owner** qa-automation · **Reviewer** code-reviewer · **Gate** none · **Depends** G4-01 to G4-05 · **Est** 1d
- **Skills** test-driven-development, debugging-and-error-recovery, constraint-driven-development
- **Context** BASE · docs/13 §5, §11, §12
- **Prototype** none
- **Inputs** release candidate
- **Deliverable** all suites and E2E-1 to E2E-8 on every simulator profile available; bug board in GitHub Issues on `12secondcars/usool` with severity per docs/13 §11
- **Acceptance criteria**
  - [ ] Every failure filed with case ID and severity; P0/P1 routed to `debugger` and owners the same day
- **Tests** full run
- **Out of scope** physical device matrix (H-19)
- **Paths** write: `e2e/**`, bug board

### G4-16 · Final visual fidelity review ⬜
- **Owner** design-system · **Reviewer** code-reviewer · **Gate** founder (Josh signs the fidelity review, QA §12.2) · **Depends** G4-15 · **Est** 0.5d
- **Skills** frontend-ui-engineering[a11y]
- **Context** BASE · docs/13 §10 · PRD §9
- **Prototype** all 64 frames
- **Inputs** release candidate screenshots
- **Deliverable** final side-by-side set for Josh's sign-off
- **Acceptance criteria**
  - [ ] Every screen matches except PRD §9 deviations, or has an open P2/P3 bug
- **Tests** visual regression
- **Out of scope** fixes
- **Paths** write: `docs/fidelity/**`

### G4-17 · Doubt review of the high-stakes modules ⬜
- **Owner** code-reviewer (fresh context) · **Reviewer** orchestrator · **Gate** none · **Depends** G3 complete · **Est** 1d
- **Skills** doubt-driven-development, code-review-and-quality, code-simplification
- **Context** BASE · ARCHITECTURE.md §5, §7, §10 · docs/13 §4.3
- **Prototype** none
- **Inputs** prayer selection, notifications plan and scheduler, qiblah maths and heading, OTA content verification, migrations
- **Deliverable** review report per module with findings filed as bugs
- **Acceptance criteria**
  - [ ] Each module reviewed against its spec and tests; every finding has a severity
- **Tests** none
- **Out of scope** writing fixes
- **Paths** write: review report in `docs/reviews/` (**grant**)

### G4-18 · Fix P0 and P1 bugs ⬜
- **Owner** debugger with the owning agent · **Reviewer** code-reviewer (+doubt for high-stakes modules) · **Gate** as the touched area requires · **Depends** G4-15, G4-17 · **Est** split into ≤ 1 day tasks as bugs are filed
- **Skills** debugging-and-error-recovery, test-driven-development
- **Context** BASE · docs/13 §11
- **Prototype** per bug
- **Inputs** bug board
- **Deliverable** failing test, root-cause fix, cause written in the PR
- **Acceptance criteria**
  - [ ] Open P0 = 0 and P1 = 0
- **Tests** regression test per bug
- **Out of scope** P2/P3 unless trivial
- **Paths** write: the owning agent's paths

### G4-19 · LAUNCH-READINESS.md ⬜
- **Owner** orchestrator (written by docs-keeper) · **Reviewer** code-reviewer · **Gate** founder · **Depends** G4-01 to G4-18 · **Est** 0.5d
- **Skills** shipping-and-launch, documentation-and-adrs
- **Context** BASE · docs/13 §12.2 · PRD §10 · docs/02 §4 (launch gate) · HUMAN-PENDING
- **Prototype** none
- **Inputs** all evidence
- **Deliverable** `docs/LAUNCH-READINESS.md`: each §12.2 item and PRD §10 criterion as DONE (with evidence link) or HUMAN-PENDING (owner, date); go/no-go recommendation to Josh
- **Acceptance criteria**
  - [ ] Nothing open except HUMAN-PENDING items
- **Tests** the `launch-readiness` check
- **Out of scope** submitting to stores
- **Paths** write: `docs/LAUNCH-READINESS.md`

### G4-20 · Final docs sync ⬜
- **Owner** docs-keeper · **Reviewer** code-reviewer · **Gate** none · **Depends** G4-19 · **Est** 0.5d
- **Skills** documentation-and-adrs, context-engineering
- **Context** BASE
- **Prototype** none
- **Inputs** merged PRs
- **Deliverable** backlog, docs/11, ESSENTIALS, CLAUDE.md, decision log, HUMAN-PENDING all current
- **Acceptance criteria**
  - [ ] No doc claims something the code doesn't do
- **Tests** none
- **Out of scope** code
- **Paths** write: docs

### Checkpoint G4
- [ ] `pnpm verify:g4` prints `GATE G4: PASS (n/n)`; G0 to G3 still pass
- [ ] `docs/LAUNCH-READINESS.md` printed in full for Josh
