# 10 · Onboarding & Activation Plan

**Product:** Usool · **Status:** v2.0 · **Last updated:** 1 Dec 2026
**Reads with:** 02 Roadmap §5 (metrics), 04 PRD (screens 00, 01, Tour, 02), 09 Content Spec (copy)
**v2.0 change:** iPhone only (SwiftUI). The flow is unchanged; permission rows now follow iOS behaviour (no separate motion permission for the compass, a Face ID prompt for the optional notes lock), and analytics use the PostHog iOS SDK, opted out until the user says yes.

---

## 1. The goal

**Aha moment:** *"I prayed a full prayer, correctly, with Usool beside me."*

Everything in the first session points at that, by the shortest honest route. A new Muslim's biggest fear in week one is "Am I doing this right?" The first fun experience is the relief of finding out that they can.

**Activation definition (instrumented):** within 72 hours of first open the user has
1. finished Welcome (`welcome_completed`),
2. reached the last step of the Wudu guide **or** the prayer walkthrough (`guide_completed`), and
3. marked at least one prayer as prayed (`prayer_marked`).

**Aha event (instrumented):** `prayer_walkthrough_step_12_reached` followed by `prayer_marked` within 60 minutes.

Targets: 80% finish Welcome, 45% activated in 72 h, median time to first prayer marked ≤ 24 h.

---

## 2. First-run flow

```
00 Opening (≈2 s, auto) ──▶ 01 Welcome 1/3 Starting point
                              ──▶ 01 Welcome 2/3 School of law  (What's this? → 1.4)
                              ──▶ 01 Welcome 3/3 Intention
                              ──▶ "Begin the path"
                              ──▶ Quick tour (8 stops, profile from 1/3, skippable)
                              ──▶ 02 Today  (first-run state)
                                    ├─ Next prayer card asks for location (in context)
                                    └─ Continue card = first Essential lesson for the profile
```

**Time budget:** Opening 2 s · Welcome under 60 s · Tour under 90 s (or 1 tap to skip) · Today within 3 minutes of install.

### 2.1 Screen-by-screen

| Step | What the user sees | Decision / input | Why it's here | Fallback |
|---|---|---|---|---|
| **00 Opening** | Bismillah in gold, Usool logo, "This app is built as a form of Sadaqah on behalf of the Rehman family, please keep them in your dua.", صَدَقَةٌ جَارِيَةٌ, green loading bar | None. Auto-advances when the first data load finishes or after 2 s, whichever is later, max 3 s. Tap anywhere continues | The reason the app exists; sets a sincere, unhurried tone | Reduce Motion: static bar. No network: advances after 2 s |
| **01 Welcome · 1** | "Welcome. We'll take this one step at a time." + "Where are you starting from?" with three options | Required (defaults to "I just took my shahadah") | Personalises the tour, the Continue card and the Essentials filter | n/a |
| **01 Welcome · 2** | "Which school of law do you follow?" Hanafi · Maliki · Shafiʿi · Hanbali · Not sure yet, with the note for the choice | Required (defaults to "Not sure yet") | Rulings and ʿAsr time follow it | "What's this?" opens 1.4 as a sheet and returns here |
| **01 Welcome · 3** | "Before you begin, set your intention…" with a text field | Optional | The intention hadith is the right first act; it's private | Empty is fine. Stored on the device only, shown back on the 30-day moment |
| **Quick tour** | 8 stops: intro, Today, Path, Prayer, Words, Heart, Circle, finish; copy varies by profile | Next / Back / Skip / tap a tab | Shows where everything lives; ends with "Your first three lessons" | Skip goes straight to Today; replay from "?" |
| **02 Today (first run)** | Next prayer card (asks for location), Continue card set to the profile's first lesson | Location permission, in context | Prayer times need location; asking here explains why | "Choose a city instead" opens the place picker. If neither, show a neutral card: "Add your location to see today's prayer times." |

### 2.2 Permissions, in context (never on launch)

| Permission | When it is asked | Pre-prompt copy | If declined |
|---|---|---|---|
| **Location (When In Use)** | First tap on "Show prayer times for where you are" on Today | "Usool uses your location to work out today's prayer times and the direction of the qiblah. It stays on your phone; we only send a rounded area (about 1 km) to look up prayer times." | City search; never ask again automatically. If the user later wants it, Settings links to the system Settings page |
| **Notifications** | After the user marks their first prayer **or** finishes the Wudu guide, whichever comes first | "Would you like a gentle reminder when each prayer time begins? You can choose which prayers in Settings." | No reminders; a quiet row in Settings to turn them on |
| **Compass** | No system permission on iOS. First tap on "Turn on compass" in the qiblah screen shows the tip only | "Your phone's compass shows which way to turn. Hold it flat and away from metal." | If location is off, the dial uses magnetic north and says so; the manual dial is always there ("No compass here? Turn the dial to try it") |
| **Face ID** (only if the user turns on the notes lock) | When the user switches on "Lock my notes with Face ID" in Settings | The system prompt uses the purpose string in Content Spec §7.5 | The lock stays off; notes stay visible as before |

