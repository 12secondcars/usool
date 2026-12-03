# Threat model v1 · Usool

**Owner:** `code-reviewer` · **Task:** G0-36 · **Written:** 1 Dec 2026 · **Updated:** 3 Dec 2026 (G1 privacy gate, second pass: the API fix round, the Swift client, repositories, location, reminders, the correction-pack loader and vendored code as merged at `f101610`) · **Status:** v1, draft for the privacy gate
**Reads with:** `ARCHITECTURE.md` §2, §7, §10 · PRD §5, §7, §8 · QA Plan §7 (SP-1 to SP-9) · `docs/privacy.md`

Religious affiliation is sensitive personal data. The fact that someone installed Usool, their school of law, their intention and their reflections can reveal their religion or conversion. Every section below treats it that way, and where a design choice is unclear, the answer is to collect nothing.

---

## 1. Assets

| # | Asset | Where it lives | Why it matters |
|---|---|---|---|
| A1 | The fact of using Usool, and everything that shows religious affiliation or practice (school, start point, prayer log, dhikr, heart check-ins, lesson progress) | Device (SwiftData) | Sensitive personal data. Must not leave the phone or be tied to an identity |
| A2 | Intention and reflection notes (`Profile.intention`, `ReflectionNote.text`) | Device (SwiftData, file protection `.complete`, optional Face ID lock) | The most personal text in the app |
| A3 | Precise location | Only inside the Core Location callback, which rounds it to 2 dp before passing it on. `Profile.latitude` and `longitude` hold the 2 dp value (`docs/privacy.md` §1.6) | Reveals home and masjid. Never stored or sent at full precision |
| A4 | Rounded area key, method, school and dates: sent to the API, and kept on the device in the caches and marker rows | In transit; `cache_prayer_times`, `cache_api`; on the device `PrayerTimesCache`, `RemoteCache` | Low risk alone (about 1 km), but must not be joined to an identity, and a dated series of areas is a travel history |
| A5 | The islamicapi.com key (`ISLAMICAPI_KEY`) and Supabase service credentials | API host environment only | Leak means quota theft and a cost to the founder |
| A6 | Content pack (Arabic, Quran, duʿaʾs, rulings, school attributions) and its SHA-256 manifest | Bundle, Supabase Storage, `content/` | A wrong or tampered ruling or verse is a serious failure (ARCHITECTURE §1 driver 1) |
| A7 | Partner directory (`partner_orgs`) | Postgres | A fake or stale partner could send a new Muslim to the wrong place |
| A8 | Content reports (`content_reports.message`) | Postgres | Free text from users; may include personal details they type |
| A9 | Analytics events and crash reports | PostHog, Sentry | Must stay free of A1 to A3 |
| A10 | Reputation and trust of the Rehman family sadaqah | n/a | Loss of trust harms the mission |

## 2. Actors

- Curious or malicious internet user probing the public API (no accounts exist, so every route is public).
- Attacker with a copy of the `.ipa` (strings, resources).
- Person with brief physical access to an unlocked or locked phone.
- Network observer or a captive-portal operator.
- Compromised or misbehaving third party (islamicapi.com, PostHog, Sentry, Supabase, the API host).
- Careless contributor or agent (secret in a commit, a log line with coordinates, an analytics property with free text).

## 3. Trust boundaries

```
 B1 Device (iPhone)  ──HTTPS──▶  B2 Usool API (FastAPI)  ──▶  B3 Supabase (Postgres, Storage)
        │                              │
        │                              └──HTTPS, api_key──▶  B4 islamicapi.com
        ├──HTTPS, opt-in only──▶  B5 PostHog
        └──HTTPS, scrubbed──────▶  B6 Sentry (app and API)
```

