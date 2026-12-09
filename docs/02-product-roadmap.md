# 02 · Product Roadmap

**Product:** Usool · **Owner:** Josh Kapur · **Status:** v2.0 · **Last updated:** 1 Dec 2026
**Reads with:** 01 Market Research, 04 PRD, 10 Onboarding & Activation, 12 Growth
**v2.0 change:** the MVP is a native iPhone app (SwiftUI, iOS 26+) with a FastAPI backend. Android moves to Phase 3. Optional accounts (Clerk) and an on-device lesson finder join Phase 2. The app stays free with no in-app payments, and launches without an AI chat.

---

## 1. Product vision

> Within their first 30 days, every new Muslim who installs Usool can make wudu and pray all five prayers correctly, knows what they believe and why, and knows who to turn to when they have a question.

Three principles decide every trade-off:

1. **Prayer first.** The book calls learning the prayer a new Muslim's most important task. Anything that delays a user's first correct prayer is lower priority.
2. **Learn it, then do it, on the same screen.** Lessons connect to the tools that put them into practice.
3. **Gentle over sticky.** No streak loss, no guilt, no dark patterns. Retention comes from usefulness at prayer time, not from fear of missing out.

---

## 2. The core loop

```
            ┌────────────────────────────────────────────────┐
            │  OPEN  · Opening dedication (≈2 s, every launch) │
            └───────────────────────┬────────────────────────┘
                                    ▼
            ┌────────────────────────────────────────────────┐
            │  TODAY · next prayer + "Continue" lesson card    │
            └──────────┬──────────────────────────┬──────────┘
                       ▼                          ▼
        ┌──────────────────────────┐   ┌──────────────────────────┐
        │ LEARN · lesson (5–14 min) │   │ DO · prayer walkthrough,  │
        │ → check-in (3 questions)  │──▶│ wudu guide, qiblah, zakah │
        └──────────────┬───────────┘   └─────────────┬────────────┘
                       ▼                             ▼
        ┌──────────────────────────────────────────────────────┐
        │ MARK · tick the prayer, count the dhikr, check in your │
        │ heart (no score, nothing lost if you miss a day)       │
        └───────────────────────────┬──────────────────────────┘
                                    ▼
        ┌──────────────────────────────────────────────────────┐
        │ RETURN · local notification at the next prayer time    │
        └──────────────────────────────────────────────────────┘
```

The loop runs five times a day around the prayers, which is a natural, non-manipulative reason to open the app. The learning loop (lesson then check-in then next lesson) runs inside it at the user's own pace.

---

## 3. Feature scope

Everything below exists in the prototype unless marked **NEW**. "MVP" means Phase 1.

### 3.1 MoSCoW for the MVP

