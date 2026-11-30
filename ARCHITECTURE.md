# ARCHITECTURE.md · Usool

**Status:** v1.0 · **Last updated:** 29 Nov 2026 · **Owner:** Architect agent (reviewed by the orchestrator and Josh)
**Short version for agent context windows:** `ARCHITECTURE-ESSENTIALS.md`
**Requirements this serves:** `docs/04-product-requirements-doc.md`

---

## 1. Architectural drivers

These five forces shape every decision below. When a choice is unclear, rank options against them in this order.

1. **Correctness of religious content.** A misvowelled verse or a wrong ruling is a serious failure. Content is data, reviewed by people, versioned and hashed; code never edits it.
2. **Works offline, at prayer time, on a cheap phone.** Lessons, guides, words and 30 days of prayer times live on the device.
3. **Privacy by default.** No account, no identifiers, precise location never leaves the phone. Religious affiliation is sensitive data.
4. **No secrets in the client.** The islamicapi.com key is only ever used server-side.
5. **Small team of agents, one human.** Boring, well-documented technology; strict module boundaries so agents can work in parallel without collisions.

---

## 2. System context

```
                         ┌──────────────────────────────┐
                         │          User's phone          │
                         │  ┌──────────────────────────┐  │
                         │  │        Usool app           │  │
 GPS / compass / clock ─▶│  │ Expo (React Native, TS)    │  │
                         │  │  • content packs (bundled) │  │
                         │  │  • SQLite (progress, cache)│  │
                         │  │  • adhan (offline times)   │  │
                         │  │  • local notifications     │  │
                         │  └──────────┬───────────────┘  │
                         └─────────────┼──────────────────┘
                                       │ HTTPS (rounded area, no IDs)
                     ┌─────────────────▼──────────────────┐
                     │              Supabase               │
                     │  Edge Functions (Deno)              │
                     │   prayer-times · fasting · nisab    │
                     │   report-content · config           │
                     │  Postgres (cache, partners, config) │
                     │  Storage (OTA content packs)        │
                     └───────┬───────────────────┬────────┘
                             │ api_key (secret)  │
                  ┌──────────▼─────────┐   ┌─────▼──────────────┐
                  │   islamicapi.com    │   │ Sentry · PostHog    │
                  │ prayer-time, fasting│   │ (crash; opt-in      │
                  │ zakat-nisab         │   │  anonymous usage)   │
                  └─────────────────────┘   └────────────────────┘

 Build time only:  islamicapi.com asma-ul-husna + dua  ──▶  content pipeline ──▶ scholar review ──▶ content pack
                   quranenc.com Uthmani text           ──▶
```

---

## 3. Repository layout (pnpm monorepo, Turborepo)

```
usool/
├─ apps/
│  ├─ mobile/                 Expo app (Expo Router)
│  │  ├─ app/                 routes only: thin screens that compose features
│  │  ├─ src/features/        one folder per feature (see §4.2)
│  │  ├─ src/platform/        wrappers for device APIs (location, heading, haptics, notifications, keep-awake)
│  │  ├─ src/db/              Drizzle schema, migrations, repositories
│  │  └─ src/i18n/            en.json (all UI strings)
│  ├─ storybook/              Storybook (RN on device + web build for visual tests)
│  └─ web/                    (Phase 2) marketing site rendering guides from content packs
├─ packages/
│  ├─ design-tokens/          tokens.ts: the only place hex values live
│  ├─ ui/                     component library (11 UI Kit)
│  ├─ content/                Zod schema, loaders, validators, content tests
│  ├─ domain/                 pure TS: prayer-time selection, qiblah maths, zakat, progress, tour profiles
│  └─ api-client/             typed client for Edge Functions
├─ content/                   SOURCE content: YAML + Markdown per lesson, words, names, check-ins
│  ├─ stages.yaml
│  ├─ lessons/1.1-advice-for-the-journey.md …
│  ├─ words.yaml · names.yaml · checkins/*.yaml · tour.yaml · copy/*.yaml
│  └─ reviews/*.yaml          ReviewRecord per lesson
├─ supabase/
│  ├─ functions/              prayer-times, fasting, nisab, report-content, config
│  ├─ migrations/             SQL, forward-only
│  └─ seed/                   partner_orgs, teacher_services (verified)
├─ tools/
│  ├─ extract-prototype/      one-off: dc.html → content YAML (§6.2)
│  └─ build-content/          YAML/MD → validated JSON pack + manifest + SHA-256
├─ docs/                      the 13 product docs + adr/
├─ e2e/                       Maestro flows
├─ AGENTS.md · CLAUDE.md · ARCHITECTURE.md · ARCHITECTURE-ESSENTIALS.md
└─ .github/workflows/
```