| Boundary | What crosses | Trust |
|---|---|---|
| B1 Device | User input, GPS, heading, clock, Face ID result | The app trusts the OS; the OS trusts the user. Everything stored here is private to the user |
| B1 to B2 | `GET /prayer-times`, `/fasting`, `/nisab`, `/directory`, `/config`, `POST /report-content` | The API trusts nothing from the app. Every input is validated |
| B2 to B3 | SQL through the server's own database role; Storage reads of correction packs | Only the API's role can read or write; RLS is on with no `anon` or `authenticated` policies |
| B2 to B4 | Query with `api_key`, rounded lat and lon | islamicapi.com is untrusted: every response is parsed with a Pydantic model and an unexpected shape returns 502 |
| B1 to B5 | Typed events, only after opt-in | PostHog is trusted with anonymous counts only |
| B1 and B2 to B6 | Crash and error events | Sentry is trusted with scrubbed data only |

## 4. STRIDE per boundary

S spoofing, T tampering, R repudiation, I information disclosure, D denial of service, E elevation of privilege. "SP" ids are in QA Plan §7 and listed in §6 below.

### B1 Device

| | Threat | Control | Owner |
|---|---|---|---|
| S | Someone opens a locked phone's notes | Face ID or passcode gate (`.deviceOwnerAuthentication`); locked notes not shown in the app switcher snapshot or to VoiceOver (SP-9) | G2-21 |
| T | Tampered local store or a bad migration corrupts progress | Versioned SwiftData schema, migration tests; on failure keep the old store and show content read-only | G0-09, G1-46 |
| R | n/a: no accounts, no audit trail needed | None by design | n/a |
| I | Notes or location read from storage or backups | As built: `.complete` on the store folder, store, `-wal` and `-shm` files and the migration backup, through a seam tested with a fake; the real class reads back only on a physical device, so the device run is the proof (H-32). The profile keeps 2 dp. "Export my data" leaves out coordinates and caches; "Reset progress" deletes all ten models (DB-4, DB-5) | G1-16, G1-18, G1-19 |
| I | The phone builds up a dated history of where the user was | As built: prayer-times rows for past dates, and for any other area, method or zone, are deleted. Not yet: `fasting.<area>.<date>` rows in `RemoteCache` are never deleted, one per area per day (failing test `PrivacyGate2FastingCacheTests`) | G1-18 |
| I | A reminder on the lock screen shows that the user prays (sensitive for someone keeping a conversion private) | Reminders only after the user's own yes; the scheduler cannot ask for permission and adds nothing when opted out; the text is the prayer name and time only, `userInfo` holds only a signature; iOS "Show Previews" controls the lock screen (`docs/privacy.md` §1.5, open item 14) | G1-09, G3-20 |
| I | Reminders keep firing after "Reset progress" | Reset does not touch pending requests; the reset flow must run the scheduler with reminders off (`docs/privacy.md` open item 13) | G3 |
| I | Secrets or fixtures in the `.ipa` | gitleaks and an `.ipa` strings scan (SP-1) | G0-13, G4-05 |
| D | Location denied, compass absent, clock changes | City picker, manual dial, time zone reschedule (ARCHITECTURE §10) | G1-15, G1-09 |
| E | Over-broad permissions | When In Use only, no background location, no extra entitlements; purpose strings from 09 §7.5 (SP-8). As built: no Always or background location API anywhere; the compass starts location updates only with When In Use already granted and drops the positions unread. The purpose-string keys are not in Info.plist yet (`docs/privacy.md` §6) | G1-15, G2-18, G4-05 |

### B1 to B2 (API surface)

