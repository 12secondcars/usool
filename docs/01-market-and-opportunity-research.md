# 01 · Market & Opportunity Research

**Product:** Usool (roots), a structured path through the basics of Islam for new Muslims
**Built as:** Sadaqah on behalf of the Rehman family
**Prototype:** Claude Design canvas "Usool: A Structured Path for New Muslims" (64 frames, snapshot 29 Nov 2026)
**Owner:** Josh Kapur · **Status:** v1.1 · **Last updated:** 1 Dec 2026
**v1.1 change:** research unchanged. Risks (§6) and open questions (§8) updated for the iPhone-first launch and the FastAPI backend.

---

## 1. The short version

New Muslims are a real, steady and badly served group. Roughly a quarter of Muslims in the United States are converts, the first two years after taking shahadah are when many of them drift away, and the reasons given again and again are isolation and the lack of someone to learn from. The app stores are full of Muslim apps, but almost all of them are built for people who already know how to pray. The handful aimed at converts are thin, unfinished, or have little or no traction.

Usool's edge is not any single feature. It is the combination of four things nobody else has put together:

1. **A real curriculum, not a content feed.** The course follows the order of Asad Tarsin's *Being Muslim: A Practical Guide*, a book already handed to new Muslims by masjids and convert programs, turned into 7 stages and 49 lessons with an "Essentials first" track.
2. **Practice tools wired into the lessons.** The wudu guide, prayer walkthrough, prayer times, qiblah compass and zakah calculator are part of the course, so a new Muslim learns a thing and does it on the same screen.
3. **Honest about the four schools.** Guides follow the Maliki school (as the book does) and show the Hanafi, Shafiʿi and Hanbali rulings everywhere they differ, with content checked against scholars of each school.
4. **Free, calm and trustworthy by design.** No ads, no paywall, no streak guilt. It is Sadaqah, and it says so on the first screen.

---

## 2. Is the problem real?

### 2.1 The people

| Signal | What it tells us | Source |
|---|---|---|
| 23% of US Muslim adults are converts; 77% say they have always been Muslim | Converts are not a niche inside the community; they are about one in four | Pew Research Center, 2017 survey (published 2018) |
| Two-thirds of US converts came from Protestant churches, 10% from Catholicism, 15% from no religion | Most arrive with a Christian frame of reference, so lessons must explain terms like "prophet", "scripture" and "Sabbath" against what they already know (the prototype already does this, e.g. Friday vs the Sabbath) | Pew Research Center |
| Converts pray five times a day less often than those raised Muslim (37% vs 50%) | The gap is in practice, not belief. Prayer is the activation event to design for | Pew Research Center, 2011 |
| Canada's Muslim population more than doubled in 20 years, from 2.0% (579,640) in 2001 to 4.9% (1,775,715) in 2021; Ontario has the largest share at 6.7% | Home market for the founder; a dense GTA community to recruit testers, mentors and partner masjids from | Statistics Canada, 2021 Census |
| Ta'leef Collective estimates over 20,000 Americans convert each year, and many leave within the first two years | The first two years are the retention window the product has to cover | ISPU, citing Ta'leef Collective |

### 2.2 The pain

Every serious study of converts lands on the same three problems:

