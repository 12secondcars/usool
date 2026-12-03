# Threat model v1 · Usool

**Owner:** `code-reviewer` · **Task:** G0-36 · **Written:** 1 Dec 2026 · **Updated:** 2 Dec 2026 (G1 privacy gate: rows for the API as built) · **Status:** v1, draft for the privacy gate
**Reads with:** `ARCHITECTURE.md` §2, §7, §10 · PRD §5, §7, §8 · QA Plan §7 (SP-1 to SP-9) · `docs/privacy.md`

Religious affiliation is sensitive personal data. The fact that someone installed Usool, their school of law, their intention and their reflections can reveal their religion or conversion. Every section below treats it that way, and where a design choice is unclear, the answer is to collect nothing.

---

## 1. Assets

| # | Asset | Where it lives | Why it matters |
|---|---|---|---|
| A1 | The fact of using Usool, and everything that shows religious affiliation or practice (school, start point, prayer log, dhikr, heart check-ins, lesson progress) | Device (SwiftData) | Sensitive personal data. Must not leave the phone or be tied to an identity |
| A2 | Intention and reflection notes (`Profile.intention`, `ReflectionNote.text`) | Device (SwiftData, file protection `.complete`, optional Face ID lock) | The most personal text in the app |
| A3 | Precise location (`Profile.latitude`, `longitude`) | Device only | Reveals home and masjid. Never sent; only a 2 dp rounded area is |
| A4 | Rounded area key and method and school sent to the API | In transit; `cache_prayer_times` | Low risk alone (about 1 km), but must not be joined to an identity |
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
| I | Notes or location read from storage or backups | File protection `.complete`; precise coordinates stay in the store and are never sent; "Export my data" and "Reset progress" in Settings | G1-16, G1-19 |
| I | Secrets or fixtures in the `.ipa` | gitleaks and an `.ipa` strings scan (SP-1) | G0-13, G4-05 |
| D | Location denied, compass absent, clock changes | City picker, manual dial, time zone reschedule (ARCHITECTURE §10) | G1-15, G1-09 |
| E | Over-broad permissions | When In Use only, no background location, no extra entitlements; purpose strings from 09 §7.5 (SP-8) | G4-05 |

### B1 to B2 (API surface)

| | Threat | Control | Owner |
|---|---|---|---|
| S | Anyone can call the public API | Accepted: routes expose only public data; no per-user data exists to protect in the MVP | G0-07 |
| T | Malformed or hostile input | Pydantic validation (lat -90..90, lon -180..180, `days` ≤ 30, `method` allowed set, `school` in {1, 2}), body limit 8 KB | G1-22, G1-25 |
| R | n/a | No user identifiers, so none to repudiate | n/a |
| I | Coordinates in logs or URLs | App rounds to 2 dp first; uvicorn access logs drop query strings; no coordinates logged; client IP held in memory only by slowapi (SP-2) | G1-25 |
| I | `/directory` reveals user location | Server returns all verified partners; the phone filters by distance (SP-2) | G1-24, G3-17 |
| D | Request floods and fuzzing | slowapi 60 requests a minute per IP, 5 a minute on `POST /report-content`, response size caps; Schemathesis and fuzz (SP-6) | G1-25, G4-06 |
| S, D | A client forges `X-Forwarded-For` to dodge its limit (a new bucket per request) or to use up someone else's. uvicorn with `FORWARDED_ALLOW_IPS=*` takes the leftmost, client-written entry. Left unset, every caller behind the host proxy shares one 60-a-minute bucket | Trust only the host's proxy addresses, never `*`, or key the limiter on the hop the host's edge appends (or the host's own client-IP header). Test it against the chosen host | G1-27, H-06 |
| D | Upstream quota and cost amplification: one `/prayer-times` request can make 30 upstream calls; `from` accepts any date (year 1 to 9999; 9999-12-31 crashes with a 500); any area and each unsupported currency reach the upstream | Bound `from` to a window around today; a process-wide upstream call budget; ask the upstream for a month at a time (it accepts `date=YYYY-MM`) | G1-22, G1-25 |
| E | CORS or auth confusion | No CORS (native client only); no `/me/*` routes in the MVP | G0-07 |

