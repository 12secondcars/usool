# Privacy notes and App Store privacy label draft · Usool

**Owner:** `code-reviewer` · **Task:** G0-37 · **Written:** 1 Dec 2026 · **Updated:** 3 Dec 2026 (G1 privacy gate, second pass: the API fix round, the Swift API client, the prayer-times repository, location and heading, the notification scheduler, export and reset as merged at `f101610`) · **Status:** draft v1, finalised at G4-07 against observed traffic (SP-2 to SP-5, SP-7)
**Reads with:** PRD §5.2, §5.3, §8 · 10 Onboarding §6 · ARCHITECTURE §7, §9 · `docs/threat-model.md` · 09 Content Spec §7.5

Principles: no account, no user identifiers, precise location never leaves the device, analytics opt-in and anonymous. **Religious affiliation is sensitive personal data.** That a person uses Usool, their school, intention, reflections and prayer log can all reveal it. When unsure, collect nothing.

Retention notes marked "proposed" are not stated in the product docs. They are conservative defaults for Josh to confirm at G4-07 (HUMAN-PENDING H-26, H-32); nothing here decides them. "As built" describes the merged code. Where the code falls short, the text says so and names the failing test that tracks it.

---

## 1. Data inventory

### 1.1 On the device: SwiftData `UsoolSchemaV1` (PRD §5.2)

None of this leaves the device in the MVP. Deleting the app deletes it.

**File protection, as built (G0-09, G1-16).** The whole store uses `FileProtectionType.complete`, not only the notes. `UsoolModelContainer.onDisk` sets it on the store folder and on the store, `-wal` and `-shm` files through a seam (`FileProtectionControl`), and the migration backup folder is created with the same class. Tests prove the seam with a fake file system that remembers, or forgets, the class. The real class can only be read back on a physical iPhone: the simulator has no Data Protection and reports no class for any file, so `FileProtectionTests.realFileSystem` must be run on a device (H-32). If the store cannot be opened, the app uses an empty store in memory, so nothing is written to disk unprotected.

**Export and reset, as built (G1-19).** **Export my data** writes JSON of the seven user models (`Profile`, `LessonProgress`, `CheckinAttempt`, `ReflectionNote`, `PrayerLogEntry`, `DhikrLog`, `HeartCheckin`) with an exact key set (DB-4). It leaves out `Profile.latitude` and `longitude`, `PrayerTimesCache`, `RemoteCache` (so every area key and the prayer-times marker rows below), `NotificationSchedule` and the settings (open item 7). **Reset progress** deletes all ten models, marker rows included, and every setting except `analyticsOptIn` (DB-5). It does not remove pending reminders itself: the reset flow must also run the notification scheduler with reminders off (§1.5, open item 13). `ProfileRecord`, the copy of the profile that views hold, never shows the intention, coordinates or place name through `description`, `debugDescription`, `dump` or its mirror (tested), and it is not `Codable`.

