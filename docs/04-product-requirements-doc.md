# 04 · Product Requirements Document (PRD)

**Product:** Usool · **Version:** MVP (Phase 1) · **Status:** v1.0, ready for build · **Last updated:** 29 Nov 2026
**Owner:** Josh Kapur (product) · **Build:** agent team in AGENTS.md, orchestrated by Claude Fable 5.2
**Source of truth for look and behaviour:** the Claude Design prototype (64 frames). Build "as close as possible" to it; every deviation is listed in §9.
**Reads with:** ARCHITECTURE.md, 03 Design System, 09 Content Spec, 11 UI Kit, 13 QA Plan

---

## 1. Summary

Usool is a free, ad-free mobile app (iOS and Android) that turns *Being Muslim: A Practical Guide* into a 7-stage, 49-lesson path for new Muslims, with the practice tools (wudu guide, prayer walkthrough, prayer times, qiblah compass, zakah calculator) built into the lessons, and the four Sunni schools shown wherever they differ.

### 1.1 Goals (MVP)
1. A new Muslim can learn and perform wudu and the prayer correctly using only the app.
2. All 49 lessons, the Words, the 99 Names and the Heart content are available offline.
3. Today's prayer times, the qiblah and the nisab are accurate for the user's location and school.
4. Zero ads, no account required, no personal data leaves the phone without consent.

### 1.2 Non-goals (MVP)
Accounts and sync · in-app chat · audio recitation · full Quran reader · community feed · dark mode · languages other than English · tablets (works, not optimised) · web app for end users.

---

## 2. Platforms and constraints

| Item | Requirement |
|---|---|
| Platforms | iOS 16+ and Android 9 (API 28)+; phones in portrait |
| Reference devices | iPhone 15 (390 pt), iPhone SE 3 (375 pt), Pixel 7, a low-end Android (≈3 GB RAM, e.g. Samsung Galaxy A14) |
| Offline | Everything except live prayer-time refresh and nisab refresh works offline. 30 days of prayer times cached |
| Performance | Cold start to Opening < 1.0 s; Opening to interactive Today ≤ 3.0 s on the low-end Android; lesson open < 300 ms; 60 fps scroll on reference devices |
| App size | < 60 MB download |
| Accessibility | WCAG 2.2 AA; Dynamic Type / font scale to 200%; VoiceOver and TalkBack complete |
| Privacy | No account; analytics opt-in; precise location never leaves the device |

---

## 3. Tech stack

| Layer | Choice | Why |
|---|---|---|
| App framework | **React Native with Expo** (current stable SDK at project start), **TypeScript** strict | One codebase for iOS and Android; first-class access to location, heading, haptics, notifications, fonts, keep-awake; OTA updates via EAS |
| Navigation | **Expo Router** (file-based, typed routes) | Deep links for lessons, Words entries and partner QR links come for free |
| UI | `packages/ui` built on RN primitives + `@usool/design-tokens` (no UI framework) | The design system is small and custom; a framework would fight it |
| Lists | **FlashList** for long lists (99 Names, Words) | Smooth on low-end Android |
| Local data | **expo-sqlite** + **Drizzle ORM** (migrations in repo) | Durable, queryable progress and caches; easy sync later |
| App state | **Zustand** (UI state) + **TanStack Query** (remote data, with SQLite persistence) | Small, predictable; offline-friendly caching |
| Content | JSON content packs generated from `/content` (YAML + Markdown source) and validated with **Zod** at build time; bundled in the binary | Offline by default; content is reviewable text in git |
| Prayer times | **islamicapi.com** through a Supabase Edge Function; **adhan** (adhan-js) on device as offline fallback | Founder's account; the key never ships; prayer reminders still work with no network |
| Qiblah | On-device great-circle bearing + `expo-location` heading (true north) | No network; same maths as the prototype |
| Notifications | **expo-notifications**, local only | No push server; no tokens to store |
| Backend | **Supabase**: Postgres, Edge Functions (Deno), Storage | Cache API responses, store partner directory, receive anonymous content reports; Phase 2 auth and sync |
| Analytics | **PostHog**, opt-in, no IP capture, no person profiles in MVP | Funnel and activation metrics without identity |
| Crash reporting | **Sentry** (React Native), PII scrubbing on | Crash-free rate target |
| Build & release | **EAS Build / Submit / Update**, GitHub Actions CI | Store builds and OTA content fixes |
| Testing | Jest + React Native Testing Library; **Maestro** for E2E; Storybook (RN + web) with Playwright visual snapshots | See 13 QA Plan |
| Fonts | Plus Jakarta Sans, Amiri (bundled, OFL) | Matches prototype |