### B2 Usool API and B3 Supabase

| | Threat | Control | Owner |
|---|---|---|---|
| S | Direct database access with a stolen anon key | RLS enabled on every table with no `anon` or `authenticated` policies; only the server role connects | G0-08 |
| T | Tampered correction pack in Storage | SHA-256 manifest, `minAppVersion` and schema version checks in the app; fall back to the bundled pack | G0-32, G1-36 |
| T | Cache poisoning of `cache_prayer_times` | Rows written only after Pydantic parsing; keyed by `area_key`, `date`, `method`, `school` | G1-21, G1-22 |
| R | Who changed a partner row | `partner_orgs` rows are seeded and verified by Josh; `verified_at` recorded | G0-08, G3-28 |
| I | Report text includes personal details | `content_reports` has no user id and no IP; message ≤ 1000 characters; markup and control characters stripped; the API role can insert but not read; digest goes only to the content owner | G1-24 |
| I | Timing join: exact `cache_prayer_times.fetched_at` or `content_reports.created_at` matched against the host's request logs (IP, path, time) ties an IP to a ~1 km area or to a report | Store these timestamps to the day; keep host log retention short | G1-22, G1-24, H-06 |
| I | Service credentials leak | Held in the API host environment only; gitleaks | G0-13, H-09 |
| D | Upstream outage cascades | Long cache TTLs, 502 on bad upstream, device fallback | G1-22 |
| E | SQL injection | SQLAlchemy Core with bound parameters; Pydantic types in | G0-07 |

### B2 to B4 islamicapi.com

| | Threat | Control | Owner |
|---|---|---|---|
| S | Upstream replaced by a bad host | HTTPS only; pinned base URL in server config | G1-21 |
| T | Unexpected or hostile payload | Pydantic models for every response; 502 rather than guessing | G1-21 |
| I | Key leaks through logs or error messages | Key only in the server environment; logs drop query strings; fixture recorder strips the key. As built: httpx and httpcore loggers held at WARNING (they print the keyed URL at INFO); `UpstreamError` carries only the endpoint and kind and is never chained to an httpx error (tested); redirects not followed; Sentry frame variables off and the key scrubbed in `before_send`; cache rows hold our normalised payload, never the upstream body | G1-21, G1-25, H-08 |
| I | Key left in the recorder operator's shell history (`ISLAMICAPI_KEY=... uv run ...` is saved by zsh) | Read it with `read -rs ISLAMICAPI_KEY; export ISLAMICAPI_KEY` before running the recorder | H-08 |
| I | Upstream learns who our users are | Server sends only the rounded area and no user data; many users share one server key | G1-22 |
| D | Rate limit or outage upstream | Cache for 400 days (times) and 12 h (nisab); `/health/upstream` synthetic check | G1-22, G1-23 |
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

---

## 5. ARCHITECTURE §7 threats, one row each

| §7 threat | Control | Owning task(s) | SP |
|---|---|---|---|
| API key leak | Key only in `ISLAMICAPI_KEY` on the server; gitleaks on every PR and on the built `.ipa` strings | G0-13, G4-05 | SP-1 |
| Abuse of the API | Pydantic validation, slowapi per-IP limits (IP in memory only), response size caps, 8 KB body limit, no CORS | G1-25, G4-06 | SP-6 |
| Location privacy | 2 dp rounding on the device; logs drop query strings; no background location; When In Use only | G1-15, G1-25, G4-05 | SP-2, SP-8 |
| Sensitive data (religion) | No identifiers; PostHog off until opt-in, never identified, no profiles, no IP; Sentry `sendDefaultPii = false`, `beforeSend` strips intention and reflection text | G2-24, G4-07 | SP-3, SP-4, SP-5 |
| Local data | Notes in SwiftData with `.complete` file protection; excluded from analytics and crash reports; optional Face ID lock with passcode fallback; "Export my data" and "Reset progress" | G1-16, G1-19, G2-21 | SP-9 |
| Content tampering | SHA-256 manifest; HTTPS from Supabase Storage; fall back to bundled pack | G0-32, G1-36 | none (CT-12 in QA Plan §4) |
| Database exposure | RLS on every table, no `anon` or `authenticated` policies; service credentials only on the API server | G0-08, G1-24 | none (API and migration tests) |
| Supply chain | `Package.resolved` and `uv.lock` committed; Dependabot weekly; `pip-audit` in CI; a new dependency needs an ADR line (ADR 012, ADR 017) | G0-13, G0-06 | none (CI) |
| Phase 2 accounts | Designed only: Clerk iOS SDK, JWT check on `/me/*`, RLS on the Clerk subject, Svix-verified webhooks. Not built; needs a privacy review before it is | G1-47 (ADR only) | n/a |