| | Threat | Control | Owner |
|---|---|---|---|
| S | Anyone can call the public API | Accepted: routes expose only public data; no per-user data exists to protect in the MVP | G0-07 |
| T | Malformed or hostile input | Pydantic validation (lat -90..90, lon -180..180, at most 2 dp, no NaN or infinity; `days` ≤ 30; `from` and `date` from 2 days before to 60 days after the server's UTC today; `method` allowed set; `school` in {1, 2}; report ids in the pack's shapes), body limit 8 KB | G1-22, G1-24, G1-25 |
| R | n/a | No user identifiers, so none to repudiate | n/a |
| I | Coordinates in logs or URLs | App rounds to 2 dp first; uvicorn access logs drop query strings; no coordinates logged; client IP held in memory only by slowapi (SP-2). As built in the client: `AreaKey` is the only way to pass a place; ephemeral session with no cookies, URL cache or credential store; no custom headers; typed errors carry no URL. Not yet: `AreaKey` sends `-0.0` for a value just below zero, so the sign halves the 0.00 cell on the wire (failing test `PrivacyGate2AreaKeyTests`; the server normalises it) | G1-25, G1-26 |
| I | Default request headers (`User-Agent` with app build, CFNetwork and Darwin versions; `Accept-Language`) reach the API and the host's edge logs | Not identifiers; the server stores none of them; API Sentry drops request headers | G1-26, H-06 |
| I | `/directory` reveals user location | Server returns all verified partners; the phone filters by distance (SP-2) | G1-24, G3-17 |
| D | Request floods and fuzzing | slowapi 60 requests a minute per IP, 5 a minute on `POST /report-content`, response size caps; Schemathesis and fuzz (SP-6) | G1-25, G4-06 |
| S, D | A client forges `X-Forwarded-For` to dodge its limit (a new bucket per request) or to use up someone else's. uvicorn with `FORWARDED_ALLOW_IPS=*` takes the leftmost, client-written entry. Left unset, every caller behind the host proxy shares one 60-a-minute bucket | Trust only the host's proxy addresses, never `*`, or key the limiter on the hop the host's edge appends (or the host's own client-IP header). Test it against the chosen host | G1-27, H-06 |
| D | Upstream quota and cost amplification: one `/prayer-times` request can make 30 upstream calls, and any new area misses the cache | As built: `from` and `date` limited to a 63-day window, refused with 422 before any work (the year 9999 crash is gone); at most 8 upstream calls in flight per process. Not yet: a budget on the number of calls, so a steady stream of new areas still spends the quota at the semaphore's pace (failing test `test_sp_6_upstream_call_volume_is_bounded_not_only_its_concurrency`; the size depends on the plan, H-07); asking the upstream for a month at a time (it accepts `date=YYYY-MM`) | G1-22, G1-25, H-07 |
| E | CORS or auth confusion | No CORS (native client only); no `/me/*` routes in the MVP | G0-07 |

### B2 Usool API and B3 Supabase

| | Threat | Control | Owner |
|---|---|---|---|
| S | Direct database access with a stolen anon key | RLS enabled on every table with no `anon` or `authenticated` policies; only the server role connects | G0-08 |
| T | Tampered correction pack in Storage | As built (the loader; the download is not built yet): a downloaded pack is used only if its SHA-256 matches the manifest, the manifest's and the pack's schema version are the app's, and `minAppVersion` allows it; any failure means the bundled pack (fail closed). The hash and the manifest come from the same place, so this catches a corrupt or partial download, not a pack and manifest replaced together by anyone who can write to the bucket. Before the download lands: sign the manifest with a key kept off the server and check it against a public key in the bundle (CryptoKit Curve25519, no new dependency) | G0-32, G1-36 |
| I | Fetching a correction pack tells Supabase the phone's IP and when it checked | Fetch with no key, cookie or identifier, at most once a day; or fetch through our API so Supabase sees only the server. Decide when the download is designed | G1-36 |
| T | Cache poisoning of `cache_prayer_times` | Rows written only after Pydantic parsing; keyed by `area_key`, `date`, `method`, `school` | G1-21, G1-22 |
| R | Who changed a partner row | `partner_orgs` rows are seeded and verified by Josh; `verified_at` recorded | G0-08, G3-28 |
| I | Report text includes personal details | `content_reports` has no user id and no IP; message ≤ 1000 characters; markup and control characters stripped; the four ids accept only the pack's shapes, so only `message` is free text; the API role can insert but not read; digest goes only to the content owner | G1-24 |
| I | Timing join: a row's time matched against the host's request logs (IP, path, time) ties an IP to a ~1 km area or to a report | As built: `cache_prayer_times.fetched_at`, fasting rows in `cache_api` and `content_reports.created_at` hold the UTC day only (tested, and the mutations that undo it fail); `content_reports.id` is a random UUID; the nisab row keeps its exact time but holds only a currency. Left: Postgres still orders a day's rows (inserting transaction id, place on disk), and `params_hash` can be reversed by trying every area, so someone with the database and the host log can still line them up. Keep host log retention short | G1-22, G1-24, H-06 |
| I | Service credentials leak | Held in the API host environment only; gitleaks | G0-13, H-09 |
| D | Upstream outage cascades | Long cache TTLs, 502 on bad upstream, device fallback | G1-22 |
| E | SQL injection | SQLAlchemy Core with bound parameters; Pydantic types in | G0-07 |

