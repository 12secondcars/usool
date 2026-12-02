# ARCHITECTURE-ESSENTIALS.md · Usool

The one-page version of `ARCHITECTURE.md` for agent context windows. If anything here conflicts with ARCHITECTURE.md, ARCHITECTURE.md wins; fix this file in the same PR.

## What we're building
A free, ad-free, offline-first iPhone app (iOS 26+) that teaches new Muslims the basics of Islam in 7 stages and 49 lessons, with a wudu guide, prayer walkthrough, prayer times, qiblah compass and zakah calculator built in. Built as Sadaqah. The prototype (64 frames, Claude Design) is the visual and behavioural source of truth.

## Stack
**iOS:** SwiftUI, Swift 6, iOS 26+ · `TabView` with a custom tab bar · SwiftData · CoreLocation (heading) · UserNotifications (local) · LocalAuthentication (optional Face ID lock on notes) · `.sensoryFeedback` haptics · Adhan Swift (offline prayer times) · sentry-cocoa · PostHog iOS SDK (opt-in) · bundled Plus Jakarta Sans + Amiri.
**Backend:** FastAPI + uvicorn · Pydantic v2 (validates every request and every islamicapi.com response) · slowapi rate limits · httpx · SQLAlchemy 2 async · sentry-sdk[fastapi].
**Data:** Supabase Postgres with RLS on every table · Supabase Storage for correction packs.
**Tooling:** Claude Code, root CLAUDE.md, six subagents · `xcodebuild test` (Swift Testing, XCUITest, snapshot tests) · pytest · test-first · gitleaks in CI · fastlane to TestFlight.
**Not used, on purpose:** StoreKit (the app is free), AI chat, Vision OCR. **Phase 2:** Clerk sign-in for optional sync (Supabase third-party auth, Svix webhooks), Foundation Models lesson finder.

## Repo map
```
ios/Usool (app target, routing only)   ios/Packages/UsoolDesign · UsoolUI · UsoolDomain · UsoolContent · UsoolData · UsoolAPI · UsoolPlatform · UsoolFeatures
ios/UsoolUITests (XCUITest)   api/app (routers, upstream, schemas, db)   api/tests   supabase/migrations
content/ (YAML + MD source, reviews/)   tools/ (extract_prototype, build_content, verify)   docs/ (+ adr/)   prototype/
```
Dependencies flow one way: `app → UsoolFeatures → UsoolUI | UsoolDomain | UsoolAPI | UsoolData | UsoolContent | UsoolPlatform → UsoolDesign`. `UsoolDomain` imports only Foundation. `UsoolUI` never fetches data. The package graph enforces this.

## Ten rules that matter most
1. **Content is data.** Never hard-code lesson text in Swift. Edit `content/`, run `make content`. Never change Arabic, Quran text, rulings or school attributions without a ReviewRecord update.
2. **No secrets in the app.** islamicapi.com is called only from `api/app/upstream`.
3. **Precise location never leaves the device.** Round to 2 dp before any network call.
4. **Offline first.** Bundled content; 30 days of prayer times cached; Adhan Swift fallback.
5. **Tokens only.** No hex literals or magic numbers outside `UsoolDesign` (SwiftLint custom rule).
6. **Components before screens.** Screens compose `UsoolUI` views that have previews and tests.
7. **Domain logic is pure and tested first** (prayer selection, qiblah, zakat, Hijri, progress, notifications plan, check-in reducer). Inject `now`, `TimeZone`, `Calendar`.
8. **Accessibility is a gate,** not a polish step: labels, 44 pt targets, Dynamic Type up to AX5, Arabic tagged for VoiceOver, Reduce Motion.
9. **No ads, no payments, no AI-generated religious text, no streak loss, no guilt copy, no em dashes in UI copy.**
10. **Every change is small, tested first, reviewed and committed on its own.**

## Key numbers (CI checks these)
7 stages · 49 lessons · 12 Essential lessons · 58 words (16/25/17) · 99 Names · 8 tour stops × 3 profiles · 12 prayer steps · 9 wudu steps · notifications ≤ 60 scheduled · Opening 2.0 to 3.0 s · aligned qiblah ±5° · Toronto qiblah 54.6°, 10,496 km.

## Data
- **Device (SwiftData):** Profile, LessonProgress, CheckinAttempt, ReflectionNote, PrayerLogEntry, DhikrLog, HeartCheckin, PrayerTimesCache, RemoteCache, NotificationSchedule, plus small settings in `@AppStorage`.
- **Server (Postgres, RLS on all):** cache_prayer_times, cache_api, partner_orgs, content_reports, app_config. No user identities in the MVP.

## API (FastAPI)
`GET /prayer-times` (lat, lon rounded; from; days ≤ 30; method; school 1|2) · `GET /fasting` · `GET /nisab?currency=` · `GET /directory` (all verified partners; the phone filters by distance) · `POST /report-content` · `GET /config` · `GET /health`. Public, no auth, per-IP slowapi limits, Pydantic in and out, never log coordinates. The OpenAPI document is the contract; `UsoolAPI` is generated from it.

## Startup
Draw Opening immediately → in parallel: SwiftData container, content pack, cached times, refresh if stale → route after 2 s and data ready, hard cap 3 s. First launch → Welcome, else Today.

## Where to look
PRD screen specs: `docs/04-product-requirements-doc.md` §6 · Tokens: `docs/03-design-system.md` · Components: `docs/11-ui-kit-component-library.md` · Content rules: `docs/09-content-spec.md` · Tests: `docs/13-qa-and-testing-plan.md` · Agents: `AGENTS.md`.