## 6. Controls mapped to SP-1 to SP-9

| SP | Test (QA Plan §7) | Protects | Controls | Built by | Verified at |
|---|---|---|---|---|---|
| SP-1 | No secrets in the `.ipa` | A5 | Server-side key, gitleaks, `.ipa` strings scan | G0-13, G4-05 | G4-05 |
| SP-2 | Network traffic has only 2 dp coordinates to `/prayer-times` and `/fasting`; no device IDs; no intention or reflection text; `/directory` gets no location | A1, A2, A3, A4 | Rounding on the device; phone-side directory filter; typed API client | G1-18, G1-24, G3-17 | G4-07 (proxy run, H-18b) |
| SP-3 | Analytics off by default; nothing to PostHog before opt-in | A1, A9 | Opt-out default; transport disabled until consent | G2-24 | G2-24 test, G4-07 |
| SP-4 | After opt-in, events match the schema exactly; no IP, no person profile, no `identify` | A1, A9 | Typed event enum; PostHog config | G2-24 | G4-07 |
| SP-5 | Sentry events contain no intention, reflection or coordinates | A2, A3, A9 | `sendDefaultPii = false`; `beforeSend` scrubbing | G2-24, G1-25 | G2-24 test, G4-07 |
| SP-6 | API abuse: fuzz, oversize bodies, rate limit | A4, A5, A7 | Pydantic, body limit, slowapi | G1-25 | G4-06 |
| SP-7 | Store declarations match observed behaviour | A1 | `docs/privacy.md`, `PrivacyInfo.xcprivacy`, privacy label | G0-37, G4-07 | G4-07 |
| SP-8 | When In Use only; no background location; purpose strings match 09 §7.5 | A3 | Info.plist and entitlements | G1-15, G4-05 | G4-05 |
| SP-9 | Notes not readable in the app switcher snapshot or by VoiceOver while locked; store uses complete file protection | A2 | `NotesLockGate`, file protection | G2-21 | G2-21 unit test, G4-07 |

## 7. Residual risks and open items

- **Public API with no auth.** Accepted. Abuse is limited by rate limits and cheap, cacheable responses. Revisit if costs rise.
- **islamicapi.com terms** on shared caching are unchecked (H-07).
- **No Face ID lock by default.** Notes are protected by device lock and file protection; the lock is opt-in.
- **Backups.** Notes may be in iCloud or device backups under the user's own Apple settings. Settings copy should say so when G3-19 is built (flag to `content-writer`).
- **Opt-in users are a self-selected group.** Even anonymous events show religious practice, so the event list stays minimal and is reviewed at G4-07.
- **Content reports** are free text and could hold personal details. Retention is limited and the digest is read only by the content owner (see `docs/privacy.md`).
- **Monitoring thresholds** (ARCHITECTURE §9) are alerts, not controls.
- **Shared cache rows show where users are.** A `cache_prayer_times` row exists only because someone asked for that ~1 km area. In a sparse area that can point at one household. Accepted for the MVP because the offline cache needs it; storing `fetched_at` to the day and pruning old rows keep it small.
- **Whole-store `.complete` protection** makes the SwiftData store unreadable a few seconds after the phone locks. That is safe today (no background work), but any future background refresh will fail to read or write it.
