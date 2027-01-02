# 04 · Product Requirements Document (PRD)

**Product:** Usool · **Version:** MVP (Phase 1) · **Status:** v2.0, ready for build · **Last updated:** 1 Dec 2026
**Owner:** Josh Kapur (product) · **Build:** the orchestrator and six subagents in AGENTS.md
**Source of truth for look and behaviour:** the Claude Design prototype (64 frames). Build "as close as possible" to it; every deviation is listed in §9.
**Reads with:** ARCHITECTURE.md, 03 Design System, 09 Content Spec, 11 UI Kit, 13 QA Plan
**v2.0 change:** native iPhone app in SwiftUI (iOS 26+) with a FastAPI backend, in place of Expo for iOS and Android. Free, no payments, no AI chat. Screen behaviour in §6 is unchanged.

---

## 1. Summary

Usool is a free, ad-free iPhone app that turns *Being Muslim: A Practical Guide* into a 7-stage, 49-lesson path for new Muslims, with the practice tools (wudu guide, prayer walkthrough, prayer times, qiblah compass, zakah calculator) built into the lessons, and the four Sunni schools shown wherever they differ.

### 1.1 Goals (MVP)
1. A new Muslim can learn and perform wudu and the prayer correctly using only the app.
2. All 49 lessons, the Words, the 99 Names and the Heart content are available offline.
3. Today's prayer times, the qiblah and the nisab are accurate for the user's location and school.
4. Zero ads, no payments, no account required, no personal data leaves the phone without consent.

### 1.2 Non-goals (MVP)
Android (later, see Roadmap §5) · accounts and sync (Phase 2, optional, via Clerk) · in-app purchases, subscriptions or tips inside the app · AI chat or any AI-generated text · in-app chat with people · audio recitation · full Quran reader · community feed · dark mode · languages other than English · iPad layouts (runs, not optimised) · web app for end users.

---

## 2. Platforms and constraints

