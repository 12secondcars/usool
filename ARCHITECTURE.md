# ARCHITECTURE.md · Usool

**Status:** v2.0 · **Last updated:** 1 Dec 2026 · **Owner:** `schema-architect` agent (reviewed by the orchestrator and Josh)
**Short version for agent context windows:** `ARCHITECTURE-ESSENTIALS.md`
**Requirements this serves:** `docs/04-product-requirements-doc.md`
**What changed in v2.0:** the app is now native iOS (SwiftUI, iOS 26+) with a FastAPI backend in place of Expo and Supabase Edge Functions. Android moves to the later roadmap. The app stays free (no StoreKit) and ships without an AI chat. See ADR 011 to 017.

---

## 1. Architectural drivers

These five forces shape every decision below. When a choice is unclear, rank options against them in this order.

1. **Correctness of religious content.** A misvowelled verse or a wrong ruling is a serious failure. Content is data, reviewed by people, versioned and hashed; code never edits it, and no model ever generates it.
2. **Works offline, at prayer time, on an older iPhone.** Lessons, guides, words and 30 days of prayer times live on the device.
3. **Privacy by default.** No account needed, no identifiers, precise location never leaves the phone. Religious affiliation is sensitive data.
4. **No secrets in the client.** The islamicapi.com key is only ever used by the FastAPI server.
5. **Small team of agents, one human.** Boring, well-documented technology; module boundaries enforced by Swift packages so agents can work in parallel without collisions.

---

## 2. System context

```
                         ┌───────────────────────────────────┐
                         │             iPhone (iOS 26+)        │
                         │  ┌─────────────────────────────┐  │
 GPS / compass / clock ─▶│  │          Usool app            │  │
 Face ID ───────────────▶│  │ SwiftUI · Swift 6             │  │
                         │  │  • content pack (bundled)     │  │
                         │  │  • SwiftData (progress, cache)│  │
                         │  │  • Adhan Swift (offline times)│  │
                         │  │  • UserNotifications (local)  │  │
                         │  └──────────────┬──────────────┘  │
                         └─────────────────┼──────────────────┘
                                           │ HTTPS (rounded area, no IDs)
                         ┌─────────────────▼──────────────────┐
                         │        Usool API (FastAPI)          │
                         │  uvicorn · Pydantic v2 · slowapi    │
                         │  /prayer-times /fasting /nisab      │
                         │  /directory /report-content         │
                         │  /config /health                    │
                         └──────┬──────────────┬──────────────┘
                     api_key    │              │ service connection
              ┌─────────────────▼──┐   ┌──────▼─────────────────────┐
              │   islamicapi.com    │   │   Supabase                  │
              │ prayer-time, fasting│   │   Postgres (RLS on every    │
              │ zakat-nisab         │   │   table) · Storage (content │
              └─────────────────────┘   │   packs for corrections)    │
                                        └─────────────────────────────┘
   Sentry (sentry-cocoa, sentry-sdk[fastapi])  ·  PostHog iOS SDK (opt-in, anonymous)

 Build time only:  islamicapi.com asma-ul-husna + dua ──▶ content tools (Python) ──▶ source check + Josh's approval ──▶ content pack
                   quranenc.com Uthmani text          ──▶

 Phase 2 (designed, not built): Clerk iOS SDK sign-in ──▶ FastAPI /me/* (Clerk JWT) ──▶ Supabase RLS keyed on the Clerk user id
```

---

## 3. Repository layout

One repo, two halves: an Xcode project with local Swift packages, and a Python backend managed with `uv`.

