# Architecture decision records

Decisions are listed in `ARCHITECTURE.md` §11. Each ADR has Status, Date, Context, Decision, Consequences and Alternatives considered. Superseded ADRs are kept for history. New ADRs follow the `documentation-and-adrs` template.

| ADR | Title | Status | Date |
|---|---|---|---|
| [001](001-expo-react-native.md) | Expo + React Native + TypeScript for iOS and Android | Superseded by 011 | 29 Nov 2026 |
| [002](002-content-as-data-packs.md) | Content as validated data packs, bundled; downloads for corrections only | Accepted (tooling now Python, see 015) | 29 Nov 2026 |
| [003](003-islamicapi-server-side-only.md) | islamicapi.com only from our server; key never in the client | Accepted (server now FastAPI, see 013) | 29 Nov 2026 |
| [004](004-on-device-prayer-time-fallback.md) | On-device calculation as the offline fallback for prayer times | Accepted (library now Adhan Swift) | 29 Nov 2026 |
| [005](005-qiblah-on-device.md) | Qiblah computed on the device | Accepted | 29 Nov 2026 |
| [006](006-no-accounts-mvp.md) | No accounts in the MVP; on-device storage is the source of truth | Accepted (store now SwiftData) | 29 Nov 2026 |
| [007](007-local-notifications-12-day-window.md) | Local notifications only, rolling 12-day window | Accepted | 29 Nov 2026 |
| [008](008-opt-in-anonymous-analytics.md) | Analytics opt-in, anonymous, PostHog | Accepted | 29 Nov 2026 |
| [009](009-monorepo-lint-boundaries.md) | Monorepo with lint-enforced module boundaries | Superseded by 012 | 29 Nov 2026 |
| [010](010-design-tokens-only.md) | Design tokens as the only source of colour and spacing values | Accepted | 29 Nov 2026 |
| [011](011-native-ios-swiftui.md) | Native iOS only: SwiftUI, Swift 6, iOS 26+. Android later | Accepted (1 Dec 2026) | 1 Dec 2026 |
| [012](012-local-swift-packages.md) | Module boundaries as local Swift packages | Accepted (1 Dec 2026) | 1 Dec 2026 |
| [013](013-fastapi-backend.md) | FastAPI + Pydantic v2 + slowapi replaces Supabase Edge Functions; Supabase keeps Postgres (RLS on every table) and Storage | Accepted (1 Dec 2026) | 1 Dec 2026 |
| [014](014-api-hosting.md) | API hosting: one stateless container on a managed host (Railway preferred, Fly.io as fallback) | Proposed | 1 Dec 2026 |
| [015](015-python-content-tools.md) | Content tools in Python with Pydantic; JSON Schema is the contract with Swift | Accepted (1 Dec 2026) | 1 Dec 2026 |
| [016](016-free-forever-no-storekit-no-ai-chat.md) | Free forever: no StoreKit, no in-app purchases, no subscriptions; no AI chat at launch | Accepted (1 Dec 2026) | 1 Dec 2026 |
| [017](017-pinned-versions.md) | Pinned versions | Accepted (1 Dec 2026) | 1 Dec 2026 |
| [018](018-clerk-sync.md) | Optional account and sync with Clerk (Phase 2): opt-in, minimum data, FastAPI only, RLS on the Clerk subject | Proposed | 2 Dec 2026 |
| [019](019-lesson-finder.md) | Lesson finder with the on-device Foundation Models (Phase 2): ids from the pack only, keyword fallback | Proposed | 2 Dec 2026 |
| [020](020-third-party-swift-packages.md) | Third-party Swift code for G1: Adhan Swift and the Swift OpenAPI Generator (exact pins, vendored local targets) | Accepted (2 Dec 2026) | 2 Dec 2026 |
| [021](021-constraints-gate-api-health.md) | The frozen G0 `api-health` check starts the API with the mock upstream, as `make api` does (gate amendment, CONSTRAINTS §4) | Accepted (5 Dec 2026) | 5 Dec 2026 |
| [022](022-constraints-gate-g1-conflicts.md) | Three frozen gate checks amended so that G1 can pass them: `content-extracted`, `forbidden-code`, `domain-coverage` (CONSTRAINTS §4) | Accepted (5 Dec 2026) | 5 Dec 2026 |
| [023](023-constraints-prayer-parity-wording.md) | The prayer-time parity row in CONSTRAINTS.md reworded to say what the restated test checks; no number changes (CONSTRAINTS §4) | Accepted (9 Dec 2026) | 9 Dec 2026 |
| [024](024-constraints-gate-g2-tracker-columns.md) | The frozen G2 `components-80` check reads Code, Preview and Test, not Proto (gate amendment, CONSTRAINTS §4) | Accepted (14 Dec 2026) | 14 Dec 2026 |
| [025](025-design-system-corrections-g2.md) | Design-system corrections from the G2 fidelity reviews, recorded once: line height (rule B), button shape and accessibility padding, tag sizes, progress green, one-layer pressed fade, wrapping layout, stacked step cards, and `NextLessonButton` capped at AX4 (03 §2.1, §3.2, §4.3, §6, §8) | Accepted | 15 Dec 2026 |
| [026](026-ios-analytics-and-crash-sdks.md) | iOS crash reporting and opt-in analytics: Sentry 9.37.0 through `sentry-apple-binaries` (exact pin, `UsoolPlatform` only, needs an ST-5 amendment) and PostHog through a typed client with no SDK; privacy configuration; the `UsoolPlatform` protocols | Accepted in part (14 Dec 2026); H-41 open | 14 Dec 2026 |
| [027](027-constraints-gate-g3-forbidden-code.md) | The frozen G0 `forbidden-code` check no longer fails the G3 screens; the forbidden code is still checked everywhere (gate amendment, CONSTRAINTS §4) | Accepted (2 Jan 2027) | 2 Jan 2027 |