### B2 to B4 islamicapi.com

| | Threat | Control | Owner |
|---|---|---|---|
| S | Upstream replaced by a bad host | HTTPS only; pinned base URL in server config | G1-21 |
| T | Unexpected or hostile payload | Pydantic models for every response; 502 rather than guessing | G1-21 |
| I | Key leaks through logs or error messages | Key only in the server environment; logs drop query strings; fixture recorder strips the key. As built: httpx and httpcore loggers held at WARNING (they print the keyed URL at INFO); `UpstreamError` carries only the endpoint and kind and is never chained to an httpx error (tested); redirects not followed; Sentry frame variables off and the key scrubbed in `before_send`; cache rows hold our normalised payload, never the upstream body | G1-21, G1-25, H-08 |
| I | Key left in the recorder operator's shell history (`ISLAMICAPI_KEY=... uv run ...` is saved by zsh) | Read it with `read -rs ISLAMICAPI_KEY && export ISLAMICAPI_KEY` before running the recorder. As built: the fixture README and the recorder's docstring say so, and the recorder never prints exception text or a non-JSON body (tested; both mutations fail). Not yet: H-08 in `docs/HUMAN-PENDING.md`, the step Josh follows, still shows the old command (failing test `test_api_6_the_recorder_command_josh_is_given_keeps_the_key_out_of_shell_history`) | G1-20, H-08 |
| I | Upstream learns who our users are | Server sends only the rounded area and no user data; many users share one server key | G1-22 |
| D | Rate limit or outage upstream | Cache for 400 days (times and fasting) and 12 h (nisab); `/health/upstream` synthetic check | G1-22, G1-23 |
| E | n/a | Read-only API key scope | n/a |

### B5 PostHog (opt-in analytics)

| | Threat | Control | Owner |
|---|---|---|---|
| S | Events attributed to a person | Never identified; no `identify`; no person profiles (SP-4) | G2-24 |
| T | Event schema drift adds a free-text property | Typed Swift enum of events with typed associated values | G2-24 |
| I | Analytics reveals religion for people who did not consent | Opted out until the user says yes; nothing sent before opt-in (SP-3); IP capture off; no session replay | G2-24 |
| I | Coordinates, intention, reflection or quiz answers in events | Not in the event schema; reviewed against 10 Onboarding §6 (SP-4) | G2-24, G4-07 |
| D | SDK slows startup | Starts after first frame; disabled when no key | G2-24 |

### B6 Sentry (crash and error reporting)

| | Threat | Control | Owner |
|---|---|---|---|
| S | n/a | No user identity attached | n/a |
| T | n/a | n/a | n/a |
| I | Notes or coordinates in a crash report or breadcrumb | `sendDefaultPii = false`; `beforeSend` strips intention and reflection text; test plants note text and checks it is gone (SP-5) | G2-24 |
| I | Server logs carry coordinates | Same scrubbing on `sentry-sdk[fastapi]`; query strings dropped | G1-25 |
| D | Alert fatigue | Thresholds in ARCHITECTURE §9 | G1-25 |

### Vendored code (inside B1)

Three libraries are copied into the repository instead of resolved as packages (ADR 020): the Swift OpenAPI runtime and HTTP Types (`ios/Packages/UsoolAPI/Vendor`, the network path) and Adhan Swift (`ios/Packages/UsoolPlatform/Vendor`, the offline prayer-time fallback).