```
usool/
├─ ios/
│  ├─ Usool.xcodeproj            app target, test targets, schemes (Usool, UsoolUITests)
│  ├─ Usool/                     app target: UsoolApp.swift, RootView, TabView + custom tab bar, routing only
│  │  ├─ Resources/              Fonts/ (Plus Jakarta Sans, Amiri), Localizable.xcstrings, content-pack.json, Assets
│  │  └─ Info.plist              purpose strings, UIAppFonts, launch screen
│  ├─ Packages/
│  │  ├─ UsoolDesign/            tokens (Color, Font, Spacing, Radius, Motion): the only place hex values live
│  │  ├─ UsoolUI/                component library (11 UI Kit), #Preview for every variant, snapshot tests
│  │  ├─ UsoolDomain/            pure Swift: prayer selection, qiblah, zakat, Hijri, notifications plan, progress, check-in, tour
│  │  ├─ UsoolContent/           Codable content models, pack loader, SHA-256 verification
│  │  ├─ UsoolData/              SwiftData models, schema versions, migration plan, repositories
│  │  ├─ UsoolAPI/               URLSession client for the FastAPI server, generated from openapi.json
│  │  ├─ UsoolPlatform/          protocols + live/mock implementations: location, heading, notifications, haptics, idle timer, biometrics, analytics, crash reporting
│  │  └─ UsoolFeatures/          one module per feature (see §4.2): screens and view models
│  ├─ UsoolUITests/              XCUITest journeys (E2E-1 to E2E-8)
│  └─ fastlane/                  TestFlight and App Store lanes, metadata
├─ api/
│  ├─ pyproject.toml · uv.lock
│  ├─ app/
│  │  ├─ main.py                 FastAPI app, middleware, Sentry, routers
│  │  ├─ routers/                prayer_times.py, fasting.py, nisab.py, directory.py, report_content.py, config.py, health.py
│  │  ├─ upstream/               islamicapi.com client (httpx) + Pydantic models for every response
│  │  ├─ schemas/                request and response models (the public contract)
│  │  ├─ db/                     SQLAlchemy 2 async Core, queries, cache logic
│  │  ├─ auth/                   Clerk JWT verification (Phase 2 routes only), Svix webhook handler (Phase 2)
│  │  └─ limits.py               slowapi limiters
│  ├─ tests/                     pytest, respx-mocked upstream, recorded fixtures
│  └─ mock_upstream/             fake islamicapi.com for dev and CI
├─ supabase/
│  ├─ migrations/                SQL, forward-only, RLS enabled on every table
│  └─ seed/                      partner_orgs (verified by Josh)
├─ content/                      SOURCE content: YAML + Markdown per lesson, words, names, check-ins, copy
│  ├─ stages.yaml · lessons/*.md · words.yaml · names.yaml · checkins/*.yaml · tour.yaml
│  └─ reviews/*.yaml             ReviewRecord per lesson
├─ tools/
│  ├─ extract_prototype/         one-off: dc.html → content YAML (§6.2), Python
│  ├─ build_content/             YAML/MD → Pydantic-validated JSON pack + manifest + SHA-256 + JSON Schema
│  └─ verify/                    verify_g0 … verify_g4 (frozen after G0)
├─ docs/                         the product docs + adr/
├─ prototype/                    the prototype frames, prototype/<Frame>.dc.html; txt/ is generated by `make content-extract` (G0-27)
├─ .claude/agents/               the six subagent definitions (AGENTS.md Appendix A)
├─ Makefile                      every command in CLAUDE.md
├─ CLAUDE.md · AGENTS.md · ARCHITECTURE.md · ARCHITECTURE-ESSENTIALS.md · CONSTRAINTS.md
└─ .github/workflows/            ios.yml (macOS runner), api.yml, content.yml, gitleaks.yml
```