1. **Isolation.** Cambridge's Centre of Islamic Studies found converts living in a "liminal space", cut off from family and friends and only loosely connected to heritage Muslim communities. Its central recommendation was ongoing personal support, especially in the early stages after conversion.
2. **No structured path.** Converts are handed pamphlets, lectures and YouTube links with no order to them. They do not know what they must learn first (the book's answer: purification and prayer) versus what can wait.
3. **Fear of doing it wrong.** New Muslims hear contradictory rulings online, often without being told that the four schools differ legitimately. That reads as "Islam is confusing" or "I am failing".

A UK report for the Aziz Foundation adds a fourth: cultural friction with heritage communities can push some converts to reject their new faith entirely, which is why the app's tone (warm, unhurried, "keep your old friends too") matters as much as its content.

### 2.3 The job to be done

> "I've just become Muslim. Show me, in the right order, what I actually need to know and do, help me do it correctly today, and don't make me feel stupid or alone while I learn."

---

## 3. What's out there

### 3.1 Landscape map

| Category | Examples | What they do well | Why they don't solve this |
|---|---|---|---|
| **Daily utility giants** | Muslim Pro (Bitsmedia) | Prayer times, Quran, qiblah, Hijri calendar at massive scale: 170 million downloads in 190+ countries; estimated 11M monthly actives and $1M+ monthly revenue (AppGoblin estimate) | Assumes you already know how to pray. Ad-supported (estimated 74% of revenue from ads). Learning is an add-on ("Academy"), not the spine |
| **Premium prayer utilities** | Pillars | No ads, privacy-first, madhhab-aware ʿAsr, prayer tracker with a pause button for menstruation | Excellent tool, but a tool. No course. Premium is $49.99 a year (US App Store) |
| **Scholar-led course platforms** | Bayyinah TV, SeekersGuidance, IslamicCourses.com | Deep, credible teaching | Long-form video for people already committed. Subscription paywalls (Bayyinah: $10.99 a month). Not mobile-first for a nervous beginner |
| **Apps aimed at converts** | Reverts Guide, New Muslims eLearning, New Muslims' App (Kuwait), Sabeeli Academy, Islam Beginner & Kids Guide | Right audience | Little traction (Reverts Guide: 1 rating, 1.0 stars); reviews mention bugs and unanswered help chat; often a reformatted website or dawah material aimed at non-Muslims. None teach the prayer word by word or connect lessons to practice tools |
| **Habit / reflection apps** | Niyyah, various Quran apps | Gentle daily habit loops | General audience, not a beginner's syllabus |
| **Offline convert care** | Ta'leef Collective, ICNA's Embrace, Yaqeen convert resources, ISNA Canada convert care, masjid mentorship programs | Human support, mentors, community | Local, volunteer-run, inconsistent. They need a curriculum and tracking tool; they are partners, not competitors |

### 3.2 Analog from another faith

Hallow (Catholic prayer app) shows faith apps can be large, well-loved and seasonal. It averaged about 280K downloads a month through 2025, then did 1.2M in the first 22 days of February 2026 around Lent, and has posted roughly $10M net revenue months after the Lent spike (Appfigures estimates). Two lessons transfer directly:

- **Seasonal moments are the growth engine.** For Usool, that is Ramadan, the first Friday after shahadah, and the two ʿIds.
- **A time-boxed commitment converts.** Hallow's Pray40 is a 40-day challenge. Usool's equivalent is the "first 30 days" Essentials track the prototype already defines.

The lesson that does *not* transfer: Hallow monetises through subscriptions. Usool is Sadaqah and should not (see Roadmap §6).

### 3.3 Gap analysis

| Need | Muslim Pro | Pillars | Course platforms | Convert apps | **Usool** |
|---|---|---|---|---|---|
| Ordered beginner syllabus | No | No | Partial | Partial | **Yes: 7 stages, 49 lessons, Essentials track** |
| Prayer taught word by word (Arabic, transliteration, English) | Partial | No | Video | Rare | **Yes: 12-step 2-unit walkthrough** |
| Lessons wired to live tools (times, qiblah, nisab) | Tools only | Tools only | No | No | **Yes** |
| All four schools shown where they differ | No | ʿAsr only | Usually one school | Usually one | **Yes, with two comparison pages** |
| No ads | No | Yes | Yes | Varies | **Yes** |
| Free | Freemium | Freemium | Paid | Free | **Free (Sadaqah)** |
| Path to a human (mentor, teacher, local circle) | Community feed | No | Q&A for members | Chat (reported unanswered) | **Circle tab (Phase 2 real matching)** |
| Personalised start ("just took shahadah" vs "rebuilding") | No | No | No | No | **Yes: three tour profiles** |

---

## 4. Our actual edge (and what isn't one)

**Real edges**

1. **Curriculum credibility.** *Being Muslim* is already in the hands of the audience: ISNA Canada puts "Being Muslim boxes" in its Convert Care packages, WhyIslam lists it among its top books for new Muslims, and its author has spent years designing programs for new and returning Muslims. Building the app as its companion borrows that trust. **This is also the biggest risk: see §6.**
2. **Learn, then do, on the same screen.** Wudu lesson becomes wudu guide; prayer lesson becomes prayer walkthrough; zakah lesson includes the live nisab and a calculator. Nobody else closes that loop.
3. **Four-school transparency.** It answers the "why do people pray differently?" anxiety at its root, and each difference was checked against scholars of that school (SeekersGuidance, IslamQA.org school sections, Dar al-Iftaʾ, Jordan's Iftaa Department, IslamWeb).
4. **Tone.** "There's no penalty for getting it wrong." "Steady beats fast." "Islam doesn't replace who you are." This is a design asset that is hard to copy because it comes from caring about the person.
5. **Sadaqah positioning.** No growth-hacking incentive to add ads or paywalls, which also makes partners (masjids, convert programs) comfortable recommending it.

**Not an edge (don't over-invest here)**

- Prayer-time accuracy and the qiblah compass. Table stakes; Muslim Pro and Pillars are excellent. Ours must be correct, not novel.
- Quran reading and recitation. Users already have Quran apps. Teach the short surahs needed for prayer, then link out.
- Community feeds. Moderation-heavy, risky for vulnerable new Muslims, and not what the research asks for (it asks for *personal* support).
- AI chat. Answers about worship have to be right and attributed to a school; a chatbot can't promise that, and the research asks for human support, not a bot.

---

## 5. Target users

| Persona | From Welcome screen | What they need first | Activation moment |
|---|---|---|---|
| **Amira, 26, took shahadah last week** at a Toronto masjid after two years of reading. Raised Catholic. Lives with non-Muslim parents. | "I just took my shahadah" | Wudu, then the prayer, then short surahs. Reassurance she isn't behind | Completes wudu guide and prays her first Fajr with the walkthrough |
| **Daniel, 34, Muslim for five months.** Prays most days by copying others; not sure he's doing it right. | "I've been Muslim a few months" | Fill gaps in belief and check his prayer against the reference | Finds and fixes one thing in his prayer via the Prayer reference |
| **Sana, 41, born Muslim, rebuilding.** Drifted in her twenties, wants to start again properly. | "I want to rebuild my basics" | Every stage in order, without condescension | Finishes Stage 1 and the four schools lesson |
| **Secondary: the friend.** Born Muslim who wants something to give a revert friend. | n/a | A trustworthy link to share | Shares the app from the store page |
| **Secondary: the convert-care coordinator** at a masjid. | n/a | A curriculum their mentors can follow | Recommends the app in their new-Muslim packet |

---

## 6. Risks and how we handle them

| Risk | Severity | Mitigation |
|---|---|---|
| **Copyright / permission.** The course follows *Being Muslim* closely (structure, order, and some framing). Publisher: Sandala. | **High** | Before public launch, write to Sandala and Dr. Tarsin to request permission or a formal partnership. All lesson text must be original wording; never reproduce passages. If permission is refused, keep the topic order (topics are not copyrightable) but remove the book's name from marketing and rewrite any closely mirrored framing. Track in the Roadmap as a launch gate |
| **Religious accuracy.** A wrong ruling or a misvowelled verse in a beginner app is a serious harm | High | Source check against pinned sources by `code-reviewer` and Josh's approval for every lesson (Content Spec §6); no separate scholar review (decision log, 1 Dec 2026). Quran Arabic only from the Uthmani text of quranenc.com. Content is versioned and every block carries its sources. No AI-generated religious text |
| **Madhhab bias.** Defaulting to Maliki could feel strange to most North American converts, who are likely to meet Hanafi or Shafiʿi masjids | Medium | Welcome asks the school; lessons point to the user's school ruling; Hanafi ʿAsr time is computed separately. Phase 2: let the step-by-step guides switch fully to the user's school |
| **Safeguarding in Circle.** Mentor matching exposes vulnerable people to strangers. Convert-care programs warn that a mentor should be a friend and guide, never a prospective spouse | High | Phase 1 ships Circle as a directory of vetted organisations only. Phase 2 mentor matching only through partner masjids that vet mentors, same-gender by default, no in-app DMs at launch |
| **Sensitive data.** Religious affiliation is special-category personal data under GDPR and sensitive under Canadian privacy law (PIPEDA) | High | No account required. Progress stored on the device. Analytics opt-in, anonymous, no IP or precise location stored. Optional Face ID lock on private notes. See Architecture §7 |
| **API key exposure.** islamicapi.com key is a URL parameter | Medium | Only ever called from the Usool API (FastAPI) on the server; never shipped in the app; gitleaks in CI |
| **iPhone-only launch.** Some new Muslims, especially students and newcomers, use Android | Medium | Web guides with the same reviewed text serve everyone from day one; Android app in Roadmap Phase 3; ask partners what share of their new Muslims use iPhones (§8) |
| **Low discovery.** Generic "Muslim app" searches are owned by Muslim Pro | Medium | Own the long-tail ("new Muslim", "revert", "how to pray for beginners", "how to make wudu"), plus partnerships at the moment of shahadah. See Growth doc |

---

## 7. Market sizing (directional, not a forecast)

Exact convert numbers are not collected by any census, so treat these as order-of-magnitude:

- **US:** if roughly 20,000 people convert a year (Ta'leef estimate) and converts are about 23% of US Muslim adults, the reachable audience is the annual new cohort plus the stock of converts in their first few years, roughly 50,000 to 100,000 people who need exactly this app at any given time.
- **Canada:** no published convert share. If Canada looked like the US, a 1.78M Muslim population would include a few hundred thousand converts, but Canada's Muslim population is more immigrant-driven, so assume much lower. **Action:** ask ISNA Canada and two GTA convert-care programs for their annual shahadah counts to calibrate.
- **Secondary audience:** returning and "rebuilding" Muslims (Sana) are likely several times larger than converts and are already served badly by video-first platforms.
- **Platform:** the iPhone-first launch reaches only the share of this audience on iOS 26-capable iPhones. Treat the numbers above as the ceiling until Android ships.

Success here is not measured in market share. A good outcome for year one is a few thousand new Muslims who learned to pray with Usool and stayed.

---

## 8. Open questions to validate (before or during the MVP)

1. Do converts want the Maliki default, or should Welcome default to "Not sure yet" and pick the guide's school from their masjid? *Test in 8 interviews.*
2. Will convert-care coordinators recommend an app in their shahadah packet? *Ask 5 GTA programs.*
3. How much Arabic do new Muslims want on screen in week one? *The MVP adds a "Show Arabic" setting (on by default) for phrase blocks; measure how many turn it off, and when.*
4. Is the "Heart" tab used, or is it a nice idea? *Track weekly heart check-ins.*
5. Does Sandala grant permission, and on what terms?
6. What share of the new Muslims in partner programs use iPhones? *Ask the same 5 programs; it decides how early Android moves up.*

---

## Sources

- Pew Research Center, "The share of Americans who leave Islam is offset by those who become Muslim" (2018): https://www.pewresearch.org/short-reads/2018/01/26/the-share-of-americans-who-leave-islam-is-offset-by-those-who-become-muslim/
- Pew Research Center, converts' religious backgrounds: https://www.pewresearch.org/?p=18257
- Pew Research Center, "Religious Beliefs and Practices" (2011): https://www.pewresearch.org/politics/2011/08/30/section-2-religious-beliefs-and-practices/
- Statistics Canada, "A snapshot of the Muslim population in Canada": https://statcan.gc.ca/o1/en/plus/7639-snapshot-muslim-population-canada
- ISPU, "Meeting the Needs of Muslim Youth: Supporting New Muslim Youth" (2016): https://ispu.org/?p=23778
- University of Cambridge, report on male converts to Islam: https://www.cam.ac.uk/research/news/male-converts-to-islam-landmark-report-examines-conversion-experience-of-british-muslims
- Aziz Foundation, "Muslim Converts: A Lens to Focus on Integration Complexities": https://www.azizfoundation.org.uk/wp-content/uploads/2024/03/Bridge-Muslim-Converts.pdf
- Muslim Pro download figures: https://spacecoastdaily.com/?p=467432 and AppGoblin estimates: https://appgoblin.info/apps/388389451
- Pillars on the App Store: https://apps.apple.com/app/id1559086853
- Bayyinah TV on the App Store: https://apps.apple.com/app/id1530635769
- Reverts Guide on the App Store: https://apps.apple.com/app/id6739176328
- New Muslims eLearning on the App Store: https://apps.apple.com/us/app/new-muslims/id1630678585
- Appfigures, Hallow Lent analysis: https://appfigures.com/resources/insights/hallow-lent-surge-prayer-app-revenue
- Celebrate Mercy, *Being Muslim* product page: https://store.celebratemercy.com/products/being-muslim-a-practical-guide
- ISNA Canada, New Muslims & Convert Care: https://www.isnacanada.com/our-work/community/new-muslims-convert-care/
- WhyIslam, top books for new Muslims: https://www.whyislam.org/category/top-5-books-for-new-muslims/
- MCC East Bay, convert care and mentor guidance: https://mcceastbay.org/convert-care/