| Model | What it holds | Purpose | Retention |
|---|---|---|---|
| `Profile` | `startPoint`, `school`, `intention` (private text), welcome and tour dates, `locationMode`, `placeName`, `latitude` and `longitude`, `timeZoneId`, `calcMethod`. **As built the coordinates are 2 dp:** the location service rounds inside the Core Location callback and hands on only `RoundedCoordinate` (§1.6), and the city picker, when it lands, stores the chosen city's coordinates. `ProfileRepository` stores what it is given and does not round again. Never sent; the server only ever sees an area rounded from them | Personalise order, school, prayer times and qiblah | Until reset or app deletion |
| `LessonProgress` | `lessonId`, `status`, `startedAt`, `completedAt`, `lastBlockId`, `contentVersion` | Progress, Continue card, Path | Until reset or app deletion |
| `CheckinAttempt` | `lessonId`, `attemptNo`, `score`, `total`, `answers` | Check-in results and review | Until reset or app deletion |
| `ReflectionNote` | `lessonId`, `text`, `updatedAt`. Private; behind the Face ID lock when it is on; file protection `.complete` | The user's own reflections | Until the user deletes it, resets or deletes the app |
| `PrayerLogEntry` | Local date, prayer, `markedAt` | Daily prayer ticks | Until unmarked, reset or app deletion |
| `DhikrLog` | `date`, `kind`, `count` | Daily dhikr counter | Until reset or app deletion |
| `HeartCheckin` | `state` (`obey`, `slip`, `ease`, `hardship`), `createdAt` | The Heart page | Until reset or app deletion |
| `PrayerTimesCache` | `date`, `areaKey` (2 dp), `method`, `school` (1 standard, 2 Hanafi ʿAsr), `payload` (the server's normalised times), `source`, `fetchedAt` | Offline prayer times (30 days, both ʿAsr schools) | As built (G1-18): rows for dates before today are deleted on every read, and every row for another area, method or time zone is deleted when the place changes. Only the current area's window is kept |
| `RemoteCache` | `key`, `payload`, `fetchedAt`, `expiresAt`. Keys as built: `nisab.<currency>`, `directory`, `config`, `fasting.<areaKey>.<date>`, and two prayer-times markers: `prayerTimes.context` (the last area key, method and time zone; never expires) and `prayerTimes.attempt.<areaKey>.<method>.<zone>` (when the last refresh ran; it expires at local midnight after a success and one hour after a failure) | Offline copies of public data; at most one prayer-times refresh per day per area | As built: an expired row is kept, so it can be served stale offline, and overwritten by the next fetch. The markers are replaced when the place changes. **Fasting rows are never deleted:** one row per area per day builds up until reset, a dated list of ~1 km areas (finding, `PrivacyGate2FastingCacheTests`; expected: past dates pruned) |
| `NotificationSchedule` | `prayer`, `fireAt`, `requestId` | Which local reminders are pending | Written by `UsoolFeatures` from the scheduler's outcome (G3, not built yet); removed by reset |

`@AppStorage` keys (small settings behind the `Settings` repository): `showArabic`, `analyticsOptIn` (default false), `notesLockEnabled` (default false), `firstPrayerCelebrated`, `essentialsCardShown`, `pathFilter`, `currency`, per-prayer notification switches, quiet hours. Retention: until reset or app deletion.

### 1.2 On the server: Supabase Postgres (PRD §5.3)

RLS is enabled on every table with no policies for `anon` or `authenticated`; only the API's server role can read or write. No table stores who a user is.

| Table | What it holds | Purpose | Retention |
|---|---|---|---|
| `cache_prayer_times` | `area_key` (2 dp), `date`, `method`, `school`, `payload` (our normalised times only), `fetched_at` | Cache of islamicapi.com responses | As built (G1-22 fix round): `fetched_at` is the UTC midnight of the day the row was written (the column default `now()` is never used). A row is used while `fetched_at` is under 400 days old, so for 399 to 400 days after the fetch. Nothing deletes rows yet; a prune job is proposed (H-26) |
| `cache_api` | `endpoint`, `params_hash`, `payload`, `fetched_at`, `ttl_s` | Cache for nisab and fasting | As built: a fasting row is keyed by SHA-256 of the rounded area, method and the date asked for, stamped with the UTC day and used for 400 days. The nisab row is keyed by the currency, stamped to the microsecond (its 12 h expiry needs it; a currency is not a place) and used for 12 h. Expired rows are overwritten, not deleted. The hash hides nothing: there are few enough areas to try every one, so treat `params_hash` as the area itself |
| `partner_orgs` | Public details of verified masjids and circles | Circle → Near you | Active while verified within 12 months |
| `content_reports` | `id` (random UUID), `lesson_id`, `block_id`, `content_version`, `message` (≤ 1000 chars), `app_version`, `created_at`. No user id, no IP. As built (G1-24 fix round): the ids must have the pack's shapes, lesson `^[0-9]{1,2}\.[0-9]{1,2}$` and block `^b[0-9]{1,4}$` (all 49 lessons and 669 blocks fit), and both versions must be dotted numbers with an optional short `-suffix` of letters, digits and dots, so only `message` holds free text. All five fields are stripped of markup and control characters. `created_at` is the UTC midnight of the day. The API role can insert but not read rows | Fix content errors | Until resolved, then deleted within 90 days (proposed, H-26) |
| `app_config` | `min_supported_version`, `content_version`, kill switches | Remote configuration | Current value only |

Not stored anywhere: client IP (used only in memory by the rate limiter, for its 60-second window), coordinates beyond the 2 dp area key, device IDs, user IDs. Logs drop query strings and never contain coordinates, notes or quiz answers. As built (G1-25): the app logs method, path and status only; httpx, httpcore and SQLAlchemy loggers are held at WARNING because they print full URLs (key and coordinates) at INFO; the container runs uvicorn with `--no-access-log`. The API rejects coordinates with more than 2 decimal places, NaN and infinity (422), and rounds again, turning `-0.0` into `0.00`, before every upstream call and cache key.

As built (G1-22 fix round): `from` on `/prayer-times` and `date` on `/fasting` must fall between 2 days before and 60 days after the server's UTC today, or the request is refused with 422 before any cache or upstream work. Upstream calls are capped at 8 in flight across the whole process (`MAX_CONCURRENT_UPSTREAM_CALLS`). That caps the rate, not the number of calls: there is no budget yet (finding, `test_sp_6_upstream_call_volume_is_bounded_not_only_its_concurrency`, open item 11).

Day-level stamps stop a casual match by the second, not a determined one. Postgres keeps each row's inserting transaction id and its place on disk, so the rows written on one day can still be put in order. Someone holding both the database and the host's request log could match the n-th report of a day to the n-th accepted `POST /report-content`, or a new `cache_prayer_times` area to the request that missed the cache (open items 8 and 10).

### 1.3 What the API sends and receives

| Call | App sends | Server learns |
|---|---|---|
| `GET /prayer-times` | `lat`, `lon` rounded to 2 dp (about 1 km), `from` (the device's civil date), `days`, `method`, `school` | A rounded area and a date; no identity |
| `GET /fasting` | `lat`, `lon` (2 dp), `method`, `date` (the device's civil date; the response echoes it) | The same |
| `GET /nisab` | `currency` | A currency code |
| `GET /directory`, `GET /config`, `GET /health`, `GET /health/upstream` | nothing user-specific (unknown parameters are refused with 422) | Nothing (the phone filters partners by distance itself) |
| `POST /report-content` | `lessonId`, `blockId`, `contentVersion`, `message`, `appVersion` | The report text the user chose to write |

As built (G1-26): every call goes through `UsoolAPIClient`. Its only way to take a place is `AreaKey`, which rounds to 2 dp when it is made; the generated client that takes raw numbers is internal to the module. It uses an ephemeral `URLSession` with no cookie store, URL cache or credential store, adds no headers of its own beyond `Accept` and `Content-Type`, holds no key or token and logs nothing. iOS itself adds `User-Agent` (app name and build, CFNetwork and Darwin versions), `Accept-Language` and `Accept-Encoding`. Errors are a typed enum carrying a status, a `Retry-After` value or a `URLError` code, never a URL or query. No production code creates the client yet (G2, G3); callers must keep the default session. The vendored runtime under `UsoolAPI/Vendor` is byte for byte upstream (checked 3 Dec 2026; `docs/threat-model.md` §4). Finding: `AreaKey` sends `-0.0` for a value just below zero, so the sign splits the 0.00 cell in two on the wire (`PrivacyGate2AreaKeyTests`; the server normalises it before any upstream call or cache key).

### 1.4 Third parties

| Party | Receives | Purpose | Retention |
|---|---|---|---|
| islamicapi.com (via our server) | Rounded lat and lon, method, school, date, our `api_key`. Never the user's IP, since our server calls it | Prayer times, fasting, nisab | Per their terms, unchecked (H-07) |
| Supabase | Everything in §1.2. Later, correction pack downloads from Storage (the phone's IP and the time, in Supabase's own logs; not built yet) | Postgres and Storage | As in §1.2 |
| API host (ADR 014, Railway or Fly.io, not yet chosen) | Request metadata during transit | Run the container | Our container writes no access log. The host's own edge logs may keep IP, path and time, and the query string, which holds the rounded area; check at H-06 (open item 10) |
| PostHog (opt-in) | The events in §2 | Funnel and activation | 12 months (proposed) |
| Sentry (app and API) | Crash and error fields in §3 | Stability | 90 days (proposed) |
| Apple (App Store Connect analytics) | Install and retention counts under the user's own Apple settings | Installs and retention | Apple's policy |

### 1.5 Local prayer reminders (G1-09, as built)

`NotificationScheduler` schedules nothing unless the caller passes `optedIn: true`, the user's own answer. With `false` it removes every pending prayer reminder and adds none. It cannot ask for permission: its notification-centre protocol has no such call, and only the reminders prompt asks (G3-20). It manages only identifiers that start `prayer.` (the plan's ids, `prayer.<date>.<prayer>.<epoch seconds>`), never more than 60, and leaves every other pending request alone.

Each reminder carries a title, a body and one `userInfo` value: a signature built from the title, body, sound flag, calendar id, time zone id and fire-time fields, used so an unchanged reminder is not rescheduled. No location, intention or free text. The text is filled in by `UsoolFeatures` from the String Catalog (09 §7.6): `notifications.prayerBegun.title` is "{prayer} has begun"; the body key is not in the catalog yet. The scheduler passes on whatever text it is given, so the G3 caller needs a test that only these strings reach it. Pending requests live in iOS's notification store on the device. When previews are shown, the lock screen says which prayer has begun (open item 14).

### 1.6 Location and heading on the device (G1-15, as built)

`LiveLocationProvider` asks only for When In Use, and only while the user has not answered; `currentLocation()` throws without that access and never asks. It makes one `requestLocation()` at kilometre accuracy, from a manager created on the main actor. The Core Location callback rounds the fix to 2 dp (`RoundedCoordinate`, never `-0`) before anything else sees it, so a full-precision position exists only inside that callback. Nothing logs a coordinate.

`LiveHeadingProvider` starts location updates only when When In Use is already granted (true north needs them), drops every position unread, and stops when the compass stream ends. No code calls `requestAlwaysAuthorization`, sets `allowsBackgroundLocationUpdates`, monitors regions, visits or significant changes, or declares a background mode (searched 3 Dec 2026).

## 2. PostHog events (opt-in, anonymous)

PostHog starts opted out. The first event is sent only after the user says yes (SP-3). The SDK is never given an identity, creates no person profiles, captures no IP and records no sessions (SP-4). Events are a Swift enum with typed associated values, so a free-text property cannot be added by accident. Source: 10 Onboarding §6.

| Event | Properties | Purpose |
|---|---|---|
| `app_opened` | `is_first_open`, `app_version` | Activity and version mix |
| `opening_shown` | `duration_ms` | Startup timing |
| `welcome_step_completed` | `step` (1 to 3), `start_point`, `school`, `intention_written` (bool only, never the text) | Welcome funnel |
| `tour_step_viewed` | `step` (1 to 8), `profile` | Tour funnel |
| `tour_skipped`, `tour_completed` | `at_step` | Tour funnel |
| `permission_prompted`, `permission_result` | `type` (location, notifications, face_id), `granted` | Permission copy quality |
| `lesson_opened`, `lesson_completed` | `lesson_id`, `is_essential`, `source` | Learning funnel |
| `checkin_completed` | `lesson_id`, `score`, `attempt` (never the answers) | Content difficulty |
| `guide_step_reached` | `guide`, `step` | Guide drop-off |
| `guide_completed` | `guide` | Activation |
| `pray_now_bridge_shown`, `pray_now_accepted` | `prayer` | Activation experiment |
| `prayer_marked` | `prayer`, `minutes_after_start` (bucketed) | Activation |
| `qiblah_aligned` | `source` | Feature use |
| `dhikr_completed` | `kind` | Feature use |
| `heart_state_selected` | `state` | Feature use; a sensitive wellbeing signal, so reviewed again at G4-07 |
| `circle_handoff` | `target_type` | Partner referrals |

Never in any event: free text, coordinates, intention text, reflection notes, quiz answers. Retention: 12 months (proposed). The experiment bucket in 10 Onboarding §7 is stored locally and is not an identifier.

## 3. Sentry fields

`sendDefaultPii = false`. No user object. `beforeSend` removes intention and reflection text and any coordinates (SP-5).

| Field | Where | Purpose |
|---|---|---|
| Exception type, message (scrubbed), stack trace | App and API | Fix crashes |
| App version and build, OS version, device model | App | Reproduce bugs |
| Release and environment | App and API | Group events |
| Breadcrumbs (screen names, no text input) | App | See what led to a crash |
| Request path and status, without query string | API | Error rate and latency |
| Parity warning: area key (2 dp), method, device time and API time | App | Detect device versus API drift (ARCHITECTURE §5.1) |
| Session health (crash-free sessions) | App | Crash-free rate target |

Not sent: IP address, user id, notes, intention, coordinates, quiz answers. Retention: 90 days (proposed).

API as built (G1-25, sentry-sdk 3.0.2): off unless `SENTRY_DSN` is set. sentry-sdk 3 replaced `send_default_pii` with `data_collection`; ours sets `user_info` false, cookies, request headers, bodies and query parameters off, stack-frame variables off and source context lines 0. Breadcrumbs are off and tracing is off. `before_send` drops `user`, `breadcrumbs` and `server_name`, keeps only the request method and the URL without its query, and removes the key, `lat=`/`lon=`/`key=` parameters, coordinate pairs and IPv4 addresses from messages, exceptions, tags and extras. Upstream failures reach Sentry as an `UpstreamError` with only the endpoint and failure kind, never chained to the httpx error that holds the URL.

---

## 4. App Store privacy label, draft answers

Answers use Apple's current categories. Final answers are made at G4-07 after the proxy run (SP-2 to SP-5, SP-7).

**Tracking:** No. Usool does not link data with third-party data for advertising and does not share data with data brokers. No ATT prompt is needed.

### 4.1 Data collected

| Apple data type | Collected? | Linked to you? | Used for tracking? | Purposes | Justification |
|---|---|---|---|---|---|
| Precise Location | Yes (conservative reading) | No | No | App Functionality | The phone sends lat and lon rounded to 2 dp (about 1 km) to look up prayer times. Apple's "Coarse" type means about 3 km or worse, so 1 km is finer than coarse. Declare Precise to be safe. It is not stored with an identity: the server holds only the area key in a cache, and logs drop query strings |
| Coarse Location | No | n/a | n/a | n/a | Covered by the row above |
| Other User Content | Yes, only when the user submits "Report an issue" | No | No | App Functionality | `content_reports.message` has no user id or IP and is used only to fix content |
| Product Interaction | Yes, only if the user opts in | No | No | Analytics | PostHog events in §2, never identified, no person profile, no IP |
| Crash Data | Yes | No | No | App Functionality | Sentry, no user object |
| Performance Data | Yes | No | No | App Functionality | Sentry timings and session health |
| Other Diagnostic Data | Yes | No | No | App Functionality | Device model and OS version in Sentry |
| Health & Fitness | No | n/a | n/a | n/a | No HealthKit; prayer and dhikr logs stay on the device |
| Contact Info, Identifiers (User ID, Device ID), Purchases, Financial Info, Contacts, Browsing History, Search History, Usage Data beyond the above, Sensitive Info, Photos, Audio | No | n/a | n/a | n/a | Not collected. **Sensitive Info** (which includes religious beliefs) is not collected: school, intention, notes, prayer log, heart check-ins and progress never leave the device. The PostHog `school` property on `welcome_step_completed` is a school-of-law choice from an opted-in user. Josh and G4-07 decide whether it must be declared as Sensitive Info or dropped. **Default: drop it** if in doubt |

### 4.2 "Data not linked to you", line by line

| Line | Why it holds |
|---|---|
| No user id, no device id, no account | PRD §2, ADR 006. Nothing is created that could link records to a person |
| PostHog never identified, no person profile, IP capture off | SP-4. The SDK gets no distinct id beyond its anonymous per-install one; there is no `identify` call (G2-24 to confirm the SDK's anonymous id setting, and reset or disable persistence if it counts as a device identifier) |
| Sentry has no user object, `sendDefaultPii = false` | SP-5 |
| Location is an area, not a person | The server stores an area key in a shared cache; many users share the same key; no record says who asked |
| Content reports carry no user id, no IP | `content_reports` columns in §1.2 |
| IP address used only in memory by the rate limiter | PRD §7.1; never logged or stored |
| No data is combined across sources | Server holds no identity to combine with |

### 4.3 "Not used for tracking", line by line

| Line | Why it holds |
|---|---|
| No advertising, no ad SDKs | CLAUDE.md rule 7; ADR 016 |
| No data shared with data brokers | No third party receives data for its own use |
| No linking with third-party data | No identifiers to link |
| PostHog and Sentry are used only as our own processors | They get anonymous product and crash data and may not use it for their own purposes (check their data processing terms at H-11) |
| No ATT prompt | `NSUserTrackingUsageDescription` is not set |

## 5. `PrivacyInfo.xcprivacy` required-reason API list (draft)

Final manifest at G4-07 (`ios/Usool/PrivacyInfo.xcprivacy`, swiftui-builder). Check each reason code against Apple's current "Describing use of required reason API" page and each SDK's own manifest before shipping.

| Required-reason category | Likely triggered by | Draft reason | Notes |
|---|---|---|---|
| `NSPrivacyAccessedAPICategoryUserDefaults` | `@AppStorage`, UserDefaults, and the PostHog and Sentry SDKs | `CA92.1` (read and write the app's own settings) | Used for the settings in §1.1 |
| `NSPrivacyAccessedAPICategoryFileTimestamp` | SwiftData and file handling, content pack loader | `C617.1` (files inside the app container) | Confirm against actual calls |
| `NSPrivacyAccessedAPICategorySystemBootTime` | SDK timing code (Sentry, PostHog) | `35F9.1` (measure elapsed time) | Confirm in the SDKs' manifests |
| `NSPrivacyAccessedAPICategoryDiskSpace` | SDKs that check free space | `E174.1` (write to disk, check space first) | Include only if an SDK or our code calls it |

Other manifest keys:
- `NSPrivacyTracking`: false. `NSPrivacyTrackingDomains`: empty.
- `NSPrivacyCollectedDataTypes`: mirror §4.1 (Precise Location, Other User Content, Product Interaction, Crash Data, Performance Data, Other Diagnostic Data), all with linked false and tracking false.
- Third-party SDKs (PostHog iOS, sentry-cocoa, Adhan Swift) must ship their own privacy manifests; verify at G2-24.

## 6. Purpose strings (quoted verbatim from 09 §7.5)

| Key | Text |
|---|---|
| `NSLocationWhenInUseUsageDescription` | Usool uses your location to show prayer times and the qiblah direction for where you are. |
| `NSFaceIDUsageDescription` | Usool uses Face ID to keep your private notes locked. |

In-app permission copy from the same section (strings catalog, not Info.plist):

| Key | Text |
|---|---|
| `location.title` | Prayer times for where you are |
| `location.body` | Usool uses your location to work out today's prayer times and the direction of the qiblah. It stays on your phone; we only send a rounded area (about 1 km) to look up prayer times. |
| `notifications.title` | A gentle reminder at each prayer? |
| `notifications.body` | Get a quiet notification when each prayer time begins. You can choose which prayers in Settings, and turn them off any time. |
| `faceID.settingFooter` | Your intention and reflection notes will ask for Face ID or your passcode before they open. |
| `faceID.reason` | Unlock your private notes. |

The compass needs no separate permission on iOS, so no motion purpose string is used. No `NSLocationAlwaysAndWhenInUseUsageDescription`, no background location mode (SP-8). Note: `location.body` says "about 1 km", which matches the 2 dp rounding. As built, `InfoPlist.xcstrings` holds both purpose strings, but neither `ios/Config/Usool-Info.plist` nor the target's build settings declare `NSLocationWhenInUseUsageDescription` or `NSFaceIDUsageDescription`. Apple's `requestWhenInUseAuthorization()` page says "the presence of that key is required when calling this method". Without it no location is granted, so this fails closed, not open; check it on a device before the permission flow ships (G2-18) and again at SP-8 (G4-05).

## 7. Open items for Josh and G4-07

1. Confirm the proposed retention periods in §1 to §3 (90 days for reports and Sentry, 12 months for PostHog) and a prune job for the server caches (H-26).
2. Decide on the PostHog `school` property (see §4.1, H-26).
3. Confirm the Precise Location declaration, or keep area precision below the Apple "coarse" threshold and declare Coarse (H-26).
4. Check islamicapi.com's terms on shared caching (H-07).
5. Re-verify all required-reason codes and third-party manifests with the final SDK versions.
6. Say in Settings → Privacy that notes can appear in the user's own device backups (G3-19).
7. Export my data leaves out the profile's latitude and longitude (G1-19, H-32). They are 2 dp as built, but that is still a home area of about 1 km in a file shared through the share sheet. Josh decides: keep them out and say so in the Settings copy (recommended), or include them.
8. Timestamps, as built: `cache_prayer_times.fetched_at`, fasting rows in `cache_api` and `content_reports.created_at` are stored to the UTC day. What is left is row order within a day (§1.2), so the real control is short host log retention (item 10).
9. Reset progress keeps the analytics choice, as specified. If analytics is on, PostHog's anonymous id should be rotated on reset so new events are not joined to old ones (G2-24, H-32).
10. At H-06, check what the chosen host's edge logs keep (IP, path, query string, time) and for how long; keep it as short as the host allows. Set the proxy trust so the rate limiter sees the real client (see `docs/threat-model.md` §4).
11. Upstream budget: the API caps concurrent upstream calls at 8 but not their number (§1.2). How many calls a period may make depends on the islamicapi.com plan (H-07); Josh picks the number, `backend-builder` builds it.
12. Fasting rows build up on the device, one per area per day (§1.1). Past dates should be deleted, as prayer-times rows already are (`swiftui-builder`).
13. The reset flow (G3) must also run the scheduler with reminders off. Otherwise reminders already scheduled keep firing for up to 12 days after a reset.
14. Prayer reminders name the prayer on the lock screen when previews are shown. For someone keeping their practice private, consider a line in the reminders prompt or Settings pointing to iOS's "Show Previews" setting (Josh, copy).
15. PRD §5.2 and the `Profile` schema comment say the coordinates are full precision; the code keeps 2 dp. Recommended: the PRD says 2 dp, which is what this document now states (orchestrator, `schema-architect`).