Versions: pin exact versions in `package.json` at project start, using the versions the official docs recommend for the chosen Expo SDK (source-driven-development skill). Don't upgrade during the MVP without an ADR.

---

## 4. Information architecture

### 4.1 Tabs (bottom bar, always visible on tab screens)

| Tab | Route | Prototype frame |
|---|---|---|
| Today | `/(tabs)/today` | 02 Today |
| Path | `/(tabs)/path` | 03 The Path |
| Prayer | `/(tabs)/prayer` | 07 Five daily prayers |
| Words | `/(tabs)/words` | 09 Words |
| Heart | `/(tabs)/heart` | 10 The heart |

### 4.2 Full route map

| Route | Screen | Frame |
|---|---|---|
| `/` | Opening (dedication) | 00 Opening |
| `/welcome` | Welcome, 3 steps | 01 Welcome |
| `/tour?profile=new\|months\|refresh` | Quick tour | 01b/c/d + Tour component |
| `/lesson/[id]` | Lesson (generic renderer) | 04 and all 2.x–7.x |
| `/lesson/[id]/check-in` | Check-in | 05 Check-in |
| `/lesson/3.3` | Wudu guide (guide renderer) | 06 Wudu |
| `/lesson/3.5` | How to pray | 08 How to pray |
| `/lesson/3.5/large-steps` | Large-steps prayer mode **NEW** | n/a |
| `/lesson/3.6` | Prayer reference | 08b |
| `/lesson/3.7` | Opens the Prayer tab with lesson footer | 07 |
| `/lesson/3.9` | Zakah | 12 Zakah |
| `/lesson/1.4` | Four schools | 1.4 |
| `/qiblah` | Qiblah compass | Qiblah compass |
| `/words/names` | 99 Names (one list) | 09b + 09c |
| `/words/[setId]#[wordId]` | Deep link to a word | 09 |
| `/schools/compare/[1\|2]` | Schools compared | 13, 13b |
| `/circle` | Your circle | 11 Circle |
| `/settings/*` | Settings **NEW** | n/a |

Deep links: `usool://lesson/3.3`, `https://usool.app/l/3.3` (universal / app links). Partner links: `https://usool.app/p/{partnerSlug}` (sets the Circle partner and attribution campaign only).

---

## 5. Data model

### 5.1 Content model (bundled, read-only)

Defined in `packages/content/schema.ts` with Zod. Full field rules in 09 Content Spec §2.

```ts
type SchoolId = 'hanafi' | 'maliki' | 'shafii' | 'hanbali';
type StartPoint = 'new' | 'months' | 'refresh';

interface Stage {
  id: '1'|'2'|'3'|'4'|'5'|'6'|'7';
  num: number;
  dimLabel: string;            // "Iman · Belief"
  title: string;               // "What Muslims believe"
  about: string;
  dimension: 'islam' | 'iman' | 'ihsan';   // for Today's three bars
  lessonIds: string[];         // ordered
}

interface Lesson {
  id: string;                  // "3.3"
  stageId: Stage['id'];
  order: number;               // 1-based within stage
  slug: string;                // "wudu"
  title: string;
  pathTitle?: string;          // title used on the Path if different
  minutes: number;
  essential: boolean;
  template: 'article' | 'guide' | 'prayerSteps' | 'prayerTimes' | 'zakat' | 'schools';
  intro?: string;
  blocks: Block[];
  keyPoints?: string[];
  wordIds?: string[];
  reflect?: string;
  checkInId?: string;
  next?: { lessonId: string; label: string };
  followsSchool: SchoolId | 'all';   // "This page follows the Maliki school"
  review: ReviewRecord;              // who verified, when, against what
  contentVersion: string;
}

type Block =
  | { type: 'heading'; id: string; level: 2 | 3; text: string }
  | { type: 'paragraph'; id: string; text: string }                 // inline **bold** and *italic* only
  | { type: 'list'; id: string; style: 'bullet' | 'check'; items: string[] }
  | { type: 'phrase'; id: string; ar: string; translit: string; en: string; source?: string; apiRef?: string }
  | { type: 'quran'; id: string; ref: string; ar: string; translit?: string; en: string }
  | { type: 'quote'; id: string; text: string; ref: string }
  | { type: 'steps'; id: string; steps: Step[] }
  | { type: 'checklist'; id: string; title: string; items: string[] }
  | { type: 'table'; id: string; columns: string[]; rows: string[][]; note?: string }
  | { type: 'schoolDiff'; id: string; topic: string; rows: { schools: SchoolId[]; text: string }[] }
  | { type: 'callout'; id: string; tone: 'note' | 'aid'; text: string }
  | { type: 'imams'; id: string }
  | { type: 'nisab' } | { type: 'zakatCalculator' } | { type: 'recipients'; items: string[] }
  | { type: 'link'; id: string; label: string; to: string };

interface Step { n: number; title: string; count?: string; tag?: 'essential' | 'recommended'; body: string; posture?: 'standing'|'bowing'|'prostration'|'sitting'; phrase?: Extract<Block,{type:'phrase'}> ; note?: string }

interface Word { id: string; set: 'iman' | 'islam' | 'ihsan'; translit: string; en: string; ar: string; definition: string }
interface DivineName { n: number; translit: string; ar: string; en: string; meaning: string }
interface CheckIn { id: string; lessonId: string; questions: { topic: string; prompt: string; options: string[]; answer: number; why: string }[]; passMessage: string; next?: { label: string; to: string } }
interface TourProfile { id: StartPoint; /* fields exactly as prototype PROFILES */ }
interface ReviewRecord { sources: string[]; reviewedBy: string[]; reviewedAt: string; notes?: string }
```

