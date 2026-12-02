# 12 · Growth & Distribution Strategy

**Product:** Usool · **Owner:** Josh Kapur · **Status:** v2.0 · **Last updated:** 1 Dec 2026
**Reads with:** 01 Market Research (audience, competitors), 02 Roadmap (dates, metrics), 10 Onboarding
**v2.0 change:** Usool launches on iPhone only. Google Play listing, Play featuring and Play install-referrer attribution move to the Android phase (Roadmap Phase 3). Partners whose new Muslims use Android get the website guides until then.

---

## 1. Strategy in one paragraph

New Muslims don't browse the App Store for "Islam apps". They find help at three moments: **the day they take shahadah** (someone at the masjid hands them something), **the first time they try to pray** (they search "how to pray" or "how to make wudu"), and **their first Ramadan** (everyone around them is talking about it). Usool wins by being the thing that gets handed over at the first moment, the best answer at the second, and the calm companion at the third. Paid ads are not part of the plan: the budget is Sadaqah, and the audience is reachable through trust.

**iPhone-only launch, honestly:** some new Muslims, especially students and newcomers, use Android. Until the Android app ships, the Shahadah card's QR lands on a web page that sends iPhones to the App Store and everyone else to the web guides (wudu, how to pray, Friday prayer), with a plain note that an Android app is planned.

---

## 2. Channels, ranked