| Item | Requirement |
|---|---|
| Platform | iPhone, iOS 26 or later, portrait. (iOS 26 runs on iPhone 11 and later and iPhone SE 2nd generation and later) |
| Reference devices | iPhone 17 (402 pt), iPhone 15 (393 pt, closest to the prototype's 390 pt frames), iPhone SE 3rd generation (375 pt), iPhone 11 (oldest supported, used for performance budgets) |
| Offline | Everything except live prayer-time refresh, nisab refresh, the Circle directory refresh and content reports works offline. 30 days of prayer times cached |
| Performance | Launch to first frame of Opening < 0.8 s; Opening to interactive Today ≤ 3.0 s on iPhone 11; lesson open < 300 ms; no dropped frames while scrolling on reference devices |
| App size | < 40 MB download |
| Accessibility | WCAG 2.2 AA; Dynamic Type up to the largest accessibility size (AX5); VoiceOver complete; Reduce Motion respected |
| Privacy | No account; analytics opt-in; precise location never leaves the device; optional Face ID lock on private notes |

---

## 3. Tech stack

| Layer | Choice | Why |
|---|---|---|
| App | **SwiftUI**, **Swift 6** (strict concurrency), deployment target **iOS 26** | Native feel and performance, first-class access to location, heading, haptics, notifications and biometrics; no cross-platform layer to fight |
| Navigation | `TabView` (iOS 18+ `Tab` API) with the system bar hidden and a **custom tab bar** from `UsoolUI`; one `NavigationStack` per tab with typed paths | Matches the prototype's tab bar exactly; deep links push typed destinations |
| UI | `UsoolUI` package built on SwiftUI + `UsoolDesign` tokens (no third-party UI framework) | The design system is small and custom |
| Lists | `LazyVStack` / `List` with stable ids | Smooth for 99 Names and 58 Words on older iPhones |
| Local data | **SwiftData** with `VersionedSchema` and a `SchemaMigrationPlan` | Durable, queryable progress and caches; migrations in code and tested |
| App state | `@Observable` view models per feature; `@AppStorage` for small settings behind a repository | Small, predictable, testable |
| Content | JSON content pack generated from `content/` (YAML + Markdown) and validated with **Pydantic** at build time; bundled in the app; decoded with `Codable` | Offline by default; content is reviewable text in git |
| Prayer times | **islamicapi.com** through the FastAPI server; **Adhan Swift** (Batoul Apps) on the device as the offline fallback | The key never ships; reminders still work with no network |
| Hijri date | From the API; offline fallback `Calendar(identifier: .islamicUmmAlQura)` | No extra library |
| Qiblah | On-device great-circle bearing + `CLLocationManager` heading (true north when available) | No network; same maths as the prototype |
| Notifications | **UserNotifications**, local only | No push server; no device tokens to store |
| Haptics | SwiftUI `.sensoryFeedback` | System haptics, respects user settings |
| Keep awake | `UIApplication.shared.isIdleTimerDisabled` in guide and large-steps modes, restored on exit | |
| Biometrics | **LocalAuthentication**, optional Face ID lock on intention and reflection notes (passcode fallback) | Notes are the most personal data in the app |
| Backend | **FastAPI** + uvicorn, **Pydantic v2** for every request, response and upstream payload, **slowapi** rate limits, httpx, SQLAlchemy 2 async | Small, typed, easy to test with pytest |
| Database | **Supabase Postgres**, RLS enabled on every table; **Supabase Storage** for content correction packs | Managed Postgres; nothing user-identifying stored in the MVP |
| Analytics | **PostHog iOS SDK**, opted out until the user says yes, never identified, no person profiles, IP capture off | Funnel and activation metrics without identity |
| Crash reporting | **sentry-cocoa** (app) and **sentry-sdk[fastapi]** (API), PII off, notes scrubbed | Crash-free rate target |
| Build and release | Xcode 26, GitHub Actions (macOS runners for iOS), **fastlane** to TestFlight and the App Store | |
| Testing | **Swift Testing** for logic, snapshot tests for components, **XCUITest** for journeys and accessibility audits, **pytest** for the API and content tools, all written test-first | See 13 QA Plan |
| Fonts | Plus Jakarta Sans, Amiri (bundled, OFL) | Match the prototype; Amiri covers Quranic Arabic |
| Phase 2 | **Clerk iOS SDK** (Sign in with Apple and email, tokens in the Keychain) for optional sync; Clerk as a Supabase third-party auth provider; Svix-verified Clerk webhooks; **Foundation Models** lesson finder with `@Generable` output limited to lesson and word ids | Designed now (ARCHITECTURE §12), not built in the MVP |
| Not used | StoreKit (the app is free), Vision OCR, any server-side LLM | Don't fit Usool's purpose (ADR 016) |

Versions: pin exact versions in `Package.resolved` and `uv.lock` at project start, using the versions the official docs recommend (source-driven-development skill). Don't upgrade during the MVP without an ADR.

---

## 4. Information architecture

### 4.1 Tabs (custom bottom bar, always visible on tab screens)

| Tab | Destination | Prototype frame |
|---|---|---|
| Today | `Tab.today` | 02 Today |
| Path | `Tab.path` | 03 The Path |
| Prayer | `Tab.prayer` | 07 Five daily prayers |
| Words | `Tab.words` | 09 Words |
| Heart | `Tab.heart` | 10 The heart |

### 4.2 Full destination map

| Destination | Screen | Frame |
|---|---|---|
| `.opening` (root, before tabs) | Opening (dedication) | 00 Opening |
| `.welcome` | Welcome, 3 steps | 01 Welcome |
| `.tour(profile: .new \| .months \| .refresh)` | Quick tour | 01b/c/d + Tour component |
| `.lesson(id)` | Lesson (generic renderer) | 04 and all 2.x to 7.x |
| `.checkIn(lessonId)` | Check-in | 05 Check-in |
| `.lesson("3.3")` | Wudu guide (guide renderer) | 06 Wudu |
| `.lesson("3.5")` | How to pray | 08 How to pray |
| `.largeSteps` | Large-steps prayer mode **NEW** (full-screen cover) | n/a |
| `.lesson("3.6")` | Prayer reference | 08b |
| `.lesson("3.7")` | Opens the Prayer tab with lesson footer | 07 |
| `.lesson("3.9")` | Zakah | 12 Zakah |
| `.lesson("1.4")` | Four schools | 1.4 |
| `.qiblah` | Qiblah compass | Qiblah compass |
| `.names` | 99 Names (one list) | 09b + 09c |
| `.word(setId, wordId)` | Deep link to a word | 09 |
| `.schoolsCompare(part: 1 \| 2)` | Schools compared | 13, 13b |
| `.circle` | Your circle | 11 Circle |
| `.settings(section?)` | Settings **NEW** | n/a |

Deep links: `usool://lesson/3.3` and universal links `https://usool.app/l/3.3` (Associated Domains). Partner links: `https://usool.app/p/{partnerSlug}` (sets the Circle partner and attribution campaign only). Notification taps route to Today.

---

## 5. Data model

### 5.1 Content model (bundled, read-only)

Defined once as Pydantic models in `tools/build_content/schema.py`, exported as `content-schema.json`, and mirrored by `Codable` types in `UsoolContent` (a CI test decodes the real pack and checks it against the schema). Full field rules in 09 Content Spec §2.

```swift
enum SchoolId: String, Codable { case hanafi, maliki, shafii, hanbali }
enum StartPoint: String, Codable { case new, months, refresh }

struct Stage: Codable, Identifiable {
  let id: String              // "1"..."7"
  let num: Int
  let dimLabel: String        // "Iman · Belief"
  let title: String           // "What Muslims believe"
  let about: String
  let dimension: Dimension    // .islam | .iman | .ihsan, for Today's three bars
  let lessonIds: [String]     // ordered
}

struct Lesson: Codable, Identifiable {
  let id: String              // "3.3"
  let stageId: String
  let order: Int              // 1-based within stage
  let slug: String            // "wudu"
  let title: String
  let pathTitle: String?      // title used on the Path if different
  let minutes: Int
  let essential: Bool
  let template: Template      // .article | .guide | .prayerSteps | .prayerReference | .prayerTimes | .zakat | .schools
  let intro: String?
  let blocks: [Block]
  let keyPoints: [String]?
  let wordIds: [String]?
  let reflect: String?
  let checkInId: String?
  let next: NextLink?         // { lessonId, label }
  let followsSchool: String   // a SchoolId raw value or "all"
  let review: ReviewRecord    // who verified, when, against what
  let contentVersion: String
}

enum Block: Codable {          // decoded from {"type": ...}
  case heading(id: String, level: Int, text: String)
  case paragraph(id: String, text: String)                // inline **bold** and *italic* only
  case list(id: String, style: ListStyle, items: [String]) // .bullet | .check
  case phrase(id: String, ar: String, translit: String, en: String, source: String?, apiRef: String?)
  case quran(id: String, ref: String, ar: String, translit: String?, en: String)
  case quote(id: String, text: String, ref: String)
  case steps(id: String, steps: [Step])
  case checklist(id: String, title: String, items: [String])
  case table(id: String, columns: [String], rows: [[String]], note: String?)
  case schoolDiff(id: String, topic: String, rows: [SchoolDiffRow])   // { schools: [SchoolId], text }
  case callout(id: String, tone: CalloutTone, text: String)           // .note | .aid
  case imams(id: String)
  case nisab, zakatCalculator
  case recipients(items: [String])
  case link(id: String, label: String, to: String)
}

struct Step: Codable { let n: Int; let title: String; let count: String?; let tag: StepTag?   // .essential | .recommended
                       let body: String; let posture: Posture?; let phrase: Phrase?; let note: String? }
struct Word: Codable { let id, translit, en, ar, definition: String; let set: Dimension }
struct DivineName: Codable { let n: Int; let translit, ar, en, meaning: String }
struct CheckIn: Codable { let id, lessonId: String; let questions: [Question]; let passMessage: String; let next: NextLink? }
struct TourProfile: Codable { let id: StartPoint /* fields exactly as the prototype's PROFILES */ }
struct ReviewRecord: Codable { let sources: [String]; let reviewedBy: [String]; let reviewedAt: String; let notes: String? }
```

Counts the build must match (CI test): 7 stages · 49 lessons · 12 essential lessons · 58 words (16 iman, 25 islam, 17 ihsan) · 99 Names · 3 tour profiles × 8 stops.

### 5.2 Local data (SwiftData on the device)

`UsoolSchemaV1` holds ten models. Small settings live in `@AppStorage` behind the `Settings` repository.

| Model | Properties | Notes |
|---|---|---|
| `Profile` (one) | `startPoint`, `school` (5 values incl. `unsure`), `intention` (String?), `welcomeCompletedAt`, `tourCompletedAt`, `locationMode` (`device`/`city`/`none`), `placeName`, `latitude`, `longitude` (full precision, never sent), `timeZoneId`, `calcMethod` (Int, default 2 = ISNA), `createdAt` | |
| `LessonProgress` | `lessonId` (unique), `status` (`notStarted`/`inProgress`/`completed`), `startedAt`, `completedAt`, `lastBlockId`, `contentVersion` | |
| `CheckinAttempt` | `lessonId`, `attemptNo`, `score`, `total`, `answers` ([Int]), `createdAt` | |
| `ReflectionNote` | `lessonId` (unique), `text`, `updatedAt` | Private; behind the Face ID lock when it's on; never synced in the MVP |
| `PrayerLogEntry` | `date` (local `YYYY-MM-DD`), `prayer` (`fajr`…`isha`), `markedAt`; unique on (`date`, `prayer`) | Unmarking deletes the entry |
| `DhikrLog` | `date`, `kind` (`salawat`), `count`; unique on (`date`, `kind`) | |
| `HeartCheckin` | `state` (`obey`/`slip`/`ease`/`hardship`), `createdAt` | |
| `PrayerTimesCache` | `date`, `areaKey`, `method`, `school`, `payload` (Data, JSON), `source` (`api`/`device`), `fetchedAt`; unique on (`date`, `areaKey`, `method`, `school`) | `areaKey` = lat/lon rounded to 2 dp |
| `RemoteCache` | `key` (unique), `payload`, `fetchedAt`, `expiresAt` | Nisab, directory, config |
| `NotificationSchedule` | `prayer`, `fireAt`, `requestId` | Rebuilt on change |

`@AppStorage` keys: `asrTime` (Settings' ʿAsr time; unset follows the school), `showArabic` (default true), `analyticsOptIn` (default false), `notesLockEnabled` (default false), `firstPrayerCelebrated`, `essentialsCardShown`, `pathFilter`, `currency`, per-prayer notification switches, quiet hours.

### 5.3 Server (Supabase Postgres)

RLS is enabled on every table. In the MVP there are no policies for the `anon` or `authenticated` roles, so the only way in is the FastAPI server's own database role.

| Table | Purpose | Reached through |
|---|---|---|
| `cache_prayer_times` (`area_key`, `date`, `method`, `school`, `payload` jsonb, `fetched_at`) | Response cache for islamicapi.com | `/prayer-times` |
| `cache_api` (`endpoint`, `params_hash`, `payload`, `fetched_at`, `ttl_s`) | Nisab, fasting and other cached calls | `/nisab`, `/fasting` |
| `partner_orgs` (`id`, `slug`, `name`, `type` masjid/org/circle, `city`, `lat`, `lon`, `jumuah` jsonb, `new_muslim_circle` jsonb, `contact_url`, `schools` text[], `verified_at`, `active`) | Circle → Near you | `/directory` (active rows verified within 12 months) |
| `content_reports` (`id`, `lesson_id`, `block_id`, `content_version`, `message` ≤ 1000 chars, `app_version`, `created_at`) | "Report an issue with this lesson" | `POST /report-content` (rate-limited; no user id, no IP stored) |
| `app_config` (`key`, `value`) | `min_supported_version`, `content_version`, kill switches | `/config` |

No table stores who a user is in the MVP. Phase 2 sync tables are in ARCHITECTURE §12.

### 5.4 Derived values

| Value | Rule |
|---|---|
| Path "x of 49 lessons complete" | Count of `completed` lessons |
| Stage badge | Complete: all done (green). Partial: ≥ 1 done (gold tint). None: muted |
| Today: three dimensions | **Islam** = completed lessons in Stages 3, 6, 7 ÷ 25. **Iman** = Stages 1, 2, 5 ÷ 19. **Ihsan** = Stage 4 ÷ 5. Rounded to whole %. (Prototype values 30/55/10 are illustrative) |
| Continue card | First `inProgress` lesson; else the next not-started lesson in the user's order (Essentials order for `new`, Path order otherwise) |
| Next prayer | First prayer whose start is after now; after ʿIshaʾ, tomorrow's Fajr |
| ʿAsr shown | Standard ʿAsr for Maliki/Shafiʿi/Hanbali/unsure; Hanafi ʿAsr for Hanafi users, with the other shown in the description |

---

## 6. Screen-by-screen UX

Each screen lists: purpose · layout top to bottom · data · states · interactions · acceptance criteria (AC). Copy is in 09 Content Spec; this section names it. Sizes are in points.

### 6.0 Opening (`.opening`) · frame 00

**Purpose:** dedication, every launch.
**Layout:** black background with 14% geometric pattern → Bismillah (Amiri 28, gold) → logo (64 pt) + "Usool" (30/800 white) → 48 × 2 gold rule → dedication (21/600 white, "Sadaqah" in gold 800) → صَدَقَةٌ جَارِيَةٌ (Amiri 24, `#D4D4D4`) → 120 × 3 loading bar (green on `#1F1F1F`) → primary button "Bismillah, let's begin" → link "First time here? Start with Welcome" (first launch only).
**Behaviour:** In the app the buttons are optional: the screen advances by itself when (a) at least 2.0 s have passed and (b) the first data load finished (prayer times from cache or network), capped at 3.0 s. First launch → Welcome; every other launch → Today. Tapping anywhere advances immediately (after 0.5 s minimum so the dedication is seen). The launch screen is solid black so there's no flash before Opening.
**States:** offline → advance at 2 s. Reduce Motion → static bar.
**AC:** shows on 100% of cold launches and on returning from background after > 30 min; never shows twice in a row within 30 min; dedication text matches Content Spec exactly; VoiceOver reads Bismillah, dedication and the Arabic, then focuses the continue control.

### 6.1 Welcome (`.welcome`) · frame 01

Three steps on one scrolling screen in the prototype; in the app, **one step per screen** with "Step n of 3" and Back, because each answer changes what follows.

1. **Starting point:** header Bismillah + "In God's name, the Most Merciful" → "Welcome. We'll take this one step at a time." → body → three `OptionCard`s (copy from prototype). Default `new`.
2. **School of law:** five chips (Hanafi blue, Maliki green, Shafiʿi gold, Hanbali black, Not sure yet). "What's this?" opens lesson 1.4 in a sheet. Note under the chips changes with the choice (Content Spec §7.2). Default `unsure`.
3. **Intention:** "Before you begin, set your intention. The Prophet ﷺ taught that actions are judged by their intentions. Why are you learning this?" + text area (optional, 500 chars) → primary "Begin the path".
**Data written:** `Profile.startPoint`, `Profile.school`, `Profile.intention`, `welcomeCompletedAt`.
**AC:** cannot leave step 1 or 2 without a selection (defaults count); Back preserves answers; "Begin the path" opens the tour for the chosen profile; Welcome never shows again unless the user resets progress.

### 6.2 Quick tour (`.tour`) · frames 01b, 01c, 01d + Tour component

**Layout:** a simulated, non-interactive preview of each tab with a highlight on the tab bar, plus a bottom card: kicker, title, body, 2 or 3 tips, Back / Next. "Skip tour" top right. 8 stops, copy per profile from the prototype's `PROFILES` (Content Spec §7.3).
**Last stop:** "You're ready to begin" + profile's three start lessons as links + "Go to Today".
**AC:** each profile shows its own intro, Continue preview, Path view and first three lessons; tapping a tab in the preview jumps to that stop; Skip → Today and sets `tourCompletedAt`; replay from "?" on Today starts at stop 1 with the current profile; the lesson count shown is derived (49), not hard-coded.

### 6.3 Today (`Tab.today`) · frame 02

**Layout:**
1. Header: "Assalamu alaykum · {Hijri day month}" (13/600 muted) + "Today" (26/800) · right: "?" (replay tour), people icon (Circle) and gear (Settings).
2. **NextPrayerCard** (black): "NEXT PRAYER" · "{Name} · {time}" · Arabic name in gold · description (units, aloud/silent, time rule incl. Hanafi ʿAsr note) · five `PrayerTick`s with name and time · white button "Open the prayer walkthrough" (→ 3.5).
3. **ContinueCard**: kicker "Continue · Stage {n} {title}", Essential tag if essential, lesson title, meta "Lesson {o} of {m} · {steps or min}", progress bar (scroll progress of that lesson).
4. "The three dimensions": three `DimensionCard`s (Islam/Practice, Iman/Faith, Ihsan/Refinement) with gold bars (§5.4); tap → lesson 1.3.
5. **Daily remembrance**: "Send blessings on the Prophet ﷺ, ten times" + `DhikrCounter` (0 to 10, tap to add, wraps after 10).
6. Tab bar.
**First-run variants:** no location → NextPrayerCard shows "Add your location to see today's prayer times" + "Use my location" / "Choose a city". Returning after > 7 days → welcome-back line (Onboarding §5.3). First Friday → Friday lesson card above Continue.
**Interactions:** tapping a `PrayerTick` toggles prayed for today (only for prayers whose time has started; future ones show a toast "ʿIshaʾ starts at 6:08 PM"). Undo snackbar for 5 s.
**AC:** times match the Prayer tab exactly; ticks persist across restarts and reset at local midnight; Hijri date matches the API (or the device calculation offline); counter resets at local midnight; the screen renders in ≤ 300 ms from cache.

### 6.4 The Path (`Tab.path`) · frame 03

**Layout:** "{done} of 49 lessons complete" → "Your path" → intro "Seven stages, in the order of Being Muslim: A Practical Guide. Essential lessons come first so you can pray within your first weeks." → filter chips "All lessons" / "Essentials first" → 7 `StageAccordion`s (all expanded by default, as in the prototype; collapsible) each with badge, dim label, title, "x of y done", about, and `LessonRow`s (tick / current ring / none, Essential tag).
**Essentials first:** shows only the 12 essential lessons within their stages (stages with none are hidden).
**Default filter:** `new` → Essentials first; others → All lessons.
**AC:** lesson order and titles exactly as Content Spec §1; tapping a row opens it; state updates immediately when returning from a lesson; filter choice persists.

### 6.5 Lesson (`.lesson(id)`, template `article`) · frame 04 and all lesson frames

**Layout:** top bar (back to Path, "{order} / {count}") → `LessonHeader` (kicker "Stage {n} · {stage} · Lesson {o} of {m}", title, "{min} min read · Essential") → blocks in order → Key points → Words from this lesson (chips → Words deep link) → Reflect (prompt + optional private note **NEW**) → school footer if `followsSchool` → primary button: "Check your understanding" if the lesson has a check-in, else "Next: {title}" → small link "Report an issue with this lesson".
**User's school:** in every `schoolDiff` block, the user's school row is highlighted with its school colour fill and a "Your school" label; if `unsure`, no highlight.
**Show Arabic off:** `phrase` and `quran` blocks hide the Arabic line; transliteration and English remain. A small "Show Arabic" link on each block reveals it in place.
**Notes lock on:** the private note shows "Locked" with an unlock button until Face ID (or the passcode) succeeds; unlocking lasts until the app goes to the background.
**Completion:** marked `completed` when the user taps the final primary button. `inProgress` + `lastBlockId` saved on scroll.
**AC:** all 49 lessons render from JSON with no layout code per lesson (except the templates in §5.1); text scales to AX5 without clipping or overlap; Arabic is read by VoiceOver with an Arabic voice; back returns to the same Path scroll position.

### 6.6 Check-in (`.checkIn(lessonId)`) · frame 05

**Layout:** back → counter "1 / 3" → segmented progress → topic kicker → prompt → options (≥ 56 pt) → after answer: verdict + why → "Next question" / "See results". Before answering: "Choose an answer. There's no penalty for getting it wrong." Results: "{score} of 3", pass message, next CTA, "Try again". The next CTA is "Next: {title}" for the reader's next lesson as Today's Continue picks it (their own order, from saved progress), opened in place of the lesson so back returns to where the lesson was opened; "Back to Today" once every lesson is complete (Josh, 31 Dec 2026: the pack's check-ins name no next lesson).
**Rules:** one answer per question, locked after choice; score saved per attempt; no pass mark gates progress.
**AC:** matches prototype behaviour exactly (state machine in 13 QA §4.3); correct/wrong announced to VoiceOver; Try again resets.

### 6.7 Wudu guide (`.lesson("3.3")`, template `guide`) · frame 06

**Layout:** header "Stage 3 · Worship · Lesson 3 of 13" + "Wudu: the ritual washing" → "How to make wudu" + intro → "Before you start" checklist → 9 `StepCard`s (Intention once Essential · Hands 3× Recommended · Mouth 3× Recommended · Nose 3× Recommended · Face 3× Essential · Arms 3× Essential · Head once Essential · Ears once Recommended · Feet 3× Essential) → "When you finish" + dua after wudu `PhraseBlock` (source: Sahih Muslim 234, text bundled from islamicapi.com dua 170) → "The essentials" (Maliki validity list) → "Make wudu again after any of these" → four-school differences → footer → "Next: Ghusl".
**Guide mode (NEW, optional):** "Step through it" button opens a one-step-per-screen view with big type and the idle timer disabled, for use at the sink.
**AC:** 9 steps with the right tags and counts; essentials list matches Content Spec; dua Arabic matches the reviewed text byte for byte.

### 6.8 How to pray (`.lesson("3.5")`, template `prayerSteps`) · frame 08

**Layout:** header + "The prayer, step by step" + intro → "Before you begin" checklist (with link to the qiblah compass) → 12 `PrayerStep`s: 1 Enter the prayer (Allahu akbar) · 2 Recite al-Fatihah · 3 Add a short surah (al-Ikhlas) · 4 Bow (rukuʿ) · 5 Rise from bowing · 6 Prostrate (sujud) · 7 Sit between prostrations · 8 Prostrate again · 9 Stand for the second unit · 10 Sit for the tashahhud · 11 The Abrahamic prayer · 12 Close with the greeting of peace → link to Prayer reference (3.6) → "Next".
Each step: posture label ("Step 4 of 12 · Bowing"), instruction, `PhraseBlock`(s), Maliki notes where relevant.
**Large-steps mode (NEW):** `.largeSteps` as a full-screen cover: one step per screen, Arabic optional, transliteration at 24 pt, tap anywhere to advance, idle timer disabled, no tab bar. Exit returns to Today and, if a prayer is in its time, offers "Mark {prayer} as prayed".
**"Pray now" bridge:** see Onboarding §3.1.
**AC:** 12 steps in order with exact text; al-Fatihah and al-Ikhlas Arabic match the verified Uthmani source; large-steps mode keeps the screen awake and restores the setting on exit.

### 6.9 Prayer reference (`.lesson("3.6")`, template `prayerReference`) · frame 08b

Structure table (5 prayers × units, first two aloud/silent, sittings) + aloud/silent explanation → Qunut (Maliki, recommended) → adhan and iqamah (Hanafi/Hanbali form shown, noted) → essentials ("What the prayer cannot be without") → what breaks the prayer → praying in congregation → the inner prayer (al-Ghazali) → four-school differences → footer.
**AC:** content matches Content Spec; the table becomes stacked rows at accessibility text sizes (AX1 and above).

### 6.10 Prayer tab (`Tab.prayer`, also lesson 3.7) · frame 07

**Layout:** "{Place} · {weekday d Mon yyyy}" → "Prayer" → Hijri date → link "How to pray" → five `PrayerTimeCard`s (next outlined gold) with unit blocks legend → `QiblahMiniCard` (bearing, "from north, NE", distance, "Open the compass") → `FastingCard` "If fasting today" (suhur ends = Fajr, iftar = Maghrib, length, "Mondays and Thursdays are blessed days to fast.") → "Times to avoid voluntary prayer" (sunrise, before noon, sunset spans) → "Before every prayer" checklist → method footnote ("Times: ISNA method. ʿAsr at one shadow-length (Maliki, Shafiʿi, Hanbali); Hanafi ʿAsr {time}.") → lesson footer "Mark this lesson as learned" (completes 3.7).
**Data:** `/prayer-times` (§7.1), cached; offline fallback via Adhan Swift.
**States:** loading → placeholder cards (`.redacted(reason: .placeholder)`); no location → place prompt; API error with cache → cached times + "Updated {date}"; API error without cache → device-calculated times + small "Calculated on your phone" note.
**AC:** times for Toronto on 29 Nov 2026 equal the prototype snapshot (Fajr 6:04, Zuhr 12:06, ʿAsr 2:24, Maghrib 4:43, ʿIshaʾ 6:08; Hanafi ʿAsr 3:01; sunrise 7:29); device fallback within ±2 min of API for the QA city set.

### 6.11 Qiblah (`.qiblah`) · Qiblah frame

**Layout:** back → "Qiblah compass" kicker → "Find the qiblah" → instruction → 300 pt `QiblahDial` (rotating rose with N E S W, Kaʿbah marker at the bearing, green pointer at top) → offset text ("Turn right 12°" / "You're facing the qiblah") → stats: Qiblah {bearing}° from north · Makkah {distance} km away · From {place} → buttons "Turn on compass", "Use my location" → note line → manual dial "No compass here? Turn the dial to try it" → "Getting an accurate reading" tips.
**Maths:** bearing = great-circle initial bearing to the Kaʿbah (21.4225 N, 39.8262 E); distance = haversine, R = 6371 km. Heading from `CLLocationManager` heading updates (`trueHeading` when it's valid, else `magneticHeading` + note). `headingOrientation` follows the interface orientation. Aligned when |difference| ≤ 5°; `.sensoryFeedback(.success)` on entering the aligned state.
**Copy for failures:** from the prototype (heading unavailable, no compass reading after 3 s, compass not supported).
**AC:** Toronto → 54.6°, 10,496 km (prototype values); dial always rotates the short way; haptic fires once per alignment; works with location off (uses chosen city).

### 6.12 Zakah (`.lesson("3.9")`, template `zakat`) · frame 12

Intro (2.5%, nisab, lunar year) → `NisabCard` (gold 85 g and silver 595 g in the user's currency, per gram, "Updated {date}") → note on gold and silver → "Try it with a number" `ZakatCalculator` (default 8,000) with three results: above both (due 2.5%), between silver and gold (owed if measuring by silver; scholars differ), below both ($0.00, sadaqah note) → "Who can receive it" (8 categories) → four schools (jewelry worn) → link to Schools compared part 2 → Circle link → disclaimer "This is a learning aid, not a ruling…".
**Currency:** the device region's currency if the API supports it, else CAD; changeable in Settings. Amounts formatted with `FormatStyle.Currency`.
**AC:** with gold 14,223.36 and silver 1,192.01 CAD: 8,000 → "Above silver, below gold", $200.00; 20,000 → "Above both", $500.00; 1,000 → "Below the nisab", $0.00. Input accepts digits and one decimal separator only (decimal pad keyboard).

### 6.13 Four schools (`.lesson("1.4")`) and Schools compared (`.schoolsCompare`) · frames 1.4, 13, 13b

1.4: article with imams (`ImamCard` × 4: dates, city, summary, regions) and the Amman Message (2005).
13/13b: intro → `SchoolFilter` (All + four; defaults to user's school) → summary line → grouped issues (Part 1: purity and prayer; Part 2: travel, fasting, zakah and daily life) each with rows for one or more schools → sources note → link to the other part.
**AC:** filter shows only rows that include the chosen school; every issue in these pages but "When ʿAsr begins" appears in at least one lesson's `schoolDiff` block (content test `build_content/tests/test_schools_compared_in_lessons.py`; the ʿAsr time is on the page alone, H-51, Josh, 2 Jan 2027).

### 6.14 Words (`Tab.words`) and 99 Names (`.names`) · frames 09, 09b, 09c

Words: "58 words from the book, in three sets" → "Words" → intro → `NamesEntryCard` → three sets (Belief · Iman · 16 words; Worship · Islam · 25; The heart · Ihsan · 17) of `WordCard`s.
99 Names: header (Stage 2 · Belief) → أَسْمَاءُ ٱللَّهِ ٱلْحُسْنَىٰ → "The 99 Names of God" → intro → 99 `NameCard`s in one lazy list (number, transliteration, Arabic, English, meaning). Jump-to-number control **NEW** (1 to 99, using `ScrollViewReader`).
**Phase 2:** flashcard review mode.
**AC:** all 58 words and 99 Names present, in prototype order and wording; deep links from lessons scroll to and briefly highlight the word.

### 6.15 Heart (`Tab.heart`) · frame 10

"Stage 4 · Ihsan · The heart" → "Refining the heart" → intro + Imam al-Mursi attribution → **"How is your heart right now?"** selector (NEW on this screen; shown in the tour): four `HeartStateCard`s (When you obey / slip / life is easy / hard), selecting one expands it and saves a `HeartCheckin` → "Seven to remove: Destructive vices" (7 `ViceCard`s with remedies) → "Seven to grow: Saving virtues" (7 `VirtueCard`s) → link to Stage 4 lessons.
**AC:** no score, no history shown in MVP (stored for the user only; Phase 2 may show a private journal); content exactly as prototype.

### 6.16 Circle (`.circle`) · frame 11

**Layout:** back → "Your circle" → intro ("Books and apps inform you. Good friends carry you…") → **Mentor section (MVP):** if a partner is set (from a partner link or chosen), "Ask {partner} for a mentor" with their contact link; else "Find a mentor through a masjid near you" → list. **Near you:** partner orgs within 50 km sorted by distance, computed on the device from `/directory`: Friday prayer time(s) and new-Muslim circle rows; "Don't see your masjid? Tell us" (mail compose).
**States:** no location → "Choose a city to see masjids near you"; no partners nearby → empty state (Content Spec §7).
**AC:** no placeholder text ever ships; all listed orgs have `verified_at` within 12 months; the user's location is never sent to the server for this screen.

### 6.17 Settings (`.settings`) · NEW

Reached from the Today header (gear) and the tour finish. Sections:
- **Prayer times:** Location (Use my location / city), Calculation method (ISNA default; Muslim World League; Umm al-Qura; Egyptian; Karachi; others the API supports), School for ʿAsr (follows your school; override), Notifications per prayer, Quiet hours.
- **Learning:** School of law (re-opens step 2 of Welcome), Starting point, Show Arabic, Text size note (uses the system Dynamic Type setting), Replay the tour.
- **Zakah:** Currency.
- **Privacy:** Share anonymous usage (off by default), Lock my notes with Face ID (off by default; label says Touch ID or Passcode on devices without Face ID; hidden if no passcode is set), Export my data (JSON via the share sheet), Reset progress (confirm).
- **About:** the dedication (same words as Opening), How content is checked (sources and reviewers), "Share Usool with a new Muslim", Licences, Version.
**AC:** every change applies immediately (notifications rescheduled within 1 s); turning on the notes lock requires a successful Face ID or passcode check first; Reset deletes all SwiftData models and settings except the analytics choice and shows Welcome next launch.

---

## 7. Integrations

### 7.1 Usool API (FastAPI) and islamicapi.com (server-side only)

All routes are public (no account), validated with Pydantic, rate-limited per IP with slowapi (60 requests a minute; IP held in memory only), and never log coordinates.

| Route | Upstream | Inputs from app | Server behaviour | Cache TTL |
|---|---|---|---|---|
| `GET /prayer-times` | `/api/v1/prayer-time/` (`lat`, `lon`, `method`, `school`, `date`, `api_key`) | `lat`, `lon` (already rounded to 2 dp on the device), `from`, `days` (≤ 30), `method`, `school` (1 standard, 2 Hanafi) | Validates input, fans out per date, parses each upstream response with a Pydantic model, normalises to `{date, fajr, sunrise, zuhr, asr, maghrib, isha, hijri, avoid: {...}}`; an unexpected upstream shape returns 502 | 400 days (times for a past date never change) |
| `GET /fasting` | `/api/v1/fasting/` | `lat`, `lon`, `method` | Normalises suhur, iftar, length | 400 days |
| `GET /nisab` | `/api/v1/zakat-nisab/` (`standard=common`, `currency`, `unit=g`) | `currency` | Returns gold and silver totals and per gram, `updated_at` | 12 h |
| `GET /directory` | none | none | Active partner orgs verified within 12 months | 24 h on the device |
| `POST /report-content` | none | `lessonId`, `blockId`, `contentVersion`, `message` (≤ 1000), `appVersion` | Inserts into `content_reports`; 5 a minute per IP | n/a |
| `GET /config` | none | none | `min_supported_version`, `content_version`, kill switches | 6 h on the device |
| `GET /health` | optional upstream probe at `/health/upstream` | none | Liveness for the host and the synthetic check | n/a |

Bundled at build time (not called at runtime): Asma ul Husna (99 Names) and the duʿaʾs used in lessons, so they go through the content gate once and work offline.

### 7.2 Notifications

On any change to location, method, school, notification prefs, the time zone, or once a day at first open: remove all pending prayer notifications and schedule the next **12 days × 5 prayers = 60** (under iOS's limit of 64 pending local notifications) with `UNCalendarNotificationTrigger`, skipping disabled prayers and quiet hours. Text: "{Prayer} has begun · {time}". Tapping opens Today. Authorization is requested only from the reminders prompt (Onboarding §2.2), never at launch.

---

## 8. Non-functional requirements

| Area | Requirement |
|---|---|
| Security | No secrets in the app bundle (gitleaks in CI). The API validates every input and every upstream response with Pydantic and rate-limits per IP (IP not stored). RLS enabled on every Supabase table |
| Privacy | Precise coordinates stay on the device; the server sees a 2-dp rounded area for prayer times only. No user identifiers in the MVP. PostHog opted out until the user opts in, never identified, IP capture off, no session replay. Optional Face ID lock on notes. App Store privacy label and `PrivacyInfo.xcprivacy` prepared from this table |
| Reliability | Crash-free sessions ≥ 99.5%; all core flows work in Airplane Mode after first launch |
| Content integrity | Content packs carry a version and SHA-256; the app refuses a correction pack whose hash doesn't match the manifest |
| Observability | Sentry for app crashes and API errors; alert if `/prayer-times` error rate > 2% over 15 min |
| Internationalisation | All UI strings in `Localizable.xcstrings` from day one (no inline strings), so French can follow |
| Store compliance | Location "When In Use" only; purpose strings for location and Face ID match Content Spec §7.5; no background location; no tracking (no ATT prompt needed) |

---

## 9. Deviations from the prototype (all intentional)

| # | Prototype | App | Why |
|---|---|---|---|
| 1 | Opening needs a tap | Auto-advances (≈2 s), tap to skip | Founder note on the canvas |
| 2 | Welcome is one long screen | One step per screen | Answers change what follows; easier on small phones |
| 3 | Prayer ticks static | Tappable with undo | Needed for the core loop |
| 4 | Toronto snapshot data | Live data + cache + device fallback | Real app |
| 5 | Tour says 52 lessons | Derived count (49) | Consistency |
| 6 | Lesson 1.3 shows "2 / 4" | "3 / 4" | Bug |
| 7 | 99 Names over two frames | One list | Canvas height limit only |
| 8 | Circle mentor placeholders | Partner directory + "find a mentor" | Safeguarding (Market §6) |
| 9 | Heart states are static on the Heart tab | Selectable check-in | The tour already shows it as interactive |
| 10 | No Settings | Settings screen | Required for location, notifications, privacy |
| 11 | Lessons 1.1 and 1.2 missing | Built from Content Spec §4 | Complete the Path |
| 12 | No hide-Arabic control | "Show Arabic" setting + per-block reveal | User control for week-one learners |
| 13 | Notes always visible | Optional Face ID lock on intention and reflection notes | Notes are the most personal data in the app |
| 14 | "fi" and "fl" drawn as ligatures ("Hanafı", "Shafıʿi" with a dotless i) | Latin ligatures off in every `UsoolText` and `RichText` style: the 03 §3.2 tracking where it is non-zero, else the hairline `UsoolFont.ligatureFreeTracking` (G2-50, ADR 025 addendum) | A learner reading transliterations needs the dotted i; approved by Josh, 2 Dec 2026 (H-28) |
| 15 | Imam tag on Schools is 25.00 pt high with radius 9 (`Schools.dc.html:45`, padding 10 by 5) | 23.33 pt high, radius 8, 10 pt sides and 4 pt top and bottom | Nearest tokens: the spacing scale has no 5 and the radius scale has no 9; a 1 pt radius difference does not show; approved by Josh, 15 Dec 2026 (ADR 025 B4) |
| 16 | Home and Tour tags have radius 10 (`Home.dc.html:68`, `TourBody.dc.html:99`) | Radius 8 | The radius scale has no 10; every other tag (Wudu step card, `Wudu.dc.html:43`) is 8 in the frames; approved by Josh, 15 Dec 2026 (ADR 025 B9) |
| 17 | Next-prayer card outline is `Brand.gold` (`#AF934C`, 2.79:1 on the canvas and 2.96:1 on the card) | `Gold.s700` (`#7A6635`, 5.2:1 on the canvas and 5.6:1 on the card) | The outline is the only visual sign of "next prayer", so it needs 3:1 non-text contrast (WCAG 1.4.11); approved by Josh, 29 Dec 2026 (G2-77) |
| 18 | No frame for guide mode (PRD 6.7 names it NEW) | "Step through it" above the wudu and ghusl steps opens a full-screen cover: close and "Step n of count" on top, one step per page (`GuideStepPage`: badge, tag, title at display size, count, instruction at 19 pt), swipe or "Next step" / "Previous step" stacked full width, "Done" on the last; no tab bar, screen kept awake | Josh approved the layout and the words (docs/09 §7.14), 31 Dec 2026 (H-46) |
| 19 | No frame for Large steps or the bridge (PRD 6.8 and 10 §3.1 name them NEW) | "Large steps" above the walkthrough's steps; the bridge as a green-tint card after the steps while a prayer's time is in progress; Large steps as a full-screen cover: close, one step per screen (`LargeStepPage`: the pack's label, title, instruction, Arabic when shown, transliteration at 24 pt, English), tap anywhere or "Next step" to advance, "Previous step", "Done" on step 12; close returns to the walkthrough, Done goes to Today, which offers "Mark {prayer} as prayed" while that prayer's time is in progress | Built from the PRD and 10 §3.1 text; the hint and close label are proposed words, open for Josh (H-47) |
| 20 | Prayer tab states and footer (6.10) | No "Updated {date}" state: cached API days are shown as they are (a date's times do not change); days with no API times say "Calculated on your phone." under the cards. "Mark this lesson as learned" completes 3.7 and opens its check-in, as at the end of any Essential lesson, then disappears. The cards draw no Arabic names until they have a reviewed source (H-44) | H-48, open for Josh |
| 21 | Qiblah compass (6.11) | "Turn on compass" and "Use my location" are the standard `UsoolButton`s, without the frame's compass and pin icons. "Use my location" changes the place for this screen only, as in the frame (the app's place is set in Settings); a first tap shows the location explanation before the system asks. The failure lines are the iOS ones in Content Spec 7.7 (`error.compassNone`, `error.compassUnavailable`, `error.compassMagnetic`), not the frame's web lines about motion access; "Location wasn't shared" names the chosen city where the frame names Toronto. The success haptic fires on entering aligned from the manual dial too (the dial fires it on any entry) | H-49, open for Josh |
| 22 | Zakah lesson (6.12) | Words the frame does not have, proposed: the nisab card's place while it loads ("Loading today's nisab…") and when no nisab has ever loaded ("Today's nisab needs the internet the first time. Connect and try again."); with no nisab there is no calculator. A cached nisab past its 12 hours that could not be refreshed shows with `error.nisabFailed` under it ("Couldn't update the nisab. Showing the last value we had, from {date}.", a tap tries again). The calculator's hint names the user's currency where the frame says CAD. A region currency the server does not price falls back to CAD | H-50, open for Josh |
| 23 | Words and the 99 Names (6.14) | One list of 99 (#7), so the Names page's kicker is "Stage 2 · Belief" without "Names 1–50", its intro leaves out "Names 1 to 50 of 99.", part 2's intro is not shown, "Continue: Names 51–99" is gone and part 2's "Back to Words" button ends the list. The Arabic heading over the title is left out until it is in the pack (H-52 (a)). **NEW** "Go to a Name": a white pill (`JumpMenu`) over the list opening the system menu of all 99 ("1. Ar-Rahmaan"), words proposed (H-52 (c)). The list is eager, not lazy: with the lazy stack the accessibility audit could not see the rows scale with Dynamic Type; the QA §8 scroll test decides whether lazy is needed. A word link from a lesson selects the Words tab at its top, scrolls to the word, tints it for 2.5 s and moves VoiceOver to it; the lesson stays open on its own tab. | Frames 09, 09b, 09c; H-52 |
| 24 | Heart (6.15) | The check-in (#9) has the pack's heading, "The four states of the heart" under "Imam al-Mursi", not 6.15's "How is your heart right now?", which no key or content holds. The page opens with no state chosen (no history is shown), so each `HeartStateCard` shows its when and response only until chosen; choosing one opens it and saves a `HeartCheckin` silently (no confirmation words exist), choosing it again closes it and saves nothing. The frame draws all four open. | Frame 10 |
| 25 | Circle (6.16) | No partner can be set yet (the partner link is G3-21), so the mentor card is always "Find a mentor" with "See masjids near you", which scrolls to Near you. "Don't see your masjid? Tell us" and the no-partners state's "Tell us about your masjid" are left out until there is an address to write to (H-54); the no-partners state keeps "Find Friday prayer near me" (a Maps search for "mosque"). With no answer from `/directory` and nothing cached, Near you shows the no-partners state (09 §7 has no Circle error). A row shows a partner's Friday prayer only when it gave a time, and its circle only when it gave a day and a time, so no blank or placeholder can show. The frame's Ask a teacher section is not built (H-15). | Frame 11 |
| 26 | Settings (6.17) | No frame. A gear on Today opens it (PRD §6.3 lists the gear; frame `Home` has none). Reminders and quiet hours are their own card under "Reminders"; the notes lock, and Export and Reset, are cards without a header under Privacy. A choice of several opens the system dialog. Quiet hours is a switch for 22:00 to 05:00 (QA NT-2). Left out until they have words or a destination: the text size note, "Share Usool with a new Muslim" (no store link) and Licences. Opened for Prayer times with no place yet, it opens the city search at once. After Reset, Welcome starts at once instead of next launch. | swiftui-builder, H-56 | 31 Dec 2026 |
| 27 | Reminders prompt (docs/10 §2.2) | After the first marked prayer, the prompt waits until that prayer's Undo toast has gone (5 s), so it never covers Undo, and does not show if Undo was used. It is offered once. The first reminder turned on in Settings shows the same prompt first. The Wudu guide trigger is not built yet. | formulas-engineer, swiftui-builder, H-58 | 31 Dec 2026 |

Any other difference from the prototype is a bug. The tab bar is drawn to match the prototype, not the iOS 26 system style.

---

## 10. Release criteria (MVP)

1. Every AC in §6 passes on all four reference devices (simulators in CI, plus one real iPhone).
2. 13 QA Plan P0 and P1 suites green; no open P0/P1 bugs.
3. All 49 lessons, 58 words, 99 Names, 12 check-ins carry a `ReviewRecord` approved by Josh after `code-reviewer`'s source check.
4. Accessibility audit (VoiceOver + AX5 text + Reduce Motion) signed off.
5. Privacy review signed off; App Store privacy label and privacy manifest match §8.
6. Sandala permission received, or marketing reworded (Roadmap launch gate).
7. Founder walkthrough on a real iPhone at a real prayer time: Opening → Welcome → wudu → prayer → mark prayed.

## 11. Open questions

| # | Question | Owner | Needed by |
|---|---|---|---|
| 1 | ~~Which scholar(s) sign off content?~~ Closed 1 Dec 2026: no separate scholar review; Josh approves | Josh | Closed |
| 2 | Does islamicapi.com's plan allow server-side caching for many users? Check terms | Josh | 14 Dec 2026 |
| 3 | Default calculation method outside North America (MWL?) | formulas-engineer + Josh | 22 Dec 2026 |
| 4 | High-latitude rule for northern Canada (Adhan Swift supports several; API behaviour to confirm) | formulas-engineer | 22 Dec 2026 |
| 5 | Apple Developer Program enrolment and App Store Connect record | Josh | 22 Dec 2026 (TestFlight beta 5 Jan) |
| 6 | API host (ADR 014) | Josh | 14 Dec 2026 |
| 7 | Registered charity for a "Share the reward" donation link (outside the app, no in-app payments) | Josh | Phase 2 |