---

## 3. The three activation paths

Each starting point gets its own "first three lessons" (already defined in the prototype's tour profiles) and its own Continue card.

### 3.1 "I just took my shahadah" (primary)

| Order | Lesson | Why first | Where the aha can happen |
|---|---|---|---|
| 1 | **Wudu: the ritual washing** (3.3) | You need wudu to pray | Finishing step 9 and reading the dua after wudu |
| 2 | **How to pray, step by step** (3.5) | The book's most important task | Reaching step 12, then praying |
| 3 | **Short surahs for your prayer** (5.7) | Al-Fatihah and al-Ikhlas are enough to pray | First surah learned |

Continue card on Today: *Continue · Stage 3 Worship · Wudu: the ritual washing · Essential*. Path opens with **Essentials first** switched on.

**The "pray now" bridge (NEW, small):** at the end of the prayer walkthrough, if a prayer time is currently in progress, show:
> "It's ʿAsr time now. Ready to pray it? Keep this guide open on the floor beside you, or switch on Large steps."

with two buttons: **Pray with the guide** (opens Large-steps mode: one step per screen, big type, tap anywhere to advance, screen stays awake) and **Later**. After the user finishes, they land back on Today and the prayer is offered to mark.

### 3.2 "I've been Muslim a few months"

| Order | Lesson | Why |
|---|---|---|
| 1 | The oneness of God (2.2) | Fills the most common belief gap |
| 2 | The five rulings (3.1) | Explains required vs recommended, which settles a lot of anxiety |
| 3 | Check your prayer: full reference (3.6) | Lets them correct their prayer without starting from zero |

Aha: finding one thing to fix in their prayer. The reference page's four-school section is often where it happens ("Oh, that's why people do it differently").

### 3.3 "I want to rebuild my basics"

| Order | Lesson | Why |
|---|---|---|
| 1 | The three dimensions of Islam (1.3) | The map of the whole religion |
| 2 | The four schools of law (1.4) | Ends the confusion that often drove them away |
| 3 | The testimony of faith (2.1) | Re-grounds belief |

Aha: finishing Stage 1 with the check-in. For this group, the feeling of a clear structure is the payoff.

---

## 4. Moments of delight (quiet, never gamified)

| Moment | What happens | Design note |
|---|---|---|
| Qiblah aligns | Ring turns green, a light success haptic, "You're facing the qiblah" | Already in prototype |
| First prayer marked | The gold tick fills and the card says "May God accept it from you." under the row, for that day only | No confetti. Reduce Motion: no animation |
| First lesson finished | Check-in result: "Alhamdulillah. Knowledge brings you closer to God when you act on it." | Prototype copy |
| Dhikr counter reaches 10/10 | Counter shows a small gold check for 2 s, then resets the next day | No streaks |
| Essentials complete | A one-time full-screen card: "You've learned the essentials. Everything else can be learned at your own pace." with the user's intention from Welcome shown back to them (after Face ID if the notes lock is on) | The emotional peak of the first month |
| First Friday | On the user's first Friday, Today shows the Friday prayer lesson at the top | Context, not a notification |

---

## 5. The first 30 days

### 5.1 Suggested pacing (shown as a gentle plan, never as deadlines)

For "just took my shahadah":

| Days | Focus | Lessons |
|---|---|---|
| 1 to 2 | Purity and the prayer | 3.3 Wudu, 3.5 How to pray, 5.7 Short surahs |
| 3 to 5 | The five prayers | 3.7 The five daily prayers, 3.2 Cleanliness and purity, 3.4 Ghusl |
| 6 to 10 | Belief | 1.3 The three dimensions, 2.1 Testimony of faith, 2.2 Oneness of God |
| First Friday | Jumuʿah | 6.2 The Friday prayer |
| 11 to 20 | Daily life | 7.2 Halal food and drink, 7.5 Everyday etiquette |
| 21 to 30 | Your own pace | Anything in the Path; Heart check-ins |

The Path's "Essentials first" view shows these 12 lessons. The app never says "you're behind".

### 5.2 Notifications (opt-in only, local)

| Type | Default | Copy example | Limit |
|---|---|---|---|
| Prayer time begins | On for all five once opted in; each toggle in Settings | "ʿAsr has begun · 2:24 PM" | One per prayer; none during the user's chosen quiet hours |
| Learning nudge | **Off by default**; offered after Essentials lesson 3 | "Your next lesson is about 6 minutes: The five daily prayers." | Max 2 per week, never on the same hour as a prayer notification |
| Friday reminder | Offered on first Friday | "It's Jumuʿah. The Friday prayer starts after the call at midday." | Weekly |
| Ramadan | Phase 2 | Suhur and iftar times | Daily in Ramadan only |

All notifications count toward iOS's 64 pending local notifications; prayer reminders use 60, so a learning nudge or Friday reminder replaces the furthest-out prayer reminder rather than going over the limit.

**Never:** "You missed a prayer", "Don't lose your streak", "We miss you". If a user hasn't opened the app in 14 days, send nothing extra. Their prayer notifications are their own choice.

### 5.3 Returning after a break

If the last open was more than 7 days ago, Today shows one line above the Continue card:
> "Welcome back. Pick up where you left off, or start the day with the prayer."

No summary of what they missed.

---

## 6. Instrumentation

All analytics are **opt-in** (asked once, in Settings and on the tour's finish stop: "Help improve Usool by sharing anonymous usage. No personal details, no location."). The PostHog iOS SDK starts opted out, is never given an identity, captures no IP and creates no person profiles; nothing is sent unless the user says yes. Activation is measured only from opted-in users, with App Store Connect analytics for installs and retention.

| Event | Properties (no personal data) |
|---|---|
| `app_opened` | `is_first_open`, `app_version` |
| `opening_shown` | `duration_ms` |
| `welcome_step_completed` | `step` (1 to 3), `start_point` (new / months / refresh), `school` (5 values), `intention_written` (bool) |
| `tour_step_viewed` | `step` (1 to 8), `profile` |
| `tour_skipped` / `tour_completed` | `at_step` |
| `permission_prompted` / `permission_result` | `type` (location / notifications / face_id), `granted` |
| `lesson_opened` / `lesson_completed` | `lesson_id`, `is_essential`, `source` (today / path / tour / link) |
| `checkin_completed` | `lesson_id`, `score`, `attempt` |
| `guide_step_reached` | `guide` (wudu / prayer), `step` |
| `guide_completed` | `guide` |
| `pray_now_bridge_shown` / `pray_now_accepted` | `prayer` |
| `prayer_marked` | `prayer` (fajr…isha), `minutes_after_start` (bucketed) |
| `qiblah_aligned` | `source` (sensor / manual) |
| `dhikr_completed` | `kind` |
| `heart_state_selected` | `state` (4 values) |
| `circle_handoff` | `target_type` (masjid / circle) |

Events are a Swift enum with typed associated values, so a free-text property can't be sent by accident. Funnel dashboard in PostHog: Opening → Welcome 1 → 2 → 3 → Tour → Today → Location granted → Guide completed → Prayer marked.

---

## 7. Experiments

| # | Hypothesis | Variant | Primary metric | Guardrail |
|---|---|---|---|---|
| A1 | Asking location on Welcome step 3 instead of on Today raises activation | Location step in Welcome | Activated in 72 h | Welcome completion |
| A2 | The "pray now" bridge raises the aha rate | On vs off | Aha event rate | Notification opt-out |
| A3 | Skipping the tour by default (offering it on Today) speeds activation without hurting understanding | Tour offered as a card | Time to first guide completed | D7 retention |
| A4 | Defaulting school to the user's masjid (from a partner link) beats "Not sure yet" | Partner-linked default | Check-in score on 3.2 / 3.4 | Reports of confusion |

Run one at a time; each needs about 400 opted-in new users per arm for a 10-point activation difference to be visible, so most will run after launch. Variants are assigned on the device (a random bucket stored locally) and served through `/config`, so no identity is needed.

---

## 8. Research before launch

- **8 moderated sessions** with new Muslims on iPhones running iOS 26 (at least 4 within 3 months of shahadah, at least 4 women, at least 2 who don't read English as a first language). Script: install from TestFlight → first prayer walkthrough → find the qiblah → find out why someone at their masjid folds their hands differently.
- **3 sessions with convert-care coordinators**: can they tell a mentee "do lessons 1 to 3 this week" and understand the app well enough to support them?
- Success: every participant reaches the end of the prayer walkthrough unaided; no participant says they felt judged or rushed.