| Priority | Feature | Prototype frame | Notes |
|---|---|---|---|
| **Must** | Opening dedication, every launch | 00 Opening | Auto-advances after ≈2 s once prayer times are loaded; tap to skip |
| **Must** | Welcome: starting point, school of law, intention | 01 Welcome | 3 starting points × 5 school options |
| **Must** | Quick tour, three profiles | 01b, 01c, 01d + Tour component | 8 stops; replay from "?" on Today |
| **Must** | Today | 02 Today | Next prayer card, prayer ticks, Continue, three dimensions, daily remembrance counter |
| **Must** | The Path, 7 stages, 49 lessons, Essentials filter | 03 The Path | Essentials = 12 lessons |
| **Must** | Lesson template + all 49 lessons | 04 Lesson, 1.4, 2.1 to 7.8 | 47 built in prototype; **2 NEW** (1.1, 1.2), full text in Content Spec |
| **Must** | Check-ins | 05 Check-in | Prototype has 3 questions for lesson 1.3. **NEW:** check-ins for all 12 Essentials (Content Spec §5). Other lessons: Phase 2 |
| **Must** | Wudu guide | 06 | 9 steps, Essential vs Recommended, dua after wudu from API |
| **Must** | Prayer tab with live times | 07 | islamicapi.com via the FastAPI server, on-device fallback (Adhan Swift) |
| **Must** | How to pray + Prayer reference | 08, 08b | 12-step walkthrough, hide-Arabic toggle, four-school differences |
| **Must** | Qiblah compass | Qiblah compass | On-device great-circle bearing; compass heading; haptic when aligned |
| **Must** | Words (58 terms in 3 sets) + 99 Names | 09, 09b, 09c | One scrolling page for the Names in the app |
| **Must** | Heart | 10 | Four states of the heart, seven vices, seven virtues |
| **Must** | Zakah lesson with live nisab + calculator | 12 | Gold and silver nisab in CAD |
| **Must** | Four schools lesson + two comparison pages | 1.4, 13, 13b | Filter by school |
| **Must** | Prayer-time notifications | **NEW** | Local, scheduled on the device, per-prayer on/off |
| **Must** | Settings | **NEW** | Location, calculation method, school, notifications, Arabic display, text size, privacy, about and dedication |
| **Must** | Offline: all lessons, guides, words and the last 30 days of prayer times work with no network | **NEW** | Content ships in the app binary |
| **Should** | Circle as a **directory** (vetted orgs, Friday prayer finder link, new-Muslim circles) | 11 Circle | Prototype shows mentor card with placeholders; MVP replaces mentor with "Find a mentor through a partner masjid" |
| **Should** | Optional Face ID lock on intention and reflection notes | **NEW** | LocalAuthentication, passcode fallback, off by default |
| **Could** | Daily remembrance choices beyond salawat | 02 Today | Phase 2 |
| **Won't (MVP)** | Android | n/a | Phase 3, native Kotlin, once iOS activation is proven |
| **Won't (MVP)** | Accounts and sync | n/a | Phase 2, optional, Clerk |
| **Won't (MVP)** | AI chat or AI-generated answers | n/a | Religious answers come only from reviewed content. A lesson finder that routes questions to reviewed lessons is Phase 2 |
| **Won't (MVP)** | In-app messaging with mentors | n/a | Safeguarding first; Phase 3 at the earliest |
| **Won't (MVP)** | Audio recitation | n/a | Needs licensed audio; Phase 2 |
| **Won't (ever)** | Ads, paywalls, subscriptions, in-app purchases, streak-loss mechanics, public leaderboards | n/a | Conflicts with Sadaqah and tone |

### 3.2 Fixes carried over from the prototype review

These are inconsistencies in the prototype the build must resolve (also tracked in UI Kit and QA):

1. The tour says "Seven stages and 52 lessons"; the Path defines **49**. Use 49, derived from the content, unless three more lessons are added on purpose.
2. Lesson 1.3 header shows "2 / 4" but "Lesson 3". Should be "3 / 4".
3. Stage 1 lessons 1.1 "Advice for the journey" and 1.2 "The human story" have no screens. Content Spec §4 provides the finished text.
4. Circle uses placeholders (`[MENTOR NAME]`, `[YOUR MASJID]`, `[VENUE]`). Replace with real partner data or the empty states in Content Spec §7.
5. Prayer times, nisab and the Hijri date are a 29 Nov 2026 Toronto snapshot. Wire them live.

---

## 4. Phased rollout

Dates assume work starts **Mon 1 Dec 2026** with the agent team in AGENTS.md. Islamic dates are approximate and depend on moon sighting.