Counts the build must match (CI test): 7 stages · 49 lessons · 12 essential lessons · 58 words (16 iman, 25 islam, 17 ihsan) · 99 Names · 3 tour profiles × 8 stops.

### 5.2 Local database (SQLite on device, Drizzle)

| Table | Columns | Notes |
|---|---|---|
| `profile` (one row) | `start_point`, `school` (5 values incl. `unsure`), `intention` (text, nullable), `welcome_completed_at`, `tour_completed_at`, `show_arabic` (bool, default true), `location_mode` (`device`/`city`/`none`), `place_name`, `lat`, `lon` (full precision, never sent), `timezone`, `calc_method` (int, default 2 = ISNA), `analytics_opt_in` (bool, default false), `created_at` | |
| `lesson_progress` | `lesson_id` PK, `status` (`not_started`/`in_progress`/`completed`), `started_at`, `completed_at`, `last_block_id`, `content_version` | |
| `checkin_attempt` | `id`, `lesson_id`, `attempt_no`, `score`, `total`, `answers` (json), `created_at` | |
| `reflection_note` | `lesson_id` PK, `text`, `updated_at` | Private; never synced in MVP |
| `prayer_log` | `date` (local YYYY-MM-DD), `prayer` (`fajr`…`isha`), `marked_at`; PK (`date`,`prayer`) | Unmarking deletes the row |
| `dhikr_log` | `date`, `kind` (`salawat`), `count`; PK (`date`,`kind`) | |
| `heart_checkin` | `id`, `state` (`obey`/`slip`/`ease`/`hardship`), `created_at` | |
| `prayer_times_cache` | `date`, `area_key`, `method`, `school`, `payload` (json), `source` (`api`/`device`), `fetched_at`; PK (`date`,`area_key`,`method`,`school`) | `area_key` = lat/lon rounded to 2 dp |
| `remote_cache` | `key` PK, `payload`, `fetched_at`, `expires_at` | Nisab |
| `notification_schedule` | `id`, `prayer`, `fire_at`, `os_id` | Rebuilt on change |
| `kv` | `key` PK, `value` | Flags: `first_prayer_celebrated`, `essentials_card_shown`, etc. |

### 5.3 Server (Supabase Postgres)

| Table | Purpose | Access |
|---|---|---|
| `cache_prayer_times` (`area_key`, `date`, `method`, `school`, `payload` jsonb, `fetched_at`) | Response cache for islamicapi.com | Edge Functions only (service role) |
| `cache_api` (`endpoint`, `params_hash`, `payload`, `fetched_at`, `ttl_s`) | Nisab and any other cached call | Edge Functions only |
| `partner_orgs` (`id`, `slug`, `name`, `type` masjid/org/circle, `city`, `lat`, `lon`, `jumuah` jsonb, `new_muslim_circle` jsonb, `contact_url`, `schools` text[], `verified_at`, `active`) | Circle → Near you | Public read of `active = true` rows (RLS) |
| `teacher_services` (`id`, `name`, `school` text[], `url`, `description`) | Ask a teacher hand-off | Public read |
| `content_reports` (`id`, `lesson_id`, `block_id`, `content_version`, `message` ≤ 1000 chars, `app_version`, `created_at`) | "Report an issue with this lesson" | Insert via Edge Function with rate limit; no user id, no IP stored |
| `app_config` (`key`, `value`) | `min_supported_version`, `content_version`, kill switches | Public read |

