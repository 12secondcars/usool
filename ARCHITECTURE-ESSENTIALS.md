# ARCHITECTURE-ESSENTIALS.md · Usool

The one-page version of `ARCHITECTURE.md` for agent context windows. If anything here conflicts with ARCHITECTURE.md, ARCHITECTURE.md wins; fix this file in the same PR.

## What we're building
A free, ad-free, offline-first mobile app (iOS + Android) that teaches new Muslims the basics of Islam in 7 stages and 49 lessons, with a wudu guide, prayer walkthrough, prayer times, qiblah compass and zakah calculator built in. Built as Sadaqah. Prototype (64 frames, Claude Design) is the visual and behavioural source of truth.

## Stack
Expo + React Native + TypeScript (strict) · Expo Router · SQLite (expo-sqlite + Drizzle) · TanStack Query + Zustand · FlashList · expo-location (heading), expo-notifications (local), expo-haptics, expo-keep-awake · adhan (offline prayer times) · Supabase (Edge Functions, Postgres, Storage) · islamicapi.com (server-side only) · PostHog (opt-in) · Sentry · EAS · GitHub Actions · Jest + RNTL · Maestro · Storybook + Playwright.

## Repo map
```
apps/mobile (app/, src/features, src/platform, src/db, src/i18n)
packages/design-tokens · ui · domain · content · api-client
content/ (YAML + MD source, reviews/)   supabase/ (functions, migrations, seed)
tools/ (extract-prototype, build-content)   docs/ (13 docs + adr/)   e2e/ (Maestro)
```
Imports flow one way: `app → features → ui | domain | api-client | db | platform → design-tokens`. `domain` is pure TS. `ui` never fetches data.

## Ten rules that matter most
1. **Content is data.** Never hard-code lesson text in components. Edit `content/`, run `pnpm content:build`. Never change Arabic, Quran text, rulings or school attributions without a ReviewRecord update (CLAUDE.md §4).
2. **No secrets in the app.** islamicapi.com is called only from `supabase/functions/*`.
3. **Precise location never leaves the device.** Round to 2 dp before any network call.
4. **Offline first.** Bundled content; 30 days of prayer times cached; adhan fallback.
5. **Tokens only.** No raw hex or magic numbers outside `packages/design-tokens`.
6. **Components before screens.** Screens compose `packages/ui` components that have stories and tests.
7. **Domain logic is pure and tested** (prayer selection, qiblah, zakat, progress, notifications plan, check-in reducer). Inject `now`.
8. **Accessibility is a gate,** not a polish step: labels, 44 pt targets, 200% text, Arabic `lang`, Reduce Motion.
9. **No ads, no streak loss, no guilt copy, no em dashes in UI copy.**
10. **Every change is small, tested, reviewed and committed on its own** (incremental-implementation, test-driven-development, code-review-and-quality).

## Key numbers (CI checks these)
7 stages · 49 lessons · 12 Essential lessons · 58 words (16/25/17) · 99 Names · 8 tour stops × 3 profiles · 12 prayer steps · 9 wudu steps · notifications ≤ 60 scheduled · Opening 2.0–3.0 s · aligned qiblah ±5° · Toronto qiblah 54.6°, 10,496 km.

## Data
- **Device (SQLite):** profile, lesson_progress, checkin_attempt, reflection_note, prayer_log, dhikr_log, heart_checkin, prayer_times_cache, remote_cache, notification_schedule, kv.
- **Server (Postgres):** cache_prayer_times, cache_api, partner_orgs, teacher_services, content_reports, app_config. No user identities in the MVP.

## Edge Functions
`GET /prayer-times` (lat, lon rounded; from; days ≤ 30; method; school 1|2) · `GET /fasting` · `GET /nisab?currency=` · `POST /report-content` · `GET /config`. All validate with Zod, rate-limit, never log coordinates.

## Startup
Render Opening immediately → in parallel: migrations, content load, cached times, refresh if stale → route after ≥ 2 s and data ready, hard cap 3 s. First launch → Welcome, else Today.

## Where to look
PRD screen specs: `docs/04-product-requirements-doc.md` §6 · Tokens: `docs/03-design-system.md` · Components: `docs/11-ui-kit-component-library.md` · Content rules: `docs/09-content-spec.md` · Tests: `docs/13-qa-and-testing-plan.md` · Agents and skills: `AGENTS.md`.