**Dependency rule (enforced with eslint-plugin-boundaries):**
`app/ → features → ui, domain, api-client, db, platform → design-tokens`. `domain` imports nothing from React or Expo. `ui` imports nothing from `features`, `db` or `api-client`. Screens never import `db` directly.

---

## 4. Mobile app architecture

### 4.1 Layers

| Layer | Contains | Rules |
|---|---|---|
| **Routes** (`app/`) | Expo Router files | ≤ 40 lines each; compose a feature's screen component; no logic |
| **Features** (`src/features/*`) | Screens, feature hooks, view models | Own their data fetching through repositories and query hooks |
| **UI** (`packages/ui`) | Presentational components | Props in, events out; no data access |
| **Domain** (`packages/domain`) | Pure functions | 100% unit-tested; deterministic (inject `now` and locale) |
| **Data** (`src/db`, `packages/api-client`, `packages/content`) | SQLite repositories, Edge Function client, content loader | The only code that touches storage or network |
| **Platform** (`src/platform`) | Thin wrappers over Expo modules | Mockable interfaces for tests |

### 4.2 Features

| Feature | Screens | Key domain functions |
|---|---|---|
| `opening` | Opening | `opening.shouldShow(lastShownAt, now)` |
| `onboarding` | Welcome, Tour | `tour.profileFor(startPoint)` |
| `today` | Today | `prayer.next(times, now)`, `progress.dimensions(progress)`, `progress.continueLesson(...)` |
| `path` | Path | `path.view(stages, progress, filter)` |
| `lesson` | Lesson renderer, templates, check-in | `checkin.reduce(state, action)` |
| `prayer` | Prayer tab, How to pray, Large steps, Reference | `prayer.times(...)`, `prayer.avoidWindows(...)` |
| `qiblah` | Qiblah | `qiblah.bearing(lat, lon)`, `qiblah.distanceKm(...)`, `qiblah.turn(bearing, heading)` |
| `zakat` | Zakah lesson | `zakat.result(amount, nisab)` |
| `words` | Words, 99 Names | n/a |
| `heart` | Heart | n/a |
| `circle` | Circle | `circle.nearby(partners, place, radiusKm)` |
| `settings` | Settings | `notifications.plan(times, prefs, now)` |

### 4.3 State

- **Persistent user state** (progress, prayer log, profile): SQLite via Drizzle repositories. Writes are synchronous from the UI's point of view (optimistic), committed in a transaction.
- **Remote data** (prayer times, nisab, partners, config): TanStack Query with a SQLite persister; `staleTime` per §5.
- **Ephemeral UI state** (current tour step, quiz state, filter chip): component state or a small Zustand store per feature. No global god-store.
- **Content**: loaded once at startup from the bundled pack (or a newer verified OTA pack) into an in-memory read-only index keyed by lesson id.

### 4.4 Startup sequence

```
t=0      Native splash (solid black, matches Opening) → JS bundle loads
t≈0.5s   Render Opening immediately from bundled assets (no awaits before first paint)
         In parallel:
           1. open SQLite, run pending migrations
           2. load content pack (bundled or verified OTA pack)
           3. read profile → location → today's prayer times from cache
           4. if cache missing/stale and online → fetch /prayer-times (timeout 2.5 s)
           5. reschedule notifications if the plan's inputs changed
t≥2.0s   When (min 2 s elapsed) AND (steps 1–3 done) → route to /welcome or /(tabs)/today
t=3.0s   Hard cap: route anyway; Today shows skeleton then fills
```

---

## 5. Data flows

### 5.1 Prayer times

```
Today/Prayer needs times for [today … today+29]
  └─ query key: ['times', areaKey, method, school, fromDate]
       ├─ SQLite cache hit for all dates? → use, mark fresh
       └─ else, if online → GET /prayer-times?lat&lon&from&days=30&method&school
             Edge Function:
               validate (lat −90..90, lon −180..180, days ≤ 30, method ∈ allowed, school ∈ {1,2})
               for each date: DB cache hit? else call islamicapi.com (key from secret), store
               return normalised JSON
          └─ on success → write SQLite cache (source=api)
          └─ on failure/offline → adhan on device for missing dates (source=device)
```