No table stores who a user is in the MVP.

### 5.4 Derived values

| Value | Rule |
|---|---|
| Path "x of 49 lessons complete" | Count of `completed` lessons |
| Stage badge | Complete: all done (green). Partial: ≥ 1 done (gold tint). None: muted |
| Today: three dimensions | **Islam** = completed lessons in Stages 3, 6, 7 ÷ 25. **Iman** = Stages 1, 2, 5 ÷ 19. **Ihsan** = Stage 4 ÷ 5. Rounded to whole %. (Prototype values 30/55/10 are illustrative) |
| Continue card | First `in_progress` lesson; else the next not-started lesson in the user's order (Essentials order for `new`, Path order otherwise) |
| Next prayer | First prayer whose start is after now; after ʿIshaʾ, tomorrow's Fajr |
| ʿAsr shown | Standard ʿAsr for Maliki/Shafiʿi/Hanbali/unsure; Hanafi ʿAsr for Hanafi users, with the other shown in the description |

---

## 6. Screen-by-screen UX

Each screen lists: purpose · layout top to bottom · data · states · interactions · acceptance criteria (AC). Copy is in 09 Content Spec; this section names it.

### 6.0 Opening (`/`) · frame 00

**Purpose:** dedication, every launch.
**Layout:** black background with 14% geometric pattern → Bismillah (Amiri 28, gold) → logo (64 pt) + "Usool" (30/800 white) → 48 × 2 gold rule → dedication (21/600 white, "Sadaqah" in gold 800) → صَدَقَةٌ جَارِيَةٌ (Amiri 24, `#D4D4D4`) → 120 × 3 loading bar (green on `#1F1F1F`) → primary button "Bismillah, let's begin" → link "First time here? Start with Welcome" (first launch only).
**Behaviour:** In the app the buttons are optional: the screen advances by itself when (a) at least 2.0 s have passed and (b) the first data load finished (prayer times from cache or network), capped at 3.0 s. First launch → Welcome; every other launch → Today. Tapping anywhere advances immediately (after 0.5 s minimum so the dedication is seen).
**States:** offline → advance at 2 s. Reduce Motion → static bar.
**AC:** shows on 100% of cold launches and on returning from background after > 30 min; never shows twice in a row within 30 min; dedication text matches Content Spec exactly; VoiceOver reads Bismillah, dedication and the Arabic, then focuses the continue control.

### 6.1 Welcome (`/welcome`) · frame 01

Three steps on one scrolling screen in the prototype; in the app, **one step per screen** with "Step n of 3" and Back, because each answer changes what follows.

1. **Starting point:** header Bismillah + "In God's name, the Most Merciful" → "Welcome. We'll take this one step at a time." → body → three `OptionCard`s (copy from prototype). Default `new`.
2. **School of law:** five chips (Hanafi blue, Maliki green, Shafiʿi gold, Hanbali black, Not sure yet). "What's this?" opens lesson 1.4 in a sheet. Note under the chips changes with the choice (Content Spec §7.2). Default `unsure`.
3. **Intention:** "Before you begin, set your intention. The Prophet ﷺ taught that actions are judged by their intentions. Why are you learning this?" + text area (optional, 500 chars) → primary "Begin the path".
**Data written:** `profile.start_point`, `profile.school`, `profile.intention`, `welcome_completed_at`.
**AC:** cannot leave step 1 or 2 without a selection (defaults count); Back preserves answers; "Begin the path" opens the tour for the chosen profile; Welcome never shows again unless the user resets progress.

### 6.2 Quick tour (`/tour`) · frames 01b, 01c, 01d + Tour component

**Layout:** a simulated, non-interactive preview of each tab with a highlight on the tab bar, plus a bottom card: kicker, title, body, 2–3 tips, Back / Next. "Skip tour" top right. 8 stops, copy per profile from the prototype's `PROFILES` (Content Spec §7.3).
**Last stop:** "You're ready to begin" + profile's three start lessons as links + "Go to Today".
**AC:** each profile shows its own intro, Continue preview, Path view and first three lessons; tapping a tab in the preview jumps to that stop; Skip → Today and sets `tour_completed_at`; replay from "?" on Today starts at stop 1 with the current profile; the lesson count shown is derived (49), not hard-coded.

### 6.3 Today (`/(tabs)/today`) · frame 02