**Dependency rule (enforced by the Swift package graph, so a wrong import doesn't compile):**
`Usool (app) → UsoolFeatures → UsoolUI | UsoolDomain | UsoolAPI | UsoolData | UsoolContent | UsoolPlatform → UsoolDesign`.
`UsoolDomain` depends on nothing but Foundation (no SwiftUI, no SwiftData, no CoreLocation). `UsoolUI` depends only on `UsoolDesign`. Views never touch `ModelContext` or `URLSession` directly; they go through repositories and the API client.

---

## 4. iOS app architecture

### 4.1 Layers

| Layer | Contains | Rules |
|---|---|---|
| **App** (`ios/Usool`) | `@main` app, root `TabView` with a custom tab bar, navigation stacks, dependency container | No logic. ≤ 60 lines per file |
| **Features** (`UsoolFeatures`) | Screens and `@Observable` view models | Own their data access through repositories and the API client, injected |
| **UI** (`UsoolUI`) | Presentational SwiftUI views | Values in, closures out; no data access; every variant has a `#Preview` |
| **Domain** (`UsoolDomain`) | Pure functions and value types | Deterministic: `now`, `Calendar`, `TimeZone` and `Locale` are parameters. ≥ 95% line coverage (CONSTRAINTS.md) |
| **Data** (`UsoolData`, `UsoolAPI`, `UsoolContent`) | SwiftData repositories, API client, content loader | The only code that touches storage or network |
| **Platform** (`UsoolPlatform`) | Protocols over device frameworks with live and mock implementations | CoreLocation, UserNotifications, LocalAuthentication, PostHog, Sentry live here and nowhere else |

**Navigation.** A `TabView` with five tabs (Today, Path, Prayer, Words, Heart) using the iOS 18+ `Tab` API, with the system tab bar hidden and a custom tab bar from `UsoolUI` drawn at the bottom so it matches the prototype exactly. Each tab owns a `NavigationStack` with a typed path, so deep links (notification taps, "Continue" cards) push the right screen.

**Concurrency.** Swift 6 language mode with strict concurrency. View models are `@MainActor`. Repositories and the API client are actors or `Sendable` structs.

### 4.2 Features

| Feature module | Screens | Key domain functions |
|---|---|---|
| `Opening` | Opening | `Opening.shouldRoute(elapsed:ready:)` |
| `Onboarding` | Welcome, Tour | `Tour.profile(for:)` |
| `Today` | Today | `PrayerSchedule.next(after:)`, `PathProgress.dimensions(_:)`, `PathProgress.continueLesson(_:)` |
| `Path` | Path | `PathView.build(stages:progress:filter:)` |
| `Lesson` | Lesson renderer, templates, Check-in | `Checkin.reduce(_:_:)` |
| `Prayer` | Prayer tab, How to pray, Large steps, Reference | `PrayerSchedule.build(...)`, `PrayerSchedule.avoidWindows(...)` |
| `Qiblah` | Qiblah | `Qiblah.bearing(from:)`, `Qiblah.distanceKm(from:)`, `Qiblah.turn(bearing:heading:)` |
| `Zakat` | Zakah lesson | `Zakat.result(amount:nisab:)` |
| `Words` | Words, 99 Names | n/a |
| `Heart` | Heart | n/a |
| `Circle` | Circle | `Circle.nearby(_:place:radiusKm:)` |
| `Settings` | Settings | `NotificationPlan.make(times:prefs:now:)` |

### 4.3 State

- **Persistent user state** (profile, progress, prayer log, notes): SwiftData. One `ModelContainer` created at launch; repositories wrap it so views never see `ModelContext`. Writes are optimistic from the UI's point of view.
- **Remote data** (prayer times, nisab, partners, config): fetched through `UsoolAPI`, cached in SwiftData (`PrayerTimesCache`, `RemoteCache`) with a freshness rule per §5.
- **Ephemeral UI state** (current tour step, quiz state, filter chip): `@State` or a feature's `@Observable` view model. No global store.
- **Small settings** (show Arabic, notes lock on, analytics consent): `@AppStorage`, read through a `Settings` repository so tests can replace it.
- **Content**: loaded once at launch from the bundled pack (or a newer verified pack) into an in-memory, read-only index keyed by lesson id.

### 4.4 Startup sequence

```
t=0      Launch screen (solid black, matches Opening) → first frame of Opening, drawn from bundled assets, no awaits before it
         In parallel (structured concurrency, one TaskGroup):
           1. open the ModelContainer, run any pending migration stage
           2. load and verify the content pack (bundled or newer verified pack)
           3. read profile → place → today's prayer times from cache
           4. if the cache is missing or stale and the network is up → GET /prayer-times (timeout 2.5 s)
           5. reschedule notifications if the plan's inputs changed
t≥2.0s   When (2 s elapsed) AND (steps 1 to 3 done) → Welcome (first launch) or the Today tab
t=3.0s   Hard cap: route anyway; Today shows placeholders, then fills
```

Opening shows on every cold launch, including launches from a notification tap (it then routes to Today), and when the app returns from the background after more than 30 minutes (PRD §6.0).

---

## 5. Data flows

### 5.1 Prayer times

```
Today/Prayer needs times for [today … today+29]
  └─ PrayerTimesRepository.times(area, method, school, from)
       ├─ SwiftData cache has every date? → use it
       └─ else, if online → GET /prayer-times?lat&lon&from&days=30&method&school
             FastAPI:
               Pydantic validates the query (lat −90..90, lon −180..180, days ≤ 30, method in the allowed set, school in {1,2})
               per date: Postgres cache hit? else call islamicapi.com (key from the server environment), parse the response
               with a Pydantic model (unexpected shape → 502, never a guess), store
               return the normalised response model
          └─ success → write the SwiftData cache (source = api)
          └─ failure or offline → Adhan Swift on the device for the missing dates (source = device)
```

- `areaKey` = latitude and longitude rounded to 2 decimal places **on the device**; full coordinates never leave it.
- Hanafi users need both ʿAsr times, so the app requests `school=1` and `school=2` and merges.
- The window rolls forward at the first open of each day; at most one network call per day per area.
- **Parity test:** for the QA city set, device-calculated times must be within ±2 minutes of the API. If they disagree by more than 5 minutes on any prayer, Sentry gets a warning event with only the area key and method.

### 5.2 Notifications

`NotificationPlan.make()` is a pure function: (times for 12 days, prefs, quiet hours, now) → `[PlannedNotification]` (at most 60). The `NotificationScheduler` in `UsoolPlatform` diffs the plan against `NotificationSchedule` records and adds or removes only what changed through `UNUserNotificationCenter`. Triggered by: first open of the day, place change, method or school change, prefs change, and `NSSystemTimeZoneDidChange`.

### 5.3 Qiblah

All on the device. Bearing and distance from PRD §6.11. Heading from `CLLocationManager` heading updates, using `trueHeading` when it's valid and `magneticHeading` otherwise, with `headingOrientation` matched to the interface orientation and a low-pass filter (α = 0.25). The dial animates the short way round. VoiceOver announcements are throttled to one every 2 s and only when the turn instruction changes by 5° or more. Alignment within ±5° plays `.sensoryFeedback(.success)` once per alignment.

### 5.4 Content pipeline

```
content/ (YAML + MD, human-edited, PR-reviewed)
   │  tools/build_content (Python, uv)
   ├─ parse → Pydantic validate → cross-reference checks (ids, word links, next links, counts)
   ├─ Arabic integrity: Quran blocks compared byte for byte to the pinned quranenc.com Uthmani snapshot
   ├─ style lint: no em dashes, transliteration rules, banned words list, ﷺ after "the Prophet"
   ├─ review gate: every lesson has a ReviewRecord whose reviewedAt ≥ last content change
   ├─ emit content-pack.json + manifest.json {version, sha256, schemaVersion, lessonCount, minAppVersion}
   └─ emit content-schema.json (JSON Schema from the Pydantic models)
            │
            ├─ copied into ios/Usool/Resources (bundled in the app binary, the default)
            └─ uploaded to Supabase Storage for corrections between app releases
```

The Swift `Codable` models in `UsoolContent` are tested against `content-schema.json` and the real pack, so a schema change on either side fails CI.

**Correction pack rule:** the app downloads a newer pack only if `minAppVersion ≤ appVersion`, the SHA-256 matches the manifest, and the schema version is supported. Otherwise it keeps the bundled pack. Approved corrections ship within 24 hours this way. Code changes always go through App Review.

### 5.5 Circle directory

`GET /directory` returns every active, verified partner organisation (a few kilobytes, cached for 24 h). The phone filters partners by distance from its own location, so the server never learns where the user is. Rows come only from `partner_orgs`, which Josh verifies.

### 5.6 Content reports

"Report an issue with this lesson" → `POST /report-content {lessonId, blockId, contentVersion, message, appVersion}` → Pydantic validation (message ≤ 1,000 characters) → rate-limited insert into `content_reports` → daily digest to the content owner. No user id. The client IP is used only by the rate limiter in memory and is never stored or logged.

---

## 6. Content architecture

### 6.1 Why content is data

- Reviewers check text, not code. A YAML diff is readable by `code-reviewer` and by Josh, who approves content.
- One renderer, seven templates (`article`, `guide`, `prayerSteps`, `prayerReference`, `prayerTimes`, `zakat`, `schools`; `prayerReference` added 1 Jan 2027, H-61 (a)) instead of 49 hand-built screens.
- The same pack can feed a later website with identical, reviewed wording.

### 6.2 Extracting the prototype

The prototype's 64 frames are the first draft of the content. `tools/extract_prototype` (Python, run once, output committed):
1. Reads each `prototype/<Frame>.dc.html` file saved from the Claude Design canvas, and writes the plain-text copies to `prototype/txt/` (generated by `make content-extract`, G0-27).
2. Strips `<script>` and `<svg>`, walks the DOM in order, and maps known structures to blocks: step cards → `steps`, `lang="ar"` paragraphs + following transliteration + English → `phrase`/`quran`, "The four schools" blocks → `schoolDiff`, "Key points" → `keyPoints`, "Words from this lesson" → `wordIds`, "Reflect" → `reflect`.
3. Reads the inline component data (Path stages, Quiz questions, Tour profiles, Today and Times snapshots, Schools compared `DATA`) from the scripts as JSON.
4. Writes YAML and Markdown into `content/`, plus a report of anything it couldn't map, which is fixed by hand.
5. A parity test (CT-11) compares the plain text of each lesson in the built pack with the prototype's text (normalised whitespace) to prove nothing was lost.

### 6.3 On-device AI (Apple Foundation Models): not in the MVP

The MVP ships with no generative AI and no chat. Religious answers must come from reviewed content, and a model can't promise that. Phase 2 may add a **lesson finder**: the user types a question, the on-device model (`LanguageModelSession` with a `@Generable` struct whose only fields are ids from a closed list of lesson and word ids) picks where to send them, and the app shows that reviewed lesson. The model's own words are never shown. Devices without Apple Intelligence, or with it turned off, get keyword search over titles and words. This needs its own ADR and a privacy review before it's built.

---

## 7. Security and privacy

| Threat | Control |
|---|---|
| API key leak | Key only in the API server's environment (`ISLAMICAPI_KEY`); gitleaks on every PR and on the built `.ipa`'s strings |
| Abuse of the API | Pydantic validation on every input, slowapi per-IP limits (IP held in memory only), response size caps, request body limit 8 KB, no CORS needed (native client only) |
| Location privacy | Coordinates rounded to 2 dp before leaving the device; uvicorn access logs drop query strings; no background location; When In Use permission only |
| Sensitive data (religion) | No identifiers in the MVP; PostHog off until the user opts in, never identified, no person profiles, IP capture disabled; Sentry `sendDefaultPii = false`, `beforeSend` strips intention and reflection text |
| Local data | Intention and reflection notes in SwiftData with file protection `.complete`; excluded from analytics and crash reports; optional **Face ID lock** (LocalAuthentication, `.deviceOwnerAuthentication` so the passcode works as a fallback) before notes are shown; "Export my data" and "Reset progress" in Settings |
| Content tampering | SHA-256 manifest check; packs served over HTTPS from Supabase Storage; the app falls back to the bundled pack |
| Database exposure | RLS enabled on every Supabase table with no policies for `anon` or `authenticated` in the MVP, so only the API's server role can read or write. The service credentials live only on the API server |
| Supply chain | `Package.resolved` and `uv.lock` committed; Dependabot weekly; `pip-audit` in CI; a new dependency needs an ADR line |
| Phase 2 accounts | Clerk iOS SDK (Sign in with Apple and email; session in the Keychain). FastAPI verifies the Clerk JWT on every `/me/*` route against Clerk's JWKS. Clerk is set up as a Supabase third-party auth provider, and RLS policies compare `auth.jwt()->>'sub'` to `user_id`. Clerk webhooks (`user.deleted`) are verified with Svix and delete the user's rows |

Compliance targets: PIPEDA (Canada) and GDPR-grade practices (consent, minimisation, export, deletion), Apple's App Store privacy label and privacy manifest (`PrivacyInfo.xcprivacy`).

---

## 8. Environments and delivery

| Env | App | Backend | Who uses it |
|---|---|---|---|
| `dev` | Xcode debug build on the simulator | `uvicorn --reload` locally + `supabase start` + `mock_upstream` | Agents, CI |
| `staging` | TestFlight internal and external testing | Staging API + Supabase staging project | Beta testers |
| `production` | App Store | Production API + Supabase production project | Everyone |

The API runs as one container (Dockerfile in `api/`) on a managed host chosen in ADR 014. It is stateless, so it can scale or move without data migration.

**CI (GitHub Actions) on every PR:**
- `ios.yml` (macOS runner, Xcode 26; started by hand since 13 Dec 2026, `gh workflow run ios --ref <branch>`, because GitHub-hosted macOS minutes are metered for a private repository; `make ci-ios` runs the same steps on a Mac): SwiftLint → `xcodebuild build` → `xcodebuild test` (unit, snapshot, UI journeys on two simulators) → bundle size check.
- `api.yml` (Linux): ruff → mypy → `pytest` (with coverage) → `pip-audit`.
- `content.yml`: `make content-check` (schema, counts, Arabic integrity, style lint, review records).
- `gitleaks.yml`: secret scan of the diff and history.

**Release:** `main` is always releasable. Tag `vX.Y.Z` → fastlane builds and uploads to TestFlight → manual promotion to the App Store. Content-only corrections ship as a verified pack (§5.4). API deploys on merge to `main` after tests pass, staging first.

---

## 9. Observability

| Signal | Tool | Alert |
|---|---|---|
| App crashes and errors | sentry-cocoa | Crash-free sessions < 99.5% over 24 h |
| API errors and latency | sentry-sdk[fastapi] | Error rate > 2% over 15 min; p95 > 1.5 s |
| Upstream API health | Synthetic check of `/health/upstream` every 15 min (Toronto, today) | 3 consecutive failures |
| API vs device time drift | Sentry warning events | > 10 events a day |
| Product funnel | PostHog iOS SDK (opt-in only) | Weekly review, no paging |

Logs never include coordinates, intention text, reflection text or check-in answers.

---

## 10. Failure modes

| Failure | User impact | Behaviour |
|---|---|---|
| No network on first launch | No API times | Device-calculated times; "Calculated on your phone" note; retry silently later |
| islamicapi.com down or returns an unexpected shape | None if cached | API returns 502; cached times; device fallback for gaps |
| Location denied | No local times | City picker; Toronto never assumed silently in production |
| Compass unavailable or not calibrated | No live dial | Manual dial + bearing in degrees + tips |
| Time zone or DST change | Wrong reminders | Time zone notification reschedules; daily reschedule as a backstop |
| Bad correction pack | Wrong text | Hash or schema check rejects it; bundled pack used |
| SwiftData migration failure | App can't read progress | Migration stages tested on fresh install and upgrade; on failure keep the old store, report to Sentry, show content read-only |
| Face ID unavailable or fails | Notes locked | Falls back to the device passcode; if neither is set, the lock setting is hidden |

---

## 11. Architecture decision records

Recorded in `docs/adr/` (index in `docs/adr/README.md`). 001 to 010 were accepted on 29 Nov 2026; 001 and 009 are **superseded** by 011 and 012.

| ADR | Decision | Status |
|---|---|---|
| 001 | Expo + React Native + TypeScript for iOS and Android | Superseded by 011 |
| 002 | Content as validated data packs, bundled; downloads for corrections only | Accepted (tooling now Python, see 015) |
| 003 | islamicapi.com only from our server; key never in the client | Accepted (server now FastAPI, see 013) |
| 004 | On-device calculation as the offline fallback for prayer times | Accepted (library now Adhan Swift) |
| 005 | Qiblah computed on the device | Accepted |
| 006 | No accounts in the MVP; on-device storage is the source of truth | Accepted (store now SwiftData) |
| 007 | Local notifications only, rolling 12-day window | Accepted |
| 008 | Analytics opt-in, anonymous, PostHog | Accepted |
| 009 | Monorepo with lint-enforced module boundaries | Superseded by 012 |
| 010 | Design tokens as the only source of colour and spacing values | Accepted |
| 011 | Native iOS only: SwiftUI, Swift 6, iOS 26+. Android later | Accepted (1 Dec 2026) |
| 012 | Module boundaries as local Swift packages | Accepted (1 Dec 2026) |
| 013 | FastAPI + Pydantic v2 + slowapi replaces Supabase Edge Functions; Supabase keeps Postgres (RLS on every table) and Storage | Accepted (1 Dec 2026) |
| 014 | API hosting: one stateless container on a managed host (Railway preferred, Fly.io as fallback) | Proposed |
| 015 | Content tools in Python with Pydantic; JSON Schema is the contract with Swift | Accepted (1 Dec 2026) |
| 016 | Free forever: no StoreKit, no in-app purchases, no subscriptions; no AI chat at launch | Accepted (1 Dec 2026) |
| 017 | Pinned versions (Xcode, Swift, Python, uv, tools, CI pins) | Accepted (1 Dec 2026) |
| 018 | Optional account and sync with Clerk (Phase 2, designed, not built) | Proposed |
| 019 | Lesson finder with the on-device Foundation Models (Phase 2, designed, not built) | Proposed |
| 020 | Third-party Swift code for G1: Adhan Swift 1.5.0 (`UsoolPlatform`), Swift OpenAPI Generator 1.14.4 (build tool), Runtime 1.13.4 and HTTP Types 1.8.0 (`UsoolAPI`), as vendored local targets | Accepted (2 Dec 2026) |
| 026 | iOS crash reporting and opt-in analytics: Sentry 9.37.0 through `sentry-apple-binaries` (exact pin, `UsoolPlatform` only, needs an ST-5 amendment), PostHog through a typed client with no SDK; privacy configuration; the `UsoolPlatform` protocols | Proposed |

New decisions follow the template in the `documentation-and-adrs` skill.

---

## 12. Phase 2 and 3 extensions (designed for, not built)

- **Accounts and sync (Clerk):** optional "Back up and sync" in Settings, never required. The Clerk iOS SDK handles Sign in with Apple and email and keeps tokens in the Keychain. New tables (`user_progress`, `user_prayer_log`, `user_notes_meta`) with `user_id text` and RLS on the Clerk subject. FastAPI `/me/sync` verifies the Clerk JWT and applies last-write-wins per row (`updated_at`), except the prayer log, which merges as a set. Intention and reflection text never syncs unless the user turns that on separately. Rate limiting on `/me/*` is per user (slowapi keyed on the Clerk subject; Redis token bucket if more than one API instance runs).
- **Lesson finder (Foundation Models):** see §6.3.
- **Mentor matching:** `mentor_requests` table, created by the user, routed to a partner's coordinator by email; no in-app messaging until a safeguarding review is complete.
- **Masjid dashboard:** aggregated, k-anonymous (k ≥ 10) cohort progress for partners, only for users who opt in to "share my progress with {partner}".
- **Android:** a native Kotlin and Jetpack Compose app reusing the same API, content pack and JSON Schema. Not before the iOS app has proven activation (Roadmap §5).
- **Localisation:** content packs per locale (`content/fr/…`) with their own ReviewRecords; String Catalogs for UI strings.