- `areaKey` = `lat.toFixed(2),lon.toFixed(2)` computed **on the device**; full coordinates never leave it.
- Hanafi users need both ʿAsr times (Today shows the other in the description), so the app requests `school=1` and `school=2` and merges.
- Daily at first open, the window rolls forward; at most one network call per day per area.
- **Parity test:** for the QA city set, device-calculated times must be within ±2 minutes of the API. If the API and device disagree by more than 5 minutes on any prayer, Sentry gets a warning event (no location attached, only area key and method).

### 5.2 Notifications

`notifications.plan()` is a pure function: (times for 12 days, prefs, quiet hours, now) → list of `{prayer, fireAt, title, body}` (≤ 60). The platform wrapper diffs the plan against `notification_schedule` and cancels/schedules only what changed. Triggered by: app start (once a day), location change, method/school change, prefs change, timezone change (`expo-localization` listener).

### 5.3 Qiblah

All on device: bearing and distance from §6.11 of the PRD; heading from `Location.watchHeadingAsync` at ~10 Hz, low-pass filtered (α = 0.25), screen-orientation adjusted. UI updates throttled to 30 fps; screen-reader announcements throttled to one per 2 s and only when the turn instruction changes by ≥ 5°.

### 5.4 Content pipeline

```
content/ (YAML + MD, human-edited, PR-reviewed)
   │  tools/build-content
   ├─ parse → Zod validate → cross-reference checks (ids, word links, next links, counts)
   ├─ Arabic integrity: Quran blocks compared to the pinned quranenc.com Uthmani snapshot (exact match)
   ├─ style lint: no em dashes, transliteration rules, banned words list, ﷺ after "the Prophet"
   ├─ review gate: every lesson has a ReviewRecord whose reviewedAt ≥ last content change
   └─ emit content-pack.json + manifest.json {version, sha256, lessonCount, …}
            │
            ├─ bundled into the app binary (default)
            └─ uploaded to Supabase Storage for OTA fixes (Phase 1: typo/correction only)
```

**OTA content rule:** the app downloads a newer pack only if `manifest.minAppVersion ≤ appVersion`, the SHA-256 matches, and the schema version is supported. Otherwise it keeps the bundled pack. Corrections to religious content ship OTA within 24 hours of scholar approval.

### 5.5 Content reports

"Report an issue with this lesson" → `POST /report-content {lessonId, blockId, contentVersion, message, appVersion}` → rate-limited insert into `content_reports` → daily digest to the content owner. No user id, no IP stored.

---

## 6. Content architecture

### 6.1 Why content is data

- Scholars review text, not code. A YAML diff is readable by a reviewer.
- One renderer, six templates (`article`, `guide`, `prayerSteps`, `prayerTimes`, `zakat`, `schools`) instead of 49 hand-built screens.
- The same pack feeds the Phase 2 website (SEO guides) with identical, reviewed wording.

### 6.2 Extracting the prototype

The prototype's 64 frames are the first draft of the content. `tools/extract-prototype` (Node, run once, output committed):
1. Reads each `project/*.dc.html` file saved from the canvas.
2. Strips `<script>` and `<svg>`, walks the DOM in order, and maps known structures to blocks: step cards → `steps`, `lang="ar"` paragraphs + following transliteration + English → `phrase`/`quran`, the "The four schools" blocks → `schoolDiff`, "Key points" → `keyPoints`, "Words from this lesson" → `wordIds`, "Reflect" → `reflect`.
3. Reads the inline component data (Path stages, Quiz questions, Tour profiles, Today and Times snapshots, Schools compared `DATA`) from the scripts as JSON.
4. Writes YAML/MD into `content/`, plus a report of anything it couldn't map. A human or the Content agent fixes the residue by hand.
5. A snapshot test compares the rendered text of each lesson in the app with the prototype's text (normalised whitespace) to prove nothing was lost.

---

## 7. Security and privacy

| Threat | Control |
|---|---|
| API key leak | Key only in Supabase secrets; CI runs secret scanning (gitleaks) on every PR and on the built JS bundle |
| Abuse of Edge Functions | Input validation (Zod), per-IP rate limits (IP used transiently, not stored), response size caps, CORS locked to app scheme + site |
| Location privacy | Coordinates rounded to 2 dp before leaving the device; Edge Function logs exclude query strings; no background location |
| Sensitive data (religion) | No identifiers in MVP; analytics opt-in with `$ip` disabled and no person profiles; Sentry `sendDefaultPii: false`, breadcrumbs scrubbed of intention and reflection text |
| Local data | Intention and reflection notes stored in SQLite inside the app sandbox; excluded from analytics and crash reports; "Export my data" and "Reset progress" in Settings |
| Content tampering (OTA) | SHA-256 manifest check; packs served over HTTPS from Supabase Storage; app falls back to the bundled pack |
| Supply chain | Lockfile committed; `pnpm audit` and Dependabot weekly; new dependencies need an ADR line |
| Phase 2 auth | Supabase anonymous sign-in linked later to Apple/Google/email; RLS `user_id = auth.uid()` on every user table |