**Layout:**
1. Header: "Assalamu alaykum · {Hijri day month}" (13/600 muted) + "Today" (26/800) · right: "?" (replay tour) and people icon (Circle).
2. **NextPrayerCard** (black): "NEXT PRAYER" · "{Name} · {time}" · Arabic name in gold · description (units, aloud/silent, time rule incl. Hanafi ʿAsr note) · five `PrayerTick`s with name and time · white button "Open the prayer walkthrough" (→ 3.5).
3. **ContinueCard**: kicker "Continue · Stage {n} {title}", Essential tag if essential, lesson title, meta "Lesson {o} of {m} · {steps or min}", progress bar (scroll progress of that lesson).
4. "The three dimensions": three `DimensionCard`s (Islam/Practice, Iman/Faith, Ihsan/Refinement) with gold bars (§5.4); tap → lesson 1.3.
5. **Daily remembrance**: "Send blessings on the Prophet ﷺ, ten times" + `DhikrCounter` (0–10, tap to add, wraps after 10).
6. Tab bar.
**First-run variants:** no location → NextPrayerCard shows "Add your location to see today's prayer times" + "Use my location" / "Choose a city". Returning after > 7 days → welcome-back line (Onboarding §5.3). First Friday → Friday lesson card above Continue.
**Interactions:** tapping a `PrayerTick` toggles prayed for today (only for prayers whose time has started; future ones show a toast "ʿIshaʾ starts at 6:08 PM"). Undo snackbar for 5 s.
**AC:** times match the Prayer tab exactly; ticks persist across restarts and reset at local midnight; Hijri date matches the API (or the device calculation offline); counter resets at local midnight; the screen renders in ≤ 300 ms from cache.

### 6.4 The Path (`/(tabs)/path`) · frame 03

**Layout:** "{done} of 49 lessons complete" → "Your path" → intro "Seven stages, in the order of Being Muslim: A Practical Guide. Essential lessons come first so you can pray within your first weeks." → filter chips "All lessons" / "Essentials first" → 7 `StageAccordion`s (all expanded by default, as in the prototype; collapsible) each with badge, dim label, title, "x of y done", about, and `LessonRow`s (tick / current ring / none, Essential tag).
**Essentials first:** shows only the 12 essential lessons within their stages (stages with none are hidden).
**Default filter:** `new` → Essentials first; others → All lessons.
**AC:** lesson order and titles exactly as Content Spec §1; tapping a row opens it; state updates immediately when returning from a lesson; filter choice persists.

### 6.5 Lesson (`/lesson/[id]`, template `article`) · frame 04 and all lesson frames

**Layout:** top bar (back to Path, "{order} / {count}") → `LessonHeader` (kicker "Stage {n} · {stage} · Lesson {o} of {m}", title, "{min} min read · Essential") → blocks in order → Key points → Words from this lesson (chips → Words deep link) → Reflect (prompt + optional private note **NEW**) → school footer if `followsSchool` → primary button: "Check your understanding" if the lesson has a check-in, else "Next: {title}" → small link "Report an issue with this lesson".
**User's school:** in every `schoolDiff` block, the user's school row is highlighted with its school colour fill and a "Your school" label; if `unsure`, no highlight.
**Show Arabic off:** `phrase` and `quran` blocks hide the Arabic line; transliteration and English remain. A small "Show Arabic" link on each block reveals it in place.
**Completion:** marked `completed` when the user taps the final primary button. `in_progress` + `last_block_id` saved on scroll.
**AC:** all 49 lessons render from JSON with no layout code per lesson (except templates listed in 5.1); text scales to 200% without overlap; Arabic reads with Arabic voice; back returns to the same Path scroll position.

### 6.6 Check-in (`/lesson/[id]/check-in`) · frame 05

**Layout:** back → counter "1 / 3" → segmented progress → topic kicker → prompt → options (≥ 56 pt) → after answer: verdict + why → "Next question" / "See results". Before answering: "Choose an answer. There's no penalty for getting it wrong." Results: "{score} of 3", pass message, next CTA, "Try again".
**Rules:** one answer per question, locked after choice; score saved per attempt; no pass mark gates progress.
**AC:** matches prototype behaviour exactly (state machine in 13 QA §4.3); correct/wrong announced to screen readers; Try again resets.

### 6.7 Wudu guide (`/lesson/3.3`, template `guide`) · frame 06

**Layout:** header "Stage 3 · Worship · Lesson 3 of 13" + "Wudu: the ritual washing" → "How to make wudu" + intro → "Before you start" checklist → 9 `StepCard`s (Intention once Essential · Hands 3× Recommended · Mouth 3× Recommended · Nose 3× Recommended · Face 3× Essential · Arms 3× Essential · Head once Essential · Ears once Recommended · Feet 3× Essential) → "When you finish" + dua after wudu `PhraseBlock` (source: Sahih Muslim 234, text bundled from islamicapi.com dua 170) → "The essentials" (Maliki validity list) → "Make wudu again after any of these" → four-school differences → footer → "Next: Ghusl".
**Guide mode (NEW, optional):** "Step through it" button opens a one-step-per-screen view with big type and keep-awake, for use at the sink.
**AC:** 9 steps with the right tags and counts; essentials list matches Content Spec; dua Arabic matches the reviewed text byte for byte.