| Phase | Window | Goal | Exit criteria |
|---|---|---|---|
| **0 · Foundations** | 1 to 14 Dec 2026 | Repo, tokens, content pipeline, permission requests out | Xcode project and FastAPI skeleton build in CI; design tokens and 10 primitives with previews and snapshot tests; all 47 prototype lessons extracted to JSON and passing schema validation; Supabase tables with RLS; letter sent to Sandala and Dr. Tarsin; Apple Developer enrolment started |
| **1 · MVP build** | 15 Dec 2026 to 22 Jan 2027 | Every "Must" in §3.1 | All Must features pass the QA plan's P0 and P1 suites; Josh's content approval on all 49 lessons; App Store listing ready |
| **1b · Closed beta** | from 5 Jan 2027 | 30 to 50 testers on TestFlight: new Muslims from 3+ GTA convert programs, plus 5 born-Muslim reviewers | Activation ≥ 50% in beta (definition in §5); no P0 bugs open; 8 moderated usability sessions done |
| **Launch gate** | 22 Jan 2027 | Go / no-go | Permission from Sandala received **or** marketing reworded per Market §6; content approval complete; privacy review complete. If any gate fails, ship beta-only through Ramadan and launch publicly after ʿId al-Fitr |
| **1c · Public launch** | ≈ 29 Jan 2027 | Live on the App Store before Ramadan (expected to begin ≈ 8 Feb 2027) | App Review passed (allow up to a week); featuring nomination submitted (Apple asks for at least two weeks' notice); launch partners announce |
| **2 · Ramadan & depth** | Feb to May 2027 | Make the first Ramadan great; deepen learning | Ramadan mode (suhur/iftar on Today, fasting lessons surfaced, 30-night plan); flashcard review with spaced repetition; check-ins for all 49 lessons; **optional account + sync with Clerk** (Sign in with Apple and email, Supabase RLS keyed on the Clerk user); **lesson finder** with Apple Foundation Models, returning only reviewed lesson and word ids, keyword search on other devices; guides switch fully to the user's school; Circle v1 with partner-vetted mentor requests; French (Canada) |
| **3 · Community & reach** | Jun to Dec 2027 | Make the path social without making it unsafe; reach more people | **Android app** (native Kotlin and Jetpack Compose, same API and content pack); masjid partner dashboard (coordinators see anonymous cohort progress, by consent); Spanish; audio pronunciation for every Arabic phrase (licensed); home-screen widgets; Hajj season content (ʿId al-Adha ≈ 16 May 2027 sits in Phase 2, so keep Stage 6 lesson 6.4 surfaced then) |

### 4.1 Critical path

```
Sandala permission ──────────────────────────────┐
Source check ─▶ Josh approves 49 lessons ───────┼─▶ Launch gate (22 Jan) ─▶ App Review ─▶ Launch (≈29 Jan)
Content extraction ─▶ schema ─▶ lesson renderer ──┘
API host + key ─▶ /prayer-times ─▶ notifications ─▶ Today card
Apple Developer enrolment ─▶ App Store Connect record ─▶ TestFlight beta (5 Jan)
```

The human dependencies (permission, content approval and Apple enrolment) are the long poles, not the engineering. Start them on day one.

---

## 5. Metrics that define success

### 5.1 North Star

**Weekly Practising Learners (WPL):** distinct users in a week who both (a) complete at least one lesson or guide and (b) mark at least one prayer as prayed.

It captures the whole promise: learning that turns into worship. It cannot be gamed by notifications alone.

### 5.2 Activation

**Activated user:** within 72 hours of install, has (1) finished Welcome, (2) opened the wudu guide or prayer walkthrough to the end, and (3) marked at least one prayer.

**Aha moment:** "I prayed a full prayer with Usool beside me." Instrumented as *prayer walkthrough reached step 12* followed by *a prayer marked within 60 minutes*. Detailed in 10 Onboarding & Activation.

### 5.3 Metric tree and launch targets

| Level | Metric | Definition | 90-day target |
|---|---|---|---|
| Acquisition | Install → Welcome complete | % of first opens that finish Welcome | ≥ 80% |
| Activation | Activated in 72 h | As above | ≥ 45% |
| Activation | Time to first prayer marked | Median minutes from first open | ≤ 24 h |
| Engagement | Essentials completion | % of "just took shahadah" users who finish all 12 Essentials within 30 days | ≥ 25% |
| Engagement | Prayers marked per active day | Mean, among users who use the tracker | ≥ 3 |
| Engagement | Check-in completion | % of finished Essential lessons followed by a check-in | ≥ 60% |
| Retention | D7 / D30 | Users who open the app on day 7 / day 30 | ≥ 35% / ≥ 20% |
| Quality | Check-in first-try score | Mean score on first attempt | 2.0 to 2.6 of 3 (too high means questions are too easy) |
| Quality | App Store rating | iOS | ≥ 4.7 |
| Quality | Crash-free sessions | Sentry | ≥ 99.5% |
| Trust | Content issues reported per 1,000 MAU | In-app "Report an issue with this lesson" | < 2, every one triaged in 72 h |
| Community | Circle hand-offs | % of WAU who tap through to a partner org or Friday prayer finder | Track; no target in MVP |

Opt-in analytics only see users who said yes, so every metric is a sample. App Store Connect's own analytics (installs, sessions, retention for users who share with developers) fill in the install and retention lines.

### 5.4 Guardrail metrics (must not get worse)

- Notification opt-out rate < 15% after 30 days (if higher, we are nagging)
- Uninstalls within 24 h of a notification
- Users reporting "this made me feel bad" in feedback (qualitative; read every one)

---

## 6. Monetization

Usool is Sadaqah. **It will never have ads, a paywall, a subscription, in-app purchases or a premium tier.** That is a product decision, not just a pricing one: partners and users trust it because nothing is for sale. There is no StoreKit code in the app.

### 6.1 Running costs to cover (estimate at launch scale, under 10k MAU)

| Item | Approximate cost | Notes |
|---|---|---|
| Apple Developer Program | US$99 / year | Required for TestFlight and the App Store |
| API hosting (one small container) | Low monthly cost on Railway or Fly.io | ADR 014; stateless, scales with requests, which are cached |
| Supabase | Free tier to start; Pro plan when needed | Postgres cache, directory, reports, Storage |
| islamicapi.com | Per the account's plan | Cached server-side so calls scale with locations, not users |
| GitHub Actions macOS minutes | Free allowance, then per minute | iOS builds and tests run on macOS runners, which use minutes faster than Linux |
| PostHog, Sentry | Free tiers | Opt-in analytics, crash reporting |
| Domain, email | ≈ US$30 / year | Also hosts the universal-links file |
| Clerk (Phase 2) | Free tier at this scale | Only once optional sync ships |

Check current pricing for each before budgeting; these change.

### 6.2 How it stays funded (in order of fit)

1. **Founder-funded Sadaqah** (current model, on behalf of the Rehman family).
2. **"Share the reward" donations**, optional and never interruptive: a single line in Settings → About, linking to a **registered charity** that funds the app. Apple only lets approved nonprofits collect donations, so decide the entity first (partner with an existing Canadian registered charity, or register one) and check App Review's current rules before adding the link. No donation prompts during lessons or prayer, and no in-app purchase.
3. **Partner sponsorship.** A masjid or convert-care organisation sponsors a stage ("Stage 3 is sponsored by …, please keep them in your duʿa"), shown in the same respectful style as the Rehman family dedication. No logos in lessons.
4. **Grants** from Muslim charitable foundations focused on convert care and education.
5. **Phase 3 masjid dashboard** offered free to partner masjids; any cost recovery is optional and covers hosting only.

---

## 7. Decision log (keep this updated)

| Date | Decision | Why |
|---|---|---|
| 29 Nov 2026 | Course order follows *Being Muslim* | The audience already trusts it; it prioritises what every Muslim must know (fard ʿayn) |
| 29 Nov 2026 | Step-by-step guides follow the Maliki school, others shown where they differ | Matches the book; four-school transparency is a differentiator |
| 29 Nov 2026 | Opening dedication shows on every launch | Requested by the founder; it is the reason the app exists |
| 29 Nov 2026 | Prayer times from islamicapi.com, via server only | Founder has an account; key must never ship in the app |
| 29 Nov 2026 | Qiblah computed on device | No network needed; prototype already proves the maths |
| 29 Nov 2026 | Free forever, no ads | Sadaqah |
| 29 Nov 2026 | ~~Mobile first with Expo (iOS + Android)~~ | Superseded on 1 Dec 2026 |
| 1 Dec 2026 | **Native iPhone app first: SwiftUI, iOS 26+.** Android in Phase 3 | Founder's chosen stack; native sensors, notifications and accessibility; one platform done well before two. iOS 26 excludes iPhone XS and XR, which is accepted |
| 1 Dec 2026 | **FastAPI + Pydantic backend** replaces Supabase Edge Functions; Supabase keeps Postgres (RLS on every table) and Storage | Founder's chosen stack; typed validation of every upstream response; easy pytest coverage |
| 1 Dec 2026 | **No StoreKit, no subscriptions, no in-app purchases** | Sadaqah; nothing for sale |
| 1 Dec 2026 | **No AI chat at launch**; any on-device AI only routes to reviewed content (Phase 2) | A model can't guarantee religious accuracy; reviewed, source-checked content is the trust model |
| 1 Dec 2026 | **Fonts stay Plus Jakarta Sans + Amiri** | Match the prototype; Amiri covers Quranic Arabic |
| 1 Dec 2026 | **Six Claude Code subagents, test-first** (schema-architect, backend-builder, swiftui-builder, formulas-engineer, test-runner, code-reviewer) | Founder's chosen process; fewer hand-offs than 22 agents |
| 1 Dec 2026 | Accounts stay optional and arrive in Phase 2 via Clerk | Privacy-first: the app is fully usable without an account |
| 1 Dec 2026 | **"Ask a teacher" removed from Circle** (prototype and build) | Founder decision; Circle keeps the mentor section and Near you |
| 1 Dec 2026 | **"Ask a teacher" leftovers dropped** (Josh, H-15): the Circle "Ask a teacher" section, the tour's Circle-stop tip "Ask a teacher about what is allowed. Answers follow your school of law", the finish-stop tip "Not sure about something? Ask a teacher from your circle" and lesson 3.13's "Ask a teacher" button; also the tour's Circle-stop tip "Message or meet up with your mentor" (H-15b), since the MVP has no messaging. Lesson prose that advises asking a teacher (1.1, 3.13, 7.3, 7.4, school footers) stays | The feature was removed; the leftovers promised something the app doesn't do. The lesson 3.13 and tour changes go through the content gate with parity-allowlist entries |
| 1 Dec 2026 | **No separate scholar review** (Josh, H-02). The content gate is now `code-reviewer`'s source check against the pinned sources (09 §6.1) plus Josh's approval; ReviewRecords record Josh as approver. Automated checks (CT-4 byte-exact Quran, CT-6 four schools, CT-8 style) and the rule that no agent or model writes religious text are unchanged | Founder decision. The prototype content was already source-checked (09 §6.2); marketing no longer says "reviewed by scholars" |
| 1 Dec 2026 | **Fonts downloaded** from github.com/google/fonts at `3be84ec` (Josh, H-16): Plus Jakarta Sans variable (upright, italic), Amiri Regular and Bold, OFL licences; in `ios/Usool/Resources/Fonts/` | Needed for G0-18 and every snapshot |
| 1 Dec 2026 | *Conservative reading (H-23):* prototype frames are read from `prototype/<Frame>.dc.html`; `prototype/txt/` is generated by the extractor (G0-27) | The kit names `prototype/project/` and `prototype/txt/`, which don't exist in the repo |
| 1 Dec 2026 | *Conservative reading (H-23):* ReviewRecords carry `status: pending \| approved`. CI always fails a stale hash; `pending` is allowed until the launch gate, where every record must be `approved` | The build has to run before sign-off, and nothing may be marked approved without Josh |
| 1 Dec 2026 | *Conservative reading (H-23):* the 11 UI Kit "week 2" components are built in G1 with the lesson renderer; G2 builds the remaining 48 | The renderer needs them, and 11 UI Kit §5 already schedules them for 15 to 21 Dec |
| 1 Dec 2026 | *Conservative reading (H-17):* packets substitute `frontend-ui-engineering` + `design:accessibility-review` for the `accessibility-engineering` skill | That skill isn't in the installed agent-skills set |
| 1 Dec 2026 | *Conservative reading (H-04):* ISNA in North America, Muslim World League elsewhere, Adhan Swift's recommended high-latitude rule, until Josh decides | PRD §11 Q3, Q4 open |
| 7 Dec 2026 | Josh: when the API's times are a whole hour off the device's, the app shows the device's day (H-36 (a)) | The recordings (H-08) show the API an hour off the wall clock on clock-change days and in Vancouver and Edmonton in winter |
| 7 Dec 2026 | Josh: the device's high-latitude rule is Adhan's twilight angle at every latitude (H-36 (b)); this replaces the 1 Dec conservative reading for the rule, and answers PRD §11 Q4 | Measured on all 129 recorded city-days: it is the rule the API's Fajr and ʿIshaʾ follow, within 1 min |
| 8 Dec 2026 | Josh: the parity test (QA §4.5) is restated (H-36 (c)): the API's whole-hour error is removed before comparing, and ʿAsr city-days where the API is measurably off are listed by name with the gap pinned | Against an independent ephemeris the device's ʿAsr is within about 30 s of the true sun on those days and the API 2 to 6 min from it; the 2 min tolerance itself is unchanged |
| 9 Dec 2026 | Josh: ADR 023 accepted. The prayer-time parity row in CONSTRAINTS.md and QA §2 is reworded to say what the restated test checks, and `g0-complete` moves to that commit | The row stated a rule the project no longer applied; the limit, 2 minutes, does not change |