Compliance targets: PIPEDA (Canada) and GDPR-grade practices (consent, minimisation, export, deletion), Apple App Store privacy label, Google Play Data safety form.

---

## 8. Environments and delivery

| Env | App | Backend | Who uses it |
|---|---|---|---|
| `dev` | Expo dev client | Local Supabase (`supabase start`) with a mock islamicapi server | Agents, CI |
| `preview` | EAS internal distribution per PR | Supabase preview branch | Reviewers |
| `staging` | TestFlight / Play internal testing | Supabase staging project | Beta testers |
| `production` | App Store / Google Play | Supabase production project | Everyone |

**CI (GitHub Actions) on every PR:** typecheck → lint (incl. boundaries, no-raw-hex, i18n) → unit tests (domain, content, ui) → content build + validation → Storybook visual snapshots → Maestro smoke flows on an Android emulator → secret scan → bundle size check.
**Release:** `main` is always releasable. Tag `vX.Y.Z` → EAS Build → submit to TestFlight and Play internal → manual promotion. Content-only fixes → EAS Update to the matching runtime version.

---

## 9. Observability

| Signal | Tool | Alert |
|---|---|---|
| App crashes, JS errors | Sentry | Crash-free sessions < 99.5% over 24 h |
| Edge Function errors and latency | Supabase logs + Sentry for Deno | Error rate > 2% over 15 min; p95 > 1.5 s |
| Upstream API health | Synthetic check every 15 min (Toronto, today) | 3 consecutive failures |
| API vs device time drift | Sentry warning events | > 10 events/day |
| Product funnel | PostHog (opt-in only) | Weekly review, no paging |

Logs never include coordinates, intention text, reflection text or check-in answers.

---

## 10. Failure modes

| Failure | User impact | Behaviour |
|---|---|---|
| No network on first launch | No API times | Device-calculated times; "Calculated on your phone" note; retry silently later |
| islamicapi.com down | None if cached | Cached times; device fallback for gaps |
| Location denied | No local times | City picker; Toronto never assumed silently in production |
| Compass unavailable / denied | No live dial | Manual dial + bearing in degrees + tips |
| Timezone or DST change | Wrong reminders | Listener reschedules; daily reschedule as backstop |
| Bad OTA content pack | Wrong text | Hash/schema check rejects it; bundled pack used |
| SQLite migration failure | App can't read progress | Migration in a transaction; on failure keep old schema, report to Sentry, show content read-only |

---

## 11. Architecture decision records

Recorded in `docs/adr/`. Initial set (all **Accepted**, 29 Nov 2026):

| ADR | Decision |
|---|---|
| 001 | Expo + React Native + TypeScript for iOS and Android |
| 002 | Content as validated data packs, bundled; OTA for corrections only |
| 003 | islamicapi.com via Supabase Edge Functions; key never in the client |
| 004 | adhan on device as the offline fallback for prayer times |
| 005 | Qiblah computed on device |
| 006 | No accounts in the MVP; SQLite on device is the source of truth |
| 007 | Local notifications only, rolling 12-day window |
| 008 | Analytics opt-in, anonymous, PostHog |
| 009 | Monorepo with enforced module boundaries |
| 010 | Design tokens as the only source of colour and spacing values |

New decisions follow the template in the `documentation-and-adrs` skill.

---

## 12. Phase 2 and 3 extensions (designed for, not built)

- **Accounts and sync:** add `user_id` to progress tables server-side; client keeps SQLite as source of truth and syncs with last-write-wins per row (`updated_at`), except `prayer_log` which merges as a set.
- **Mentor matching:** `mentor_requests` table, created by the user, routed to a partner's coordinator by email; no in-app messaging until a safeguarding review is complete.
- **Masjid dashboard:** aggregated, k-anonymous (k ≥ 10) cohort progress for partners, only for users who opt in to "share my progress with {partner}".
- **Localisation:** content packs per locale (`content/fr/…`) with their own ReviewRecords.