### 6.8 How to pray (`/lesson/3.5`, template `prayerSteps`) · frame 08

**Layout:** header + "The prayer, step by step" + intro → "Before you begin" checklist (with link to the qiblah compass) → 12 `PrayerStep`s: 1 Enter the prayer (Allahu akbar) · 2 Recite al-Fatihah · 3 Add a short surah (al-Ikhlas) · 4 Bow (rukuʿ) · 5 Rise from bowing · 6 Prostrate (sujud) · 7 Sit between prostrations · 8 Prostrate again · 9 Stand for the second unit · 10 Sit for the tashahhud · 11 The Abrahamic prayer · 12 Close with the greeting of peace → link to Prayer reference (3.6) → "Next".
Each step: posture label ("Step 4 of 12 · Bowing"), instruction, `PhraseBlock`(s), Maliki notes where relevant.
**Large-steps mode (NEW):** `/lesson/3.5/large-steps`: one step per screen, Arabic optional, transliteration at 24 pt, tap anywhere to advance, keep-awake, no tab bar. Exit returns to Today and, if a prayer is in its time, offers "Mark {prayer} as prayed".
**"Pray now" bridge:** see Onboarding §3.1.
**AC:** 12 steps in order with exact text; al-Fatihah and al-Ikhlas Arabic match the verified Uthmani source; large-steps mode keeps the screen awake and restores the setting on exit.

### 6.9 Prayer reference (`/lesson/3.6`) · frame 08b

Structure table (5 prayers × units, first two aloud/silent, sittings) + aloud/silent explanation → Qunut (Maliki, recommended) → adhan and iqamah (Hanafi/Hanbali form shown, noted) → essentials ("What the prayer cannot be without") → what breaks the prayer → praying in congregation → the inner prayer (al-Ghazali) → four-school differences → footer.
**AC:** content matches Content Spec; table becomes stacked rows at ≥ 135% text.

### 6.10 Prayer tab (`/(tabs)/prayer`, also lesson 3.7) · frame 07

**Layout:** "{Place} · {weekday d Mon yyyy}" → "Prayer" → Hijri date → link "How to pray" → five `PrayerTimeCard`s (next outlined gold) with unit blocks legend → `QiblahMiniCard` (bearing, "from north, NE", distance, "Open the compass") → `FastingCard` "If fasting today" (suhur ends = Fajr, iftar = Maghrib, length, "Mondays and Thursdays are blessed days to fast.") → "Times to avoid voluntary prayer" (sunrise, before noon, sunset spans) → "Before every prayer" checklist → method footnote ("Times: ISNA method. ʿAsr at one shadow-length (Maliki, Shafiʿi, Hanbali); Hanafi ʿAsr {time}.") → lesson footer "Mark this lesson as learned" (completes 3.7).
**Data:** `prayer-times` Edge Function (§7.1), cached; offline fallback via adhan.
**States:** loading → skeleton cards; no location → place prompt; API error with cache → cached times + "Updated {date}"; API error without cache → device-calculated times + small "Calculated on your phone" note.
**AC:** times for Toronto on 29 Nov 2026 equal the prototype snapshot (Fajr 6:04, Zuhr 12:06, ʿAsr 2:24, Maghrib 4:43, ʿIshaʾ 6:08; Hanafi ʿAsr 3:01; sunrise 7:29); device fallback within ±2 min of API for the QA city set.

### 6.11 Qiblah (`/qiblah`) · Qiblah frame

**Layout:** back → "Qiblah compass" kicker → "Find the qiblah" → instruction → 300 pt `QiblahDial` (rotating rose with N E S W, Kaʿbah marker at the bearing, green pointer at top) → offset text ("Turn right 12°" / "You're facing the qiblah") → stats: Qiblah {bearing}° from north · Makkah {distance} km away · From {place} → buttons "Turn on compass", "Use my location" → note line → manual dial "No compass here? Turn the dial to try it" → "Getting an accurate reading" tips.
**Maths:** bearing = great-circle initial bearing to the Kaʿbah (21.4225 N, 39.8262 E); distance = haversine, R = 6371 km. Heading from `Location.watchHeadingAsync` (`trueHeading` when available, else `magHeading` + note). Adjust for screen orientation. Aligned when |difference| ≤ 5°; light haptic on entering aligned state.
**Copy for failures:** from the prototype (motion denied, no compass reading after 3 s, compass unavailable).
**AC:** Toronto → 54.6°, 10,496 km (prototype values); dial always rotates the short way; haptic fires once per alignment; works with location off (uses chosen city).

