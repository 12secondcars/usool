# Usool build kit

Thirteen documents for building Usool as close as possible to the Claude Design prototype ("Usool: A Structured Path for New Muslims", 64 frames, 29 Nov 2026).

## Where each file goes in the repo

```
usool/
├─ BUILD-PROMPT.md               ← kickoff prompt + /goal for each build phase
├─ CLAUDE.md                     ← 8  · rules every agent reads first
├─ AGENTS.md                     ← 7  · Fable 5.2 orchestrator + 22 sub-agents + skills
├─ ARCHITECTURE.md               ← 5  · full architecture
├─ ARCHITECTURE-ESSENTIALS.md    ← 6  · one-page version for agent context
├─ prototype/                    ← the 64 prototype frames + extracted text
└─ docs/
   ├─ 01-market-and-opportunity-research.md
   ├─ 02-product-roadmap.md
   ├─ 03-design-system.md
   ├─ 04-product-requirements-doc.md
   ├─ 09-content-spec.md
   ├─ 10-onboarding-and-activation-plan.md
   ├─ 11-ui-kit-component-library.md
   ├─ 12-growth-and-distribution-strategy.md
   └─ 13-qa-and-testing-plan.md
```

## Reading order

| If you are… | Read |
|---|---|
| Josh, deciding what to do next | 02 Roadmap §4 (dates and gates) → 01 Market §6 (risks) → 12 Growth §3.1 |
| Starting the build in Claude Code | BUILD-PROMPT.md, then paste its kickoff prompt |
| The orchestrator starting the build | CLAUDE.md → ARCHITECTURE-ESSENTIALS.md → AGENTS.md → 02 Roadmap → 04 PRD |
| Building a screen | CLAUDE.md → your AGENTS.md section → 04 PRD §6 (that screen) → 03 Design System → 11 UI Kit |
| Writing or checking content | CLAUDE.md §1 → 09 Content Spec |
| Testing | 13 QA Plan |

## Decisions that need you (Josh) first

1. Write to Sandala and Dr. Asad Tarsin for permission (Market §6, Roadmap launch gate).
2. Confirm the scholar reviewer(s) and which schools they cover (PRD §11).
3. Check islamicapi.com's terms allow server-side caching (PRD §11).
4. Shortlist 15 GTA masjids and convert programs to approach (Growth §3.1).

## Things found in the prototype that the build fixes

The tour says 52 lessons but the Path has 49 · lesson 1.3 shows "2 / 4" · lessons 1.1 and 1.2 have no screens (full text now in Content Spec §4) · Circle uses placeholders · data is a 29 Nov 2026 Toronto snapshot. Full list: PRD §9.