| | Threat | Control | Owner |
|---|---|---|---|
| T | Vendored source differs from upstream: an edit slipped in, a file was "tidied", or the tag is wrong | `VENDORED.md` in each folder records tag and commit; local targets, not products, so only the owning package can import them; SwiftLint skips the folders. Checked 3 Dec 2026 against the upstream archives: OpenAPIRuntime 1.13.4 (`b9ebb3f`) and HTTPTypes 1.8.0 (`bff4b69`) are byte for byte upstream `Sources/`, with upstream's own `LICENSE.txt` and `NOTICE.txt`; Adhan 1.5.0 (`a6fa2de`) is upstream `Sources/` less `Qibla.swift` and `SunnahTimes.swift`, as recorded; each tag resolves to its recorded commit. Re-diff on every update | G1-26, ADR 004, ADR 020 |
| I | Vendored HTTP code logs a URL, adds a header or keeps a cookie | No logging calls and no extra headers in the vendored or generated code (searched); the transport sets cookies, URL cache and credential store off (`docs/privacy.md` §1.3) | G1-26 |
| E, D | A security fix upstream is missed: vendored code is not in `Package.resolved`, so Dependabot never sees it | Watch the three repositories' releases and security advisories; on a security release, re-vendor at the new tag with an ADR line and a fresh diff | `schema-architect`, each release cycle |

---

## 5. ARCHITECTURE §7 threats, one row each

| §7 threat | Control | Owning task(s) | SP |
|---|---|---|---|
| API key leak | Key only in `ISLAMICAPI_KEY` on the server; gitleaks on every PR and on the built `.ipa` strings | G0-13, G4-05 | SP-1 |
| Abuse of the API | Pydantic validation, slowapi per-IP limits (IP in memory only), response size caps, 8 KB body limit, no CORS | G1-25, G4-06 | SP-6 |
| Location privacy | 2 dp rounding on the device, inside the Core Location callback, and again in `AreaKey` for the client; logs drop query strings; no background location; When In Use only; past prayer-times rows pruned (fasting rows not yet) | G1-15, G1-18, G1-25, G1-26, G4-05 | SP-2, SP-8 |
| Sensitive data (religion) | No identifiers; PostHog off until opt-in, never identified, no profiles, no IP; Sentry `sendDefaultPii = false`, `beforeSend` strips intention and reflection text | G2-24, G4-07 | SP-3, SP-4, SP-5 |
| Local data | Notes in SwiftData with `.complete` file protection; excluded from analytics and crash reports; optional Face ID lock with passcode fallback; "Export my data" and "Reset progress" | G1-16, G1-19, G2-21 | SP-9 |
| Content tampering | SHA-256 manifest; HTTPS from Supabase Storage; fall back to bundled pack. The hash proves integrity, not origin: sign the manifest before the download is built (§4, B2 and B3) | G0-32, G1-36 | none (CT-12 in QA Plan §4) |
| Database exposure | RLS on every table, no `anon` or `authenticated` policies; service credentials only on the API server | G0-08, G1-24 | none (API and migration tests) |
| Supply chain | `Package.resolved` and `uv.lock` committed; Dependabot weekly; `pip-audit` in CI; a new dependency needs an ADR line (ADR 012, ADR 017). Vendored code is checked against its upstream commit and watched by hand, since Dependabot cannot see it (ADR 020, §4 vendored code) | G0-13, G0-06, G1-26 | none (CI) |
| Phase 2 accounts | Designed only: Clerk iOS SDK, JWT check on `/me/*`, RLS on the Clerk subject, Svix-verified webhooks. Not built; needs a privacy review before it is | G1-47 (ADR only) | n/a |

## 6. Controls mapped to SP-1 to SP-9