### 6.12 Zakah (`/lesson/3.9`, template `zakat`) · frame 12

Intro (2.5%, nisab, lunar year) → `NisabCard` (gold 85 g and silver 595 g in the user's currency, per gram, "Updated {date}") → note on gold and silver → "Try it with a number" `ZakatCalculator` (default 8,000) with three results: above both (due 2.5%), between silver and gold (owed if measuring by silver; scholars differ), below both ($0.00, sadaqah note) → "Who can receive it" (8 categories) → four schools (jewelry worn) → link to Schools compared part 2 → Circle link → disclaimer "This is a learning aid, not a ruling…".
**Currency:** device region currency if supported by the API, else CAD; changeable in Settings.
**AC:** with gold 14,223.36 and silver 1,192.01 CAD: 8,000 → "Above silver, below gold", $200.00; 20,000 → "Above both", $500.00; 1,000 → "Below the nisab", $0.00. Input accepts digits and one decimal separator only.

### 6.13 Four schools (`/lesson/1.4`) and Schools compared (`/schools/compare/1|2`) · frames 1.4, 13, 13b

1.4: article with imams (`ImamCard` × 4: dates, city, summary, regions) and the Amman Message (2005).
13/13b: intro → `SchoolFilter` (All + four; defaults to user's school) → summary line → grouped issues (Part 1: purity and prayer; Part 2: travel, fasting, zakah and daily life) each with rows for one or more schools → sources note → link to the other part.
**AC:** filter shows only rows that include the chosen school; every issue in these pages appears in at least one lesson's `schoolDiff` block (content test).

### 6.14 Words (`/(tabs)/words`) and 99 Names (`/words/names`) · frames 09, 09b, 09c

Words: "58 words from the book, in three sets" → "Words" → intro → `NamesEntryCard` → three sets (Belief · Iman · 16 words; Worship · Islam · 25; The heart · Ihsan · 17) of `WordCard`s.
99 Names: header (Stage 2 · Belief) → أَسْمَاءُ ٱللَّهِ ٱلْحُسْنَىٰ → "The 99 Names of God" → intro → 99 `NameCard`s in one virtualised list (number, transliteration, Arabic, English, meaning). Jump-to-number control **NEW** (1–99).
**Phase 2:** flashcard review mode.
**AC:** all 58 words and 99 Names present, in prototype order and wording; deep links from lessons scroll to and briefly highlight the word.

### 6.15 Heart (`/(tabs)/heart`) · frame 10

"Stage 4 · Ihsan · The heart" → "Refining the heart" → intro + Imam al-Mursi attribution → **"How is your heart right now?"** selector (NEW on this screen; shown in the tour): four `HeartStateCard`s (When you obey / slip / life is easy / hard), selecting one expands it and saves a `heart_checkin` → "Seven to remove: Destructive vices" (7 `ViceCard`s with remedies) → "Seven to grow: Saving virtues" (7 `VirtueCard`s) → link to Stage 4 lessons.
**AC:** no score, no history shown in MVP (stored for the user only, Phase 2 may show a private journal); content exactly as prototype.

### 6.16 Circle (`/circle`) · frame 11

**Layout:** back → "Your circle" → intro ("Books and apps inform you. Good friends carry you…") → **Mentor section (MVP):** if a partner is set (from a partner link or chosen), "Ask {partner} for a mentor" with their contact link; else "Find a mentor through a masjid near you" → list. **Ask a teacher:** explanation + "Send to a teacher" → sheet of `teacher_services` filtered by the user's school (opens in browser). **Near you:** partner orgs within 50 km sorted by distance: Friday prayer time(s) and new-Muslim circle rows; "Don't see your masjid? Tell us" (mailto).
**States:** no location → "Choose a city to see masjids near you"; no partners nearby → empty state (Content Spec §7).
**AC:** no placeholder text ever ships; all listed orgs have `verified_at` within 12 months.

### 6.17 Settings (`/settings`) · NEW

Reached from Today header (gear) and the tour finish. Sections:
- **Prayer times:** Location (Use my location / city), Calculation method (ISNA default; Muslim World League; Umm al-Qura; Egyptian; Karachi; others the API supports), School for ʿAsr (follows your school; override), Notifications per prayer, Quiet hours.
- **Learning:** School of law (re-opens step 2 of Welcome), Starting point, Show Arabic, Text size note (uses system setting), Replay the tour.
- **Zakah:** Currency.
- **Privacy:** Share anonymous usage (off by default), Export my data (JSON via share sheet), Reset progress (confirm).
- **About:** the dedication (same words as Opening), How content is checked (sources and reviewers), "Share Usool with a new Muslim", "Share the reward" donation link (when the charity is set up), Licences, Version.
**AC:** every change applies immediately (notifications rescheduled within 1 s); Reset clears all local tables except `kv.analytics_opt_in` choice and shows Welcome next launch.

---

## 7. Integrations

### 7.1 islamicapi.com (server-side only)

| Function | Upstream | Inputs from app | Server behaviour | Cache TTL |
|---|---|---|---|---|
| `GET /prayer-times` | `/api/v1/prayer-time/` (`lat`, `lon`, `method`, `school`, `date`, `api_key`) | `lat`, `lon` (already rounded to 2 dp on device), `from`, `days` (≤ 30), `method`, `school` (1 standard, 2 Hanafi) | Validates input, fans out per date, normalises to `{date, fajr, sunrise, zuhr, asr, maghrib, isha, hijri, qiblaBearing?, avoid: {...}}` | 400 days (times for a past date never change) |
| `GET /fasting` | `/api/v1/fasting/` | `lat`, `lon`, `method` | Normalises suhur/iftar/length | 400 days |
| `GET /nisab` | `/api/v1/zakat-nisab/` (`standard=common`, `currency`, `unit=g`) | `currency` | Returns gold/silver totals and per gram, `updated_at` | 12 h |

Bundled at build time (not called at runtime): Asma ul Husna (99 Names) and the duʿaʾs used in lessons, so they go through scholar review once and work offline.

### 7.2 Notifications

On any change to location, method, school, notification prefs, or once a day at first open: cancel all scheduled prayer notifications and schedule the next **12 days × 5 prayers = 60** (under iOS's limit of 64 pending local notifications), skipping disabled prayers and quiet hours. Text: "{Prayer} has begun · {time}". Tapping opens Today.

---

## 8. Non-functional requirements

| Area | Requirement |
|---|---|
| Security | No secrets in the app bundle (CI scan). Edge Functions validate and rate-limit (60 req/min per IP, IP not stored). RLS on every table |
| Privacy | Precise coordinates stay on device; server sees 2-dp rounded area only. No user identifiers in MVP. Analytics opt-in, `$ip` disabled, no session replay. App Store privacy label and Play Data safety prepared from this table |
| Reliability | Crash-free sessions ≥ 99.5%; all core flows work in airplane mode after first launch |
| Content integrity | Content packs carry a version and SHA-256; app refuses an OTA content pack whose hash doesn't match the manifest |
| Observability | Sentry for crashes and Edge Function errors; Supabase logs; alert if `prayer-times` error rate > 2% over 15 min |
| Internationalisation | All UI strings in `i18n/en.json` from day one (no inline strings), so French can follow |
| Store compliance | Location "when in use" only; purpose strings match §2.2 of the Onboarding plan; no background location |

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

Any other difference from the prototype is a bug.

---

## 10. Release criteria (MVP)

1. Every AC in §6 passes on all four reference devices.
2. 13 QA Plan P0 and P1 suites green; no open P0/P1 bugs.
3. All 49 lessons, 58 words, 99 Names, 12 check-ins carry a `ReviewRecord` signed by the scholar reviewer(s).
4. Accessibility audit (VoiceOver + TalkBack + 200% text) signed off.
5. Privacy review signed off; store privacy declarations match §8.
6. Sandala permission received, or marketing reworded (Roadmap launch gate).
7. Founder walkthrough on a real phone at a real prayer time: Opening → Welcome → wudu → prayer → mark prayed.

## 11. Open questions

| # | Question | Owner | Needed by |
|---|---|---|---|
| 1 | Which scholar(s) sign off content, and for which schools? | Josh | 14 Dec 2026 |
| 2 | Does islamicapi.com's plan allow server-side caching for many users? Check terms | Josh | 14 Dec 2026 |
| 3 | Default calculation method outside North America (MWL?) | Prayer agent + scholar | 22 Dec 2026 |
| 4 | High-latitude rule for northern Canada (adhan supports several; API behaviour to confirm) | Prayer agent | 22 Dec 2026 |
| 5 | Registered charity for "Share the reward" | Josh | Phase 2 |