| # | Channel | Why it fits | Effort | Expected share of installs, year 1 |
|---|---|---|---|---|
| 1 | **Convert-care partnerships** (masjids, ISNA Canada, Embrace, Ta'leef, Yaqeen, university MSAs) | They meet every new Muslim at the moment of shahadah, and already give out *Being Muslim* | High, relationship work | 35 to 45% |
| 2 | **App Store search (ASO)** | High-intent long-tail searches nobody owns | Medium | 20 to 30% |
| 3 | **Word of mouth from born Muslims** ("I have a friend who just took shahadah") | The secondary persona; one share reaches exactly the right person | Low once built | 15 to 20% |
| 4 | **Short-form video and web search** (how-to clips, an SEO site with the same guides) | People search Google and YouTube first, not the store | Medium | 10 to 15% |
| 5 | **App Store featuring** (Apple editorial) | Ramadan collections are a recurring editorial theme for Muslim apps | Low effort, low control | Spiky, 5 to 15% |
| 6 | **Muslim media and podcasts** (Canadian and US) | Credibility and partner discovery | Low | 5% |

---

## 3. Channel playbooks

### 3.1 Convert-care partnerships (the main engine)

**Offer to partners:** "A free, ad-free app that teaches your new Muslims in the order of the book you already give them, and sends them back to you for Friday prayer and mentoring."

**What partners get**
- A printed **Shahadah card** (A6, two-sided): front says "Welcome to Islam. Your next step: wudu and your first prayer." with a QR code; back lists the partner's Friday prayer time and new-Muslim circle. The QR uses a partner-specific link (`usool.app/p/{partner}`) so we can count installs per partner without tracking individuals.
- Their masjid listed in Circle → Near you, with their own wording.
- A one-page "How mentors can use Usool" guide: which lesson to discuss each week of the first month (Essentials track order).
- Phase 3: the anonymous cohort dashboard.

**Pipeline (first 90 days)**

| Week | Action | Target |
|---|---|---|
| Dec wk 1 | Shortlist 15 GTA masjids and orgs with a convert program; ISNA Canada first because it already ships "Being Muslim boxes" | 15 names, 1 warm intro each |
| Dec wk 2 to 3 | 20-minute demo calls (show the prayer walkthrough and the four-schools pages; those sell it) | 8 calls |
| Jan wk 1 | 3 to 5 partners join the closed beta (TestFlight public link per partner) and recruit testers with iPhones | 30 to 50 beta users |
| Jan wk 3 | Print Shahadah cards for launch partners | 500 cards |
| Launch | Partners announce at Jumuʿah and on their channels | 5 partner announcements |
| Feb to Mar | Ramadan: iftar for new Muslims at partner masjids, with a 5-minute "Usool for your first Ramadan" moment | 3 events |
| Q2 | Expand to Ottawa, Montreal (French), Calgary; then US via Embrace and Ta'leef | 15 partners |

**Guardrail:** Usool never asks partners for member data, and partners never see individual progress.

### 3.2 App Store Optimization

**Positioning on the store:** the app for *learning* Islam as a beginner, not another prayer-times app. Every element repeats "step by step" and "for new Muslims".

**App Store metadata (launch)**

| Field | Limit | Copy |
|---|---|---|
| Name | 30 | Usool: New Muslim Guide |
| Subtitle | 30 | Learn to pray, step by step |
| Keywords | 100 | revert,convert,shahada,wudu,how to pray,salah,learn islam,beginner,muslim,quran,qibla,ramadan |
| Promotional text | 170 | Your first prayer, word by word. A calm, ad-free path through the basics of Islam, built as Sadaqah. |

(Check the live character counts in App Store Connect before submitting; don't repeat words already in the name or subtitle in the keyword field.) The metadata lives in `ios/fastlane/metadata/` so it's versioned and reviewed like code.

**Full description**

> You've taken the biggest step already. Usool walks you through the rest, one step at a time.
>
> Learn in the right order. Seven stages and 49 short lessons cover what Muslims believe, how to worship, the inner life, the Prophet ﷺ and the Quran, the Muslim year, and everyday life. If you've just taken your shahadah, "Essentials first" shows you what to learn in your first weeks.
>
> Pray with confidence. A step-by-step guide to wudu, and a walkthrough of the prayer with every word in Arabic, transliteration and English. Today's prayer times for where you are, and a qiblah compass that points you to the Kaʿbah.
>
> Understand why Muslims pray differently. Guides follow the Maliki school, and wherever the four Sunni schools (Hanafi, Maliki, Shafiʿi, Hanbali) differ, you see all four, checked against scholars of each school.
>
> Learn the words you'll hear. 58 Arabic terms and all 99 Names of God, with how to say them and what they mean.
>
> Never alone. Find Friday prayer and new-Muslim circles near you.
>
> Free, with no ads, no purchases and no account needed. Your progress stays on your phone. Usool is built as Sadaqah on behalf of the Rehman family. Please keep them in your duʿa.

**Screenshots (6.9" and 6.5" iPhone)**, each with one short headline on the canvas colour #FAF8F3, captured from the app with fastlane snapshot so they stay current:

1. "Your first prayer, word by word" (How to pray, step 2 with al-Fatihah)
2. "Wudu in nine steps" (Wudu guide with Essential and Recommended tags)
3. "A clear path, in the right order" (The Path with Essentials first on)
4. "Today's prayers, where you are" (Prayer tab with the next prayer outlined in gold)
5. "Find the qiblah" (compass aligned, green ring)
6. "All four schools, side by side" (Schools compared)
7. "Built as Sadaqah" (Opening screen, black and gold)

**App preview video (15 to 30 s):** Opening → Today → tap Continue → Wudu step 5 → How to pray step 1 → Qiblah aligns → back to Today with Fajr ticked.

**Localised listings:** English (Canada, US, UK, Australia) at launch; French (Canada) in Phase 2.

**Ratings:** ask with `requestReview` only after a positive moment (a check-in finished with 3 of 3, or the 5th prayer marked in a day), never in the first session, never during a prayer flow. iOS limits how often the prompt appears; never build a custom pre-prompt that filters unhappy users.

### 3.3 Word of mouth

- **"Share Usool with a new Muslim"** in Settings and at the end of the tour: opens the share sheet (`ShareLink`) with a short message and the App Store link. No referral rewards (rewards would make it feel like a scheme).
- **Shareable guide cards (Phase 2):** from the Wudu guide and the Prayer walkthrough, "Share this guide" creates a clean image (one step per image, with "Usool" small at the bottom) using `ImageRenderer`. These travel on WhatsApp, which is how many communities share. Deferred from the MVP so the first release stays focused; the web guides cover the same need at launch.
- **Born-Muslim landing message:** the website hero says "Know someone who just took their shahadah? Send them this."

### 3.4 Short-form video and the web

The app's content is already the best script library we'll ever have.

- **Website (usool.app or similar):** one page per guide (wudu, how to pray, ghusl, Friday prayer) rendered from the same content pack as the app, with "Get the app" buttons. Each page targets one search ("how to make wudu step by step", "how to pray for beginners", "what to say in prayer"). These pages carry the same source-checked, approved text, so they build trust and search ranking at once, and they serve Android users until the Android app ships. The site also hosts the universal-links file (`apple-app-site-association`).
- **Video series, 30 to 60 s each, vertical:** "Wudu in 60 seconds", "What you say in each position of the prayer", "Why Muslims pray with hands at their sides or folded" (the four-schools hook performs because people argue about it), "Your first Jumuʿah: what happens". Filmed by convert presenters where possible; convert-led programs are consistently described as the most credible.
- **Posting rhythm:** 3 a week from January, aimed at Ramadan.
- **No faces of minors, no filming inside prayer halls during prayer** without the masjid's permission.

### 3.5 App Store featuring

- Submit a **Featuring Nomination** in App Store Connect for the app launch. Apple asks for at least two weeks' notice and recommends up to three months for wider consideration. For a ≈29 Jan 2027 launch, submit **by 15 Jan 2027 at the latest**, ideally the week the build is approved for TestFlight.
- Submit a second nomination for **Ramadan** as "New Content" (Ramadan mode in Phase 2), with an **In-App Event** "Your first Ramadan" attached.
- Craft signals Apple editors look for: native SwiftUI built for iOS 26, full accessibility (Dynamic Type to the largest sizes, VoiceOver), clean design, localisation, no ads, no purchases, and a privacy label as close to "Data Not Collected" as we can honestly get (analytics off by default; crash data is the likely remaining declaration).
- "Your story" field: built as Sadaqah, for new Muslims, by a Toronto product manager, source-checked against published rulings of all four schools. That story is distinctive.
- **Later (Android phase):** Google Play promotional content for Ramadan and ʿId, Play store listing experiments, and Play editorial programmes.

### 3.6 Media and podcasts

Pitch the story, not the features: "A Toronto product manager built an app as Sadaqah for a family, to fix the loneliest part of becoming Muslim." Targets: Canadian Muslim outlets and community newsletters, The Muslim Vibe (which has polled converts on their challenges), MuslimMatters, Yaqeen's convert resources team, convert-hosted podcasts. Offer the four-schools comparison pages as a resource they can link to.

---

## 4. Seasonal calendar (year 1)

Dates are approximate; Islamic months depend on the moon.

| When | Moment | Play |
|---|---|---|
| Dec 2026 | Partner outreach | Demo calls, beta recruitment |
| 5 Jan 2027 | Closed beta (TestFlight) | Partners recruit 30 to 50 testers with iPhones |
| by 15 Jan | Apple featuring nomination | Launch nomination |
| ≈ 29 Jan | **Public launch** | Partner announcements at Jumuʿah, website live, first 6 videos |
| ≈ 8 Feb to 9 Mar | **Ramadan 1448** | Ramadan mode; "Your first Ramadan" event; nightly short video; partner iftars for new Muslims (Embrace notes Ramadan can be one of the loneliest times of year for converts) |
| ≈ 9 to 10 Mar | **ʿId al-Fitr** | "Your first ʿId: what happens" lesson surfaced on Today |
| ≈ 16 May | **ʿId al-Adha** | Surface lesson 6.4; Hajj and ʿumrah lesson |
| ≈ 6 Jun | Islamic New Year 1449 | "One year with Usool" for early users; Phase 3 announcements (including Android) |
| Sep | University term starts | MSA partnerships (converts are often students) |
| Every Friday | Jumuʿah | Today shows the Friday lesson for anyone who hasn't done it; no extra notification |

---

## 5. Funnel and targets

| Stage | Metric | Year-1 target |
|---|---|---|
| Reach | Partner orgs live | 15 |
| Reach | Shahadah cards distributed | 2,000 |
| Store | Product page conversion (views → installs) | ≥ 35% |
| Install | Installs (iPhone) | 10,000 |
| Activate | Activated in 72 h (Roadmap §5.2) | ≥ 45% |
| Retain | D30 | ≥ 20% |
| Spread | Shares from "Share Usool with a new Muslim" per 100 WAU | ≥ 3 |

Attribution without tracking people: partner QR codes and website links use **App Store campaign tokens** (`ct=` on the App Store link) only, read in App Store Connect. No device fingerprinting, no third-party attribution SDKs, no App Tracking Transparency prompt.

---

## 6. What we won't do

- No paid social ads targeting "people interested in Islam" (sensitive targeting, and it can feel predatory).
- No streaks with loss, no "you broke your chain" notifications.
- No sharing of anyone's conversion without their explicit consent; testimonials only with written permission and first name only.
- No influencer deals that require scripted endorsements.
- No dawah framing aimed at non-Muslims in store copy. Usool is for people who have already chosen.
- No in-app purchases or "support us" upsells inside lessons or prayer.

---

## 7. Experiments backlog

| Hypothesis | Test | Success signal |
|---|---|---|
| A Shahadah card with "Your next step: wudu" beats a generic "Download Usool" | Two card designs at two masjids | QR scans per card handed out |
| Screenshot 1 = prayer walkthrough beats Path | App Store Product Page Optimization (up to three treatments) | Install conversion |
| Ending the tour with "Share Usool with a new Muslim" lifts shares without hurting activation | `/config` flag, 50/50 on-device bucket | Shares up, activation flat |
| Ramadan mode surfaced from 3 days before Ramadan beats on day 1 | Flag by cohort | Fasting lesson opens |
| Videos presented by converts outperform born-Muslim presenters | Alternate presenters | Watch-through and link taps |
