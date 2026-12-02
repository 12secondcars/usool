# Usool build kit

Fourteen documents for building Usool as close as possible to the Claude Design prototype ("Usool: A Structured Path for New Muslims", 64 frames, 29 Nov 2026).

**v2.0 (1 Dec 2026):** rebuilt around a native stack. iPhone only, in SwiftUI (iOS 26+), with a FastAPI backend, Supabase Postgres (RLS on every table), and six Claude Code subagents working test-first. The app stays free (no StoreKit) and launches without an AI chat. Android, Clerk accounts and an on-device lesson finder are later phases.

## Where each file goes in the repo

```
usool/
├─ BUILD-PROMPT.md               ← kickoff prompt + /goal for each build phase
├─ CLAUDE.md                     ← rules every agent reads first
├─ AGENTS.md                     ← orchestrator + 6 subagents + skills
├─ ARCHITECTURE.md               ← full architecture (SwiftUI + FastAPI + Supabase)
├─ ARCHITECTURE-ESSENTIALS.md    ← one-page version for agent context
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

## Stack at a glance

| Layer | Used | Not used (and why) |
|---|---|---|
| iOS | SwiftUI, iOS 26+, `TabView` with a custom tab bar, SwiftData, CoreLocation heading, UserNotifications, LocalAuthentication (optional Face ID lock on notes), Adhan Swift, sentry-cocoa, PostHog iOS (opt-in), bundled Plus Jakarta Sans + Amiri | StoreKit (free app), Vision OCR (nothing to scan), Instrument Serif / Geist / JetBrains Mono (no Arabic support) |
| Backend | FastAPI + uvicorn, Pydantic v2 on every request and upstream response, slowapi, sentry-sdk[fastapi] | Perplexity chat and `/chat` limits (no AI chat at launch), App Store Server Notifications (no purchases), posthog-python (no server-side events needed) |
| Data | Supabase Postgres with RLS on every table, Supabase Storage for content corrections | |
| Later | Clerk iOS SDK + Supabase third-party auth + Svix webhooks for optional sync; Foundation Models lesson finder; Android | |
| Process | Claude Code, root CLAUDE.md, 6 subagents, test-first, `xcodebuild test`, pytest, gitleaks in CI | |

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
2. ~~Confirm the scholar reviewer(s)~~ Removed on 1 Dec 2026: Josh approves content after `code-reviewer`'s source check.
3. Check islamicapi.com's terms allow server-side caching (PRD §11).
4. Enrol in the Apple Developer Program and create the App Store Connect record (needed for TestFlight on 5 Jan).
5. Pick the API host (ADR 014: Railway preferred, Fly.io as fallback).
6. Shortlist 15 GTA masjids and convert programs to approach (Growth §3.1).

## Things found in the prototype that the build fixes

The tour says 52 lessons but the Path has 49 · lesson 1.3 shows "2 / 4" · lessons 1.1 and 1.2 have no screens (full text now in Content Spec §4) · Circle uses placeholders · data is a 29 Nov 2026 Toronto snapshot. Full list: PRD §9.