| SP | Test (QA Plan §7) | Protects | Controls | Built by | Verified at |
|---|---|---|---|---|---|
| SP-1 | No secrets in the `.ipa` | A5 | Server-side key, gitleaks, `.ipa` strings scan | G0-13, G4-05 | G4-05 |
| SP-2 | Network traffic has only 2 dp coordinates to `/prayer-times` and `/fasting`; no device IDs; no intention or reflection text; `/directory` gets no location | A1, A2, A3, A4 | Rounding on the device; phone-side directory filter; typed API client (`AreaKey`, ephemeral session); `-0.0` fix pending (`PrivacyGate2AreaKeyTests`) | G1-15, G1-18, G1-24, G1-26, G3-17 | G4-07 (proxy run, H-18b) |
| SP-3 | Analytics off by default; nothing to PostHog before opt-in | A1, A9 | Opt-out default; transport disabled until consent | G2-24 | G2-24 test, G4-07 |
| SP-4 | After opt-in, events match the schema exactly; no IP, no person profile, no `identify` | A1, A9 | Typed event enum; PostHog config | G2-24 | G4-07 |
| SP-5 | Sentry events contain no intention, reflection or coordinates | A2, A3, A9 | `sendDefaultPii = false`; `beforeSend` scrubbing | G2-24, G1-25 | G2-24 test, G4-07 |
| SP-6 | API abuse: fuzz, oversize bodies, rate limit | A4, A5, A7 | Pydantic, body limit, slowapi, date window, upstream concurrency cap; upstream call budget pending (`test_sp_6_upstream_call_volume_is_bounded_not_only_its_concurrency`) | G1-22, G1-25 | G4-06 |
| SP-7 | Store declarations match observed behaviour | A1 | `docs/privacy.md`, `PrivacyInfo.xcprivacy`, privacy label; on-device retention as declared (fasting rows pending, `PrivacyGate2FastingCacheTests`) | G0-37, G1-18, G4-07 | G4-07 |
| SP-8 | When In Use only; no background location; purpose strings match 09 §7.5 | A3 | Info.plist and entitlements | G1-15, G4-05 | G4-05 |
| SP-9 | Notes not readable in the app switcher snapshot or by VoiceOver while locked; store uses complete file protection | A2 | `NotesLockGate`, file protection through a tested seam | G1-16, G2-21 | G2-21 unit test, `FileProtectionTests.realFileSystem` on a device (H-32), G4-07 |

## 7. Residual risks and open items

- **Public API with no auth.** Accepted. Abuse is limited by rate limits and cheap, cacheable responses. Revisit if costs rise.
- **islamicapi.com terms** on shared caching are unchecked (H-07).
- **No Face ID lock by default.** Notes are protected by device lock and file protection; the lock is opt-in.
- **Backups.** Notes may be in iCloud or device backups under the user's own Apple settings. Settings copy should say so when G3-19 is built (flag to `content-writer`).
- **Opt-in users are a self-selected group.** Even anonymous events show religious practice, so the event list stays minimal and is reviewed at G4-07.
- **Content reports** are free text and could hold personal details. Retention is limited and the digest is read only by the content owner (see `docs/privacy.md`).
- **Monitoring thresholds** (ARCHITECTURE §9) are alerts, not controls.
- **Shared cache rows show where users are.** A `cache_prayer_times` row exists only because someone asked for that ~1 km area. In a sparse area that can point at one household. Accepted for the MVP because the offline cache needs it. `fetched_at` is stored to the day as built; pruning old rows is still proposed (H-26). Row order within a day remains (§4, B2 and B3).
- **Whole-store `.complete` protection** makes the SwiftData store unreadable a few seconds after the phone locks. That is safe today (no background work), but any future background refresh will fail to read or write it. Only a physical device can show the class is really applied (H-32).
- **Upstream spend has no ceiling yet.** The concurrency cap slows a flood of new areas but does not stop it; until a budget exists, quota and cost depend on per-IP limits and on the host's proxy trust being right (H-06, H-07).
- **Reminders reveal practice to anyone who sees the lock screen** when previews are on. Accepted: reminders are opt-in and name only the prayer.
