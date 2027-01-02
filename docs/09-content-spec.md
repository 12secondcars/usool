# 09 · Content Spec

**Product:** Usool · **Status:** v2.0 · **Last updated:** 1 Dec 2026
**Owner:** backend-builder (extraction and structure), code-reviewer (verification and review packets), Josh (approval; no separate scholar review since 1 Dec 2026). New religious text is written only on Josh's request and always passes the content gate.
**Rule zero:** this document and the prototype together are the real, finished content the app ships with. Nothing in the app may say "Lorem ipsum", "[MENTOR NAME]", "TBD" or any other placeholder. The CI content linter fails the build if it finds one.
**v2.0 change:** lesson text, check-ins and copy are unchanged. Tooling is now Python (`tools/extract_prototype`, `tools/build_content`), UI strings live in a String Catalog, and the permission and compass copy follows iOS (§7.5, §7.7). The Face ID notes lock adds a few strings (§7.5, §7.9).

---

## 0. Where the content comes from

| Source | What | Status |
|---|---|---|
| **The prototype** (64 frames) | 47 of 49 lessons, all 58 Words, all 99 Names, the Heart page, Schools compared (2 parts), 3 tour profiles, Opening, Welcome, Today, Prayer, Qiblah, Zakah, Circle copy | Written and source-checked on 29 Nov 2026 (§6.2). **Awaiting Josh's approval (§6.3).** Extracted verbatim by `tools/extract_prototype` |
| **This document** | Lessons 1.1 and 1.2 (§4), check-ins for all 12 Essential lessons (§5), all system copy the prototype doesn't have: permissions, notifications, empty states, errors, Settings, Circle real states (§7) | Finished here. **Awaiting source check and Josh's approval** |
| **islamicapi.com (build time)** | 99 Names transliteration, Arabic and meanings; duʿaʾ text (e.g. dua 170, after wudu) | Snapshotted into `content/`, then reviewed like any other text |
| **islamicapi.com (runtime, through the Usool API)** | Prayer times, Hijri date, suhur/iftar, nisab | Live data, display rules in §8 |
| **quranenc.com** | Uthmani Arabic for every Quran passage | Pinned snapshot; byte-exact comparison in CI |

---

## 1. Content inventory

### 1.1 The Path: 7 stages, 49 lessons

E = Essential (12 total). Check-in: ✅ exists in prototype · 🆕 written in §5 · P2 = Phase 2. Minutes marked "est." have no read time in the prototype; confirm after extraction (words ÷ 200 wpm, rounded up).

| ID | Stage | Lesson | Min | E | Template | Prototype frame | Status | Check-in |
|---|---|---|---|---|---|---|---|---|
| 1.1 | Foundations | Advice for the journey | 5 | | article | none | 🆕 §4.1 | P2 |
| 1.2 | Foundations | The human story | 7 | | article | none | 🆕 §4.2 | P2 |
| 1.3 | Foundations | The three dimensions of Islam | 7 | E | article | 04 Lesson | Built | ✅ + 🆕 (§5.1) |
| 1.4 | Foundations | How Islam is learned (the four schools of law) | 8 | | schools | 1.4 | Built | P2 |
| 2.1 | Belief | The testimony of faith | 6 | E | article | 2.1 | Built | 🆕 |
| 2.2 | Belief | The oneness of God | 7 | E | article | 2.2 | Built | 🆕 |
| 2.3 | Belief | Faith built on reason | 8 | | article | 2.3 | Built | P2 |
| 2.4 | Belief | The 99 Names of God | 5 | | article | 2.4 (+ 09b/09c) | Built | P2 |
| 2.5 | Belief | Angels and jinn | 7 | | article | 2.5 | Built | P2 |
| 2.6 | Belief | Scriptures and messengers | 10 | | article | 2.6 | Built | P2 |
| 2.7 | Belief | The Day of Judgment | 7 | | article | 2.7 | Built | P2 |
| 2.8 | Belief | Divine decree | 6 | | article | 2.8 | Built | P2 |
| 3.1 | Worship | The five rulings | 7 | | article | 3.1 | Built | P2 (uses prototype quiz Q2) |
| 3.2 | Worship | Cleanliness and purity | 8 | E | article | 3.2 | Built | 🆕 |
| 3.3 | Worship | Wudu: the ritual washing | 6 | E | guide | 06 Wudu | Built | 🆕 (uses prototype quiz Q3) |
| 3.4 | Worship | Ghusl: the ritual bath | 6 | E | guide | 3.4 | Built | 🆕 |
| 3.5 | Worship | The prayer, step by step | 12 est. | E | prayerSteps | 08 How to pray | Built | 🆕 |
| 3.6 | Worship | Calls to prayer and presence in prayer | 10 est. | | prayerReference | 08b Prayer reference | Built | P2 |
| 3.7 | Worship | The five daily prayers | 6 est. | E | prayerTimes | 07 Prayer | Built | 🆕 |
| 3.8 | Worship | Travel and joining a prayer late | 6 | | article | 3.8 | Built | P2 |
| 3.9 | Worship | Purifying alms (zakah) | 6 est. | | zakat | 12 Zakah | Built | P2 |
| 3.10 | Worship | Fasting Ramadan | 10 | | article | 3.10 | Built | P2 (Ramadan) |
| 3.11 | Worship | Hajj and ʿumrah | 10 | | article | 3.11 | Built | P2 |
| 3.12 | Worship | Voluntary worship, duʿaʾ and dhikr | 10 | | article | 3.12 | Built | P2 |
| 3.13 | Worship | Rulings particular to women | 6 | | article | 3.13 | Built | P2 |
| 4.1 | The heart | Human consciousness: fitrah, nafs, reason | 8 | | article | 4.1 | Built | P2 |
| 4.2 | The heart | The path of refinement | 8 | | article | 4.2 | Built | P2 |
| 4.3 | The heart | Destructive vices | 10 | | article | 4.3 | Built | P2 |
| 4.4 | The heart | Saving virtues | 10 | | article | 4.4 | Built | P2 |
| 4.5 | The heart | Noble character (adab) | 10 | | article | 4.5 | Built | P2 |
| 5.1 | The Prophet ﷺ and the Quran | The role of the Prophet ﷺ | 12 | | article | 5.1 | Built | P2 |
| 5.2 | The Prophet ﷺ and the Quran | Sending blessings (salawat) | 7 | | article | 5.2 | Built | P2 |
| 5.3 | The Prophet ﷺ and the Quran | His life in Mecca | 12 | | article | 5.3 | Built | P2 |
| 5.4 | The Prophet ﷺ and the Quran | His life in Medina | 14 | | article | 5.4 | Built | P2 |
| 5.5 | The Prophet ﷺ and the Quran | The nature of the Quran | 12 | | article | 5.5 | Built | P2 |
| 5.6 | The Prophet ﷺ and the Quran | Major themes of the Quran | 8 | | article | 5.6 | Built | P2 |
| 5.7 | The Prophet ﷺ and the Quran | Short surahs for your prayer | 10 | E | article | 5.7 | Built | 🆕 |
| 6.1 | The Muslim year | The lunar calendar | 7 | | article | 6.1 | Built | P2 |
| 6.2 | The Muslim year | The Friday prayer (Jumuʿah) | 9 | E | article | 6.2 | Built | 🆕 |
| 6.3 | The Muslim year | Ramadan and ʿId al-Fitr | 10 | | article | 6.3 | Built | P2 (Ramadan) |
| 6.4 | The Muslim year | ʿId al-Adha | 7 | | article | 6.4 | Built | P2 |
| 7.1 | Living Islam | Living by God's law | 6 | | article | 7.1 | Built | P2 |
| 7.2 | Living Islam | Halal food and drink | 6 | E | article | 7.2 | Built | 🆕 |
| 7.3 | Living Islam | Dress, modesty and hygiene | 8 | | article | 7.3 | Built | P2 |
| 7.4 | Living Islam | Money, inheritance and usury | 6 | | article | 7.4 | Built | P2 |
| 7.5 | Living Islam | Everyday etiquette | 9 | E | article | 7.5 | Built | 🆕 |
| 7.6 | Living Islam | Men, women and marriage | 10 | | article | 7.6 | Built | P2 |
| 7.7 | Living Islam | Family, kin and neighbors | 9 | | article | 7.7 | Built | P2 |
| 7.8 | Living Islam | Community, differences and culture | 12 | | article | 7.8 | Built | P2 |

**Counts (CI-checked):** 4 + 8 + 13 + 5 + 7 + 4 + 8 = 49 lessons; 12 Essential.

**Stage "about" lines** (Path screen, verbatim from the prototype):
1. Where Islam sits in the human story, the map of the religion, and how its knowledge is passed down.
2. The six things every Muslim believes in, built on the testimony of faith.
3. The five rulings, purity, and the Five Pillars, with the prayer at the center.
4. How the soul works, the vices to remove, and the virtues to grow, until your character resembles the Prophet's ﷺ.
5. Who the Prophet ﷺ is to us, his life, and the nature and themes of the Quran.
6. The Islamic calendar, Friday prayer, and the two festivals.
7. How Islamic law shapes daily life: food, dress, money, manners, marriage, family, community and culture.

### 1.2 Other content

| Item | Count | Source | Notes |
|---|---|---|---|
| Words | 58 (Belief/Iman 16, Worship/Islam 25, The heart/Ihsan 17) | 09 Words | Verbatim |
| 99 Names | 99 | 09b, 09c (from islamicapi.com asma-ul-husna) | One list in the app |
| Heart page | 4 states, 7 vices, 7 virtues | 10 The heart | Verbatim |
| Schools compared | Part 1 (purity, prayer), Part 2 (travel, fasting, zakah, daily life) | 13, 13b (`DATA` in script) | Verbatim |
| Imams | 4 | 1.4 | Verbatim |
| Tour | 3 profiles × 8 stops | Tour component `PROFILES` and `S` | Verbatim, except the lesson count (§7.3) |
| Prayer walkthrough | 12 steps | 08 | Verbatim |
| Wudu | 9 steps + before/after/essentials/nullifiers | 06 | Verbatim |

---

## 2. Content format

### 2.1 Authoring files

One Markdown file per lesson in `content/lessons/`, with YAML front matter for structured fields and fenced blocks for structured content. `tools/build_content` (Python) validates it with Pydantic and turns it into the JSON shape in PRD §5.1, which the app decodes with `Codable`.

```markdown
---
id: "1.1"
stage: "1"
order: 1
slug: advice-for-the-journey
title: Advice for the journey
minutes: 5
essential: false
template: article
followsSchool: all
words: [fard, sunnah, shahadah, masjid]
reflect: What is one small thing you could do every day, starting this week?
next: { lessonId: "1.2", label: "Next: The human story" }
---

Intro paragraph text.

## Section heading

Paragraph text with **bold** and *italic* only.

:::quran ref="2:185"
en: God wants ease for you, and does not want hardship for you.
:::

:::keypoints
- Point one.
- Point two.
:::
```

Supported directives: `:::phrase`, `:::quran`, `:::quote`, `:::steps`, `:::checklist`, `:::table`, `:::schooldiff`, `:::callout`, `:::keypoints`, `:::link`. Arabic fields in `:::quran` are **not** typed by authors: the build fills them from the pinned Quran snapshot by reference.

### 2.2 Field rules

| Field | Rule |
|---|---|
| `title` | ≤ 48 characters; sentence case |
| `minutes` | integer; computed from word count ÷ 200, rounded up, unless a guide (then measured) |
| Paragraph | ≤ 80 words; one idea |
| Key points | 3–5 items, each ≤ 20 words |
| Reflect | one question, ≤ 25 words, never about other people's faults |
| `schoolDiff` | 2–4 rows covering all four schools exactly once; schools that agree share a row |
| References | Quran as `Quran 62:9`; hadith as `Sahih al-Bukhari 6464`, `Sahih Muslim 234`, `Abu Dawud 5095` (collection + number in the numbering used by sunnah.com) |

---

## 3. Style guide

### 3.1 Voice
Warm, plain, steady. Speak to one person. Explain, don't preach. Assume intelligence, not background. Match the prototype's sentences: short, concrete, kind ("Steady beats fast." "There's no penalty for getting it wrong." "Islam doesn't replace who you are, it brings out the best of you.").

### 3.2 Always / never

| Always | Never |
|---|---|
| "God" in English; "Allah" when discussing the name itself | Mixing "Allah" and "God" in one paragraph without reason |
| ﷺ after "the Prophet" and after "Muhammad" | "PBUH" |
| Gloss a term on first use: "the ritual washing (wudu)" | Untranslated jargon |
| Attribute rulings: "In the Maliki school, …" | "Islam says you must…" for a point the schools differ on |
| "All four are sound." when showing differences | Ranking the schools |
| Cite every Quran and hadith reference | Paraphrased hadith with no reference |
| Commas, colons, full stops | **Em dashes** (the linter rejects them) |
| "new Muslim", "convert" or "revert" as the user chooses | "born-again", "ex-Christian" |

### 3.3 Spellings (canonical)

Fajr · Zuhr · ʿAsr · Maghrib · ʿIshaʾ · wudu · ghusl · salah (in Words; "the prayer" in prose) · rakʿah / "prayer-unit" · qiblah · Kaʿbah · Makkah (on the compass) / Mecca (in history lessons, as in the prototype) · Medina · adhan · iqamah · Jumuʿah · duʿaʾ · dhikr · zakah · sadaqah · Ramadan · ʿId al-Fitr · ʿId al-Adha · Hajj · ʿumrah · Quran (no apostrophe) · hadith · Sunnah · madhhab · Hanafi · Maliki · Shafiʿi · Hanbali · shahadah · tawhid · shirk · fitrah · nafs · taqwa · tawbah · ihsan · iman · halal · haram.

Transliteration: ʿ for ʿayn, ʾ for hamza, no macrons, hyphens to show joined words in recited phrases (Bismillahir-Rahmanir-Rahim). Word cards keep the prototype's simpler forms (Mala'ikah, Rak'ah, Du'a'), which the linter allows only on `Word` entries.

### 3.4 Numbers, dates, money
Times: `6:04 AM`. Dates: `Sun 29 Nov 2026`. Hijri: `19 Jumada al-Thani 1448 AH`. Money: `$14,223` (cards), `$200.00` (calculator results), currency code shown once per screen. Degrees: `54.6°`. Distances: `10,496 km`. In Swift, format with `Date.FormatStyle`, `FormatStyle.Currency` and `Measurement` so they follow the device's 12/24-hour and region settings.

---

## 4. New lessons (finished text)

### 4.1 Lesson 1.1 · Advice for the journey · 5 min read

**Kicker:** Stage 1 · Foundations · Lesson 1 of 4

**Intro:** You've started something that lasts a lifetime. Before the lessons begin, here is the advice new Muslims hear again and again from people who walked this road before them.

**Go at a pace you can keep**
The Prophet ﷺ was asked which deeds God loves most. He said: those done regularly, even if they are small. A little every day will carry you further than a lot at once that burns out.
You don't have to change everything this week. Add one good habit, let it settle, then add the next.
*Reference: Sahih al-Bukhari 6464.*

**Learn what comes first, first**
Some knowledge is required of every Muslim: what you believe, and how to purify yourself and pray. Scholars call this personal obligation (fard ʿayn). Learn it before anything else.
That is why some lessons here are marked Essential. Do those in your first weeks. Everything else can wait until the prayer feels natural.

**Your past is behind you**
When a person becomes Muslim, the wrongs of their past are wiped away. A Companion who was worried about his past was told by the Prophet ﷺ that Islam erases what came before it. Start from here, with a clean page.
*Reference: Sahih Muslim 121.*

**God made this religion easy**
:::quran ref="2:185"
en: God wants ease for you, and does not want hardship for you.
:::
:::quran ref="2:286"
en: God does not burden any soul with more than it can bear.
:::
If something feels impossible right now, it is very likely not the first thing you need to do. Ask a teacher what comes first.

**Keep good company, and keep your family**
Find Muslims who are kind and patient, and a teacher you trust. Go to the masjid for Friday prayer when you can.
Keep your relationships with your family and old friends. The Quran tells us to treat parents with kindness in this world even when they do not share our faith.
*Reference: Quran 31:15.*

**Ask a teacher, not a search engine**
You will hear many opinions, online and in person. Questions about what is allowed belong with a qualified teacher who follows a recognised school of law. Arguments about small details are not your concern in your first year.

**Expect ups and downs**
Faith rises and falls. Some days you will feel close to God and some days distant. Feeling distant doesn't mean you have failed. Keep praying, ask God for help, and come back.

:::keypoints
- Small and steady beats big and short-lived.
- Learn belief, purification and the prayer first.
- Islam wipes away what came before it.
- Keep your family close, find good company, and take questions to a teacher.
:::

**Words from this lesson:** Fard · required · Shahadah · testimony · Sunnah · the Prophetic Way · Masjid · mosque
**Reflect:** What is one small thing you could do every day, starting this week?
**Button:** Next: The human story

### 4.2 Lesson 1.2 · The human story · 7 min read

**Kicker:** Stage 1 · Foundations · Lesson 2 of 4

**Intro:** Before learning what Muslims do, it helps to know the story Muslims believe they belong to. It starts before any of us were born, and it explains why you are here.

**Created with a purpose**
:::quran ref="51:56"
en: I did not create jinn and humans except to worship Me.
:::
Worship in Islam is wider than prayer. Telling the truth, caring for your family and doing honest work can all be worship when they are done for God.

**Adam, the first human**
God created Adam, taught him the names of things, and placed humanity on earth as its stewards, trusted to look after it.
Adam and his wife ate from the one tree they had been told to avoid. They regretted it and turned to God, and God forgave them.
*References: Quran 2:30–31, 2:37.*

**No inherited sin**
In Islam, every person is born free of sin and answers only for their own choices. Adam's mistake was forgiven and is not carried by his children.
:::quran ref="6:164"
en: No soul bears the burden of another.
:::
This is one of the first differences many new Muslims notice, especially those raised in a church.

**A nature that already knows God**
Islam teaches that every person is born with a primary nature (fitrah) that recognises its Creator. The Prophet ﷺ said that every child is born upon the fitrah.
Seen this way, coming to Islam is less like becoming someone new and more like returning to who you were made to be. That is why some people prefer the word "revert". "Convert" is fine too.
*References: Quran 30:30; Sahih al-Bukhari 1385.*

**One message, many messengers**
God did not leave any people without guidance. He sent prophets to every nation, from Adam to Noah, Abraham, Moses and Jesus, peace be upon them all. Each called people to the same thing: worship God alone.
Muhammad ﷺ is the last of them. Muslims believe in and love every one of those prophets, Jesus included.
*References: Quran 16:36; 33:40.*

**The test, and the return**
:::quran ref="67:2"
en: He created death and life to test which of you is best in deeds.
:::
This life is short and meaningful. Every person returns to God, and the life after this one is the lasting one. You'll learn more about it in Stage 2.

:::keypoints
- Humans were created to know and worship God.
- Everyone is born free of sin, with a nature that recognises God.
- Every prophet brought the same message; Muhammad ﷺ is the last.
- This life is a test, and everyone returns to God.
:::

**Words from this lesson:** Fitrah · primary nature · Nabi · prophet · Rasul · messenger · Akhirah · the next life
**Reflect:** Which part of this story speaks most to your own journey to Islam?
**Button:** Next: The three dimensions of Islam

**English renderings of the Quran in both lessons are our own, matching the prototype's practice. The Arabic for each `:::quran` block is filled from the pinned snapshot by reference.**

---

## 5. Check-ins for the 12 Essential lessons

Format matches the prototype's Check-in (topic, prompt, options, one answer, why). Three questions each. Correct answer marked ✓. Pass messages: on 3/3 and 2/3 use the lesson's message; on 0–1/3: "Good start. Read the lesson once more when you're ready; it'll stick." with "Try again".

### 5.1 · 1.3 The three dimensions of Islam
The prototype's three questions are redistributed: Q1 stays here, Q2 moves to 3.1 (Phase 2), Q3 moves to 3.3.
1. **The three dimensions.** Which dimension is "to worship God as though you see Him"? · Islam: practice · Iman: faith · **Ihsan: refinement ✓** · *Why:* Ihsan is the state of the heart: full awareness of and reverence for God. It gives the other two their purpose. (prototype)
2. **The story.** Who did the Prophet ﷺ say the stranger in white clothes was? · A Companion from Medina · **The angel Gabriel ✓** · A traveller from Syria · *Why:* After he left, the Prophet ﷺ told ʿUmar it was Gabriel, who came to teach them their religion.
3. **Why all three matter.** According to the lesson, what happens when belief is dropped? · **Islam becomes a cultural habit ✓** · It becomes cold and legalistic · It becomes whatever you happen to feel · *Why:* Without belief, practice is habit. Without practice it becomes whatever you feel, and without the inner life it turns cold.
**Pass message:** Alhamdulillah. You have the map of the whole religion. Next up: where it all begins, the testimony of faith.

### 5.2 · 2.1 The testimony of faith
1. **The words.** How does the first half of the shahadah begin? · With praise of God · **With a complete denial: nothing is worthy of worship ✓** · With the name of the Prophet ﷺ · *Why:* It denies everything, then makes one exception: except God. That is pure monotheism.
2. **Entering Islam.** What enters a person into Islam? · Being registered at a mosque · **Saying and believing the shahadah ✓** · Completing a course · *Why:* Saying it, and believing it, is how a person becomes Muslim.
3. **In daily life.** Besides entering Islam, where else do you say the testimony? · Only once in your life · **After wudu and in every tashahhud of the prayer ✓** · Only on Fridays · *Why:* You renew it after every wudu and in the sitting of every prayer.
**Pass message:** Alhamdulillah. Everything else you believe rests on these words. Next: the oneness of God.

### 5.3 · 2.2 The oneness of God
1. **Tawhid.** What is the most central belief in Islam? · **God's oneness (tawhid) ✓** · Fasting in Ramadan · Belief in angels · *Why:* Every other belief and practice is built on it.
2. **Al-Ikhlas.** "He neither begets, nor was He begotten" rules out what? · That God is merciful · **That God has a child or a parent ✓** · That God created the world · *Why:* Chapter 112 rules out everything God is not, including having a child or a parent.
3. **Shirk.** Which of these is shirk? · Asking God for help · **Believing something has power on its own, apart from God ✓** · Praying in a different school's way · *Why:* Shirk is associating partners with God, including believing anything has power apart from Him, however small.
**Pass message:** Alhamdulillah. Say "La hawla wa la quwwata illa billah" when you need strength. Next: faith built on reason.

### 5.4 · 3.2 Cleanliness and purity
1. **Water.** Which water can you use for wudu? · Tea that has cooled · **Tap water, rain or sea water with no change in colour, taste or smell ✓** · Any water that looks clean · *Why:* Only unaltered water purifies. Water changed by something clean, like tea, is fine to drink but not for wudu.
2. **Filth.** Mud on your trousers is… · Filth (najasah), so you can't pray · **Dirty, but not filth ✓** · Filth only for Hanafis · *Why:* Filth is a legal category. Mud is dirt, not filth, so it doesn't stop your prayer.
3. **Before prayer.** How many conditions must be in place before every prayer? · Two · **Four: clean body, clothes and place; purity; facing the qiblah; being covered ✓** · Six · *Why:* This lesson covers the first two; the qiblah and covering come later.
**Pass message:** Alhamdulillah. You're ready for the washing itself. Next: wudu.

### 5.5 · 3.3 Wudu: the ritual washing
1. **The essentials.** Which of these is an essential part of wudu, without which it is invalid? · Rinsing the mouth · **Washing the face, arms and feet ✓** · Wiping the ears · Saying the testimony afterward · *Why:* The essentials are the intention, washing the face, arms and feet once, wiping the head, and no long break. The rest are recommended. (prototype)
2. **Wiping and washing.** What is the difference between wiping and washing? · There is no difference · **Washing pours water and rubs; wiping passes a wet hand over without pouring ✓** · Wiping uses soap · *Why:* The head and ears are wiped; the face, arms and feet are washed.
3. **If you forget.** You forgot to rinse your nose. Is your wudu valid? · No, start again · **Yes, but it's best to go back and do it ✓** · Only if you remember within an hour · *Why:* The nose is recommended, not essential. Missing an essential would mean repeating the wudu.
**Pass message:** Alhamdulillah. Now you're ready to pray. Next: ghusl, the ritual bath, and then the prayer itself.

### 5.6 · 3.4 Ghusl: the ritual bath
1. **When.** Which of these requires ghusl? · Eating meat · **Sexual intercourse, for both partners ✓** · Falling asleep · *Why:* Ghusl is required after intercourse, ejaculation, and the end of menstruation or post-childbirth bleeding.
2. **Head.** How is the head treated in ghusl compared to wudu? · Wiped once, as in wudu · **Washed three times, to the roots of the hair ✓** · Not included · *Why:* In wudu you wipe the head; in ghusl you wash it, rubbing to the roots.
3. **Until ghusl.** Before making ghusl, which of these may you not do? · Eat or drink · **Pray ✓** · Speak to people · *Why:* Until you make ghusl you may not pray, circle the Kaʿbah, touch a printed Arabic Quran, or enter a mosque's prayer area.
**Pass message:** Alhamdulillah. You know both purifications. Next: the prayer, step by step.

### 5.7 · 3.5 The prayer, step by step
1. **Bowing.** What do you say when bowing (rukuʿ)? · **Subhana Rabbiyal-ʿAzim ✓** · Subhana Rabbiyal-Aʿla · Rabbighfir li · *Why:* "Glory be to my Lord, the Magnificent" in bowing; "the Most High" in prostration.
2. **Third unit.** In the third or fourth unit of a prayer, what do you recite while standing? · Al-Fatihah and a short surah · **Only al-Fatihah ✓** · Nothing · *Why:* The short surah is added in the first two units only.
3. **Ending.** How does the prayer end? · By standing up · **With the greeting of peace from the sitting position ✓** · By saying Amin · *Why:* You close by turning your head and saying "As-salamu ʿalaykum wa rahmatullah".
**Pass message:** Alhamdulillah. You know the prayer from beginning to end. Pray the next prayer with the guide beside you.

### 5.8 · 3.7 The five daily prayers
1. **Units.** How many units does Maghrib have? · Two · **Three ✓** · Four · *Why:* Fajr has 2, Maghrib 3, and Zuhr, ʿAsr and ʿIshaʾ have 4.
2. **Aloud.** Which prayer is recited entirely silently? · Fajr · **Zuhr ✓** · Maghrib · *Why:* Zuhr and ʿAsr are silent. Fajr, Maghrib and ʿIshaʾ are aloud in the first two units.
3. **ʿAsr.** Why is ʿAsr later for Hanafis? · They use a different calendar · **Its time starts when a shadow is twice its object's length ✓** · They pray it after Maghrib · *Why:* The other three schools start ʿAsr at one shadow-length.
**Pass message:** Alhamdulillah. Turn on prayer reminders in Settings if you'd like a gentle nudge at each time.

### 5.9 · 5.7 Short surahs for your prayer
1. **Every unit.** Which chapter is recited in every unit of every prayer? · Al-Ikhlas · **Al-Fatihah ✓** · An-Nas · *Why:* Al-Fatihah is recited in every unit; a short surah is added in the first two.
2. **First to learn.** Which surah does the lesson suggest learning first? · Al-Kafirun · **Al-Ikhlas ✓** · An-Nasr · *Why:* Start with al-Ikhlas, then al-Falaq and an-Nas.
3. **Protection.** Which two are recited morning and evening for protection? · Al-Kawthar and al-ʿAsr · **Al-Falaq and an-Nas ✓** · Al-Ikhlas and al-Kafirun · *Why:* They both seek God's protection, from harm and from the whisperer.
**Pass message:** Alhamdulillah. Learn one line at a time, and say it in your next prayer.

### 5.10 · 6.2 The Friday prayer (Jumuʿah)
1. **What it replaces.** The Friday prayer replaces which daily prayer for those who attend? · Fajr · **Zuhr ✓** · ʿAsr · *Why:* It is a sermon then two units, in place of Zuhr.
2. **Units.** How many units is the Friday prayer? · **Two, recited aloud ✓** · Four, recited silently · Three · *Why:* After the sermon and the iqamah, the imam leads two units aloud.
3. **Rest day.** Is Friday a required day of rest? · Yes, all day · **No, you can go back to work afterwards ✓** · Only for men · *Why:* Unlike the Sabbath, Friday is not a day of rest; the gathering is what is required.
**Pass message:** Alhamdulillah. Make ghusl, wear your best, and go early. May your first Jumuʿah be blessed.

### 5.11 · 7.2 Halal food and drink
1. **Pork.** Which of these may contain pork and needs a label check? · Plain rice · **Sweets made with gelatin ✓** · Fresh apples · *Why:* Pork byproducts like gelatin are forbidden too; check sweets, desserts and medicines.
2. **Intoxicants.** How much of an intoxicant is allowed? · A little, if it doesn't make you drunk · **None, in any amount ✓** · Only at celebrations · *Why:* Anything that clouds the mind is forbidden in any amount.
3. **Meat.** Which meat does the lesson say you may also eat if it meets the conditions? · Any meat from a supermarket · **Meat prepared by Jews or Christians, like kosher meat ✓** · Meat from animals that died naturally · *Why:* Meat from people of the Book that meets the conditions is permitted; carrion never is.
**Pass message:** Alhamdulillah. When eating out, vegetarian and seafood options are usually a safe choice, and you can always ask how the meat is prepared.

### 5.12 · 7.5 Everyday etiquette
1. **Greeting.** What is the reply to "As-salamu ʿalaykum"? · Assalamu alaykum · **Wa ʿalaykumus-salam ✓** · Bismillah · *Why:* "And upon you be peace." Returning a greeting is required, with the same words or better.
2. **Eating.** How do you begin eating? · With Alhamdulillah · **With Bismillah, and if you forget, say it when you remember ✓** · Silently · *Why:* Begin with God's name and finish with Alhamdulillah.
3. **Speech.** What is backbiting? · Speaking loudly · **Saying anything about someone absent that they would dislike ✓** · Disagreeing politely · *Why:* Say something good or stay silent.
**Pass message:** Alhamdulillah. Small manners, done for God, become worship.

---

## 6. Verification

### 6.1 Sources (pinned)

| Content type | Source of truth |
|---|---|
| Quran Arabic | Uthmani text, Noble Qur'an Encyclopedia (quranenc.com), snapshot pinned in `content/sources/quran-uthmani.json` with its SHA-256 |
| Quran English | Our own renderings, source-checked by `code-reviewer` and approved by Josh |
| Hadith references | Collection and number (sunnah.com numbering) |
| Maliki rulings | Aisha Bewley's translation of the Maliki Risala; Mukhtasar Ibn ʿAbd al-Hakam (ʿId takbir); SeekersGuidance Maliki answers |
| Four-school differences | SeekersGuidance, IslamQA.org school sections, Egypt's Dar al-Iftaʾ, Jordan's Iftaa Department, IslamWeb, and the classical manuals they cite |
| Imams' dates and regions | Encyclopaedia Britannica, Wikipedia (cross-checked) |
| Duʿaʾ text | islamicapi.com dua entries, each checked against its cited hadith |
| 99 Names | islamicapi.com asma-ul-husna, source-checked by `code-reviewer` and approved by Josh |

### 6.2 What was already checked in the prototype (29 Nov 2026)

From the canvas "Verified" note:
- Quran Arabic (al-Fatihah, 97, 103, 108–114): replaced with the quranenc.com Uthmani text; letters already matched, vowel marks corrected.
- Maliki Qunut checked against Bewley's Maliki text; one phrase fixed. Maliki tashahhud matches Muwatta Malik 3:56 (ʿUmar).
- Voluntary prayers corrected to SeekersGuidance's Maliki summary.
- Daily duʿaʾs: Bukhari 6324, 142; Abu Dawud 5095, 30. Sacred months: Quran 9:36, Bukhari 4662. ʿId takbir: Maliki formula.
- Dog saliva, tattoos before Islam: reworded to match SeekersGuidance and Dar al-Ifta.
- Four schools: every difference checked against scholars of each school. Corrections: Maliki ʿId prayer has six extra takbirs in the first unit, not seven (seven is the Shafiʿi count); the adhan shown is the Hanafi/Hanbali form; paying zakat al-fitr in money is a Hanafi allowance.

This was a source check, **not** an approval. Every lesson still needs §6.3.

### 6.3 Review process (per lesson)

1. `code-reviewer` builds a **review packet** (`tools/build_content --review-packet <lessonId>` plus its own source check): rendered snapshots of the lesson from the app, a table of every Arabic block, reference and ruling with its source, and any open questions.
2. Josh marks each row ✓ / change / question. Questions about a ruling are answered from the pinned sources; agents never decide a ruling.
3. Changes are applied exactly as Josh gives them; `code-reviewer` re-checks.
4. Josh approves; `code-reviewer` writes the ReviewRecord. (There is no separate scholar review: decision log, 1 Dec 2026.)
5. Any later change to that lesson makes the ReviewRecord stale and CI blocks the merge until it's re-reviewed.

```yaml
# content/reviews/3.3.yaml
lessonId: "3.3"
contentHash: "sha256:…"          # of the lesson file at review time
status: approved                 # pending until Josh approves
reviewedBy: ["Josh Kapur"]
sourceCheckedBy: code-reviewer
reviewedAt: "2026-12-12"
sources:
  - "Sahih Muslim 234 (dua after wudu)"
  - "Bewley, Risala of Ibn Abi Zayd, ch. on wudu"
schoolsCovered: [hanafi, maliki, shafii, hanbali]
notes: "Ear-wiping marked recommended per Maliki."
```

### 6.4 New text in this document that needs a source check first

| Item | References to verify |
|---|---|
| 1.1 | Sahih al-Bukhari 6464; Sahih Muslim 121; Quran 2:185, 2:286, 31:15 |
| 1.2 | Quran 51:56, 2:30–31, 2:37, 6:164, 30:30, 16:36, 33:40, 67:2; Sahih al-Bukhari 1385 |
| Check-ins | Each answer must match its lesson's reviewed text; if the lesson changes, its check-in is re-checked |

---

## 7. System copy (finished)

All UI strings live in `ios/Usool/Resources/Localizable.xcstrings` (a String Catalog) under the keys shown. Lesson text, check-ins and tour copy live in the content pack, not the catalog. Info.plist purpose strings live in `InfoPlist.xcstrings`.

### 7.1 Opening (`opening.*`), verbatim, founder-approved
- `bismillah`: بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ
- `dedication`: This app is built as a form of **Sadaqah** on behalf of the Rehman family, please keep them in your dua.
- `sadaqahJariyah`: صَدَقَةٌ جَارِيَةٌ
- `begin`: Bismillah, let's begin
- `firstTime`: First time here? **Start with Welcome**
- `loadingLabel` (VoiceOver): Loading Usool

### 7.2 Welcome (`welcome.*`), verbatim from prototype
- `stepLabel`: Step {n} of 3
- `bismillahMeaning`: In God's name, the Most Merciful
- `title`: Welcome. We'll take this one step at a time.
- `body`: You're in this for the long run. Learn at a pace that suits you, keep God at the center, and don't try to change everything at once.
- `startQuestion`: Where are you starting from?
  - `new.label`: I just took my shahadah · `new.sub`: Start with the essentials: wudu and prayer
  - `months.label`: I've been Muslim a few months · `months.sub`: Fill gaps in belief and worship
  - `refresh.label`: I want to rebuild my basics · `refresh.sub`: Work through every stage in order
- `schoolQuestion`: Which school of law do you follow? · `whatsThis`: What's this?
- `school.hanafi`: Hanafi · `school.maliki`: Maliki · `school.shafii`: Shafiʿi · `school.hanbali`: Hanbali · `school.unsure`: Not sure yet
- School notes (`welcome.schoolNote.*`):
  - `unsure`: That's fine. Guides follow the Maliki school, as Being Muslim does, and show all four wherever they differ. A teacher can help you choose.
  - `maliki`: Guides follow the Maliki school, as Being Muslim does. Where the others differ, you'll see them too.
  - `other` (Hanafi, Shafiʿi, Hanbali; {School} is the chip's name): Wherever the schools differ, lessons will point you to the {School} ruling, alongside the others.
- `intention`: Before you begin, set your intention. The Prophet ﷺ taught that actions are judged by their intentions. Why are you learning this?
- `intentionPlaceholder`: For example: to pray with confidence, and to grow closer to God.
- `intentionPrivacy`: Only you can see this. It stays on your phone.
- `cta`: Begin the path
- `next` (step buttons, from prototype/txt/TourBody.txt line 23, approved under H-43 on 31 Dec 2026): Next · `back` (TourBody.txt line 58): Back

### 7.3 Tour (`tour.*`)
Use the prototype's `PROFILES` and stop text verbatim (Tour component), with one change: stop "path" body becomes **"Seven stages and {lessonCount} lessons, in the order of Being Muslim: A Practical Guide."** where `{lessonCount}` is derived (49). Add one line to the finish stop's tips: **"Settings has prayer reminders, your school of law and privacy options."** Drop three tips (decision log 1 Dec 2026): the Circle stop's "Message or meet up with your mentor" and "Ask a teacher about what is allowed. Answers follow your school of law", and the finish stop's "Not sure about something? Ask a teacher from your circle". Lesson 3.13 also loses its "Ask a teacher" link button; its prose stays.

### 7.4 Today (`today.*`)
- `greeting` (prototype/Home.dc.html line 26, H-43, 31 Dec 2026; the Hijri date follows after a middle dot): Assalamu alaykum · `hijri` (line 26): {day} {month} · `title` (line 27): Today
- `replayTour` (line 30, the question-mark button): Replay the app tour · `circle` (line 33, the people button): Your circle
- `noLocation.useLocation` (the two actions of the empty.noLocation row in 7.7, on the Next prayer card): Use my location · `noLocation.chooseCity`: Choose a city
- `nextPrayerKicker`: Next prayer · `openWalkthrough`: Open the prayer walkthrough
- Prayer descriptions (`today.prayerDesc.*`):
  - `fajr`: 2 prayer-units, the Quran recited aloud. Its time ends at sunrise ({sunrise}).
  - `zuhr`: 4 prayer-units, recited silently. Its time begins just after the sun passes its highest point.
  - `asr`: 4 prayer-units, recited silently. Its time begins when an object's shadow equals its own length (twice its length for Hanafis: {hanafiAsr}).
  - `asrHanafi`: 4 prayer-units, recited silently. In the Hanafi school its time begins when a shadow is twice its object's length (other schools: {standardAsr}).
  - `maghrib`: 3 prayer-units, the first two aloud. Pray it soon after sunset.
  - `isha`: 4 prayer-units, the first two aloud. Its time begins when the red twilight fades.
- `prayer.fajr` (prototype/Home.dc.html line 110, the names list in the frame's script, H-43, 31 Dec 2026): Fajr · `prayer.zuhr`: Zuhr · `prayer.asr`: ʿAsr · `prayer.maghrib`: Maghrib · `prayer.isha`: ʿIshaʾ
- `notStartedToast`: {prayer} starts at {time}.
- `markedA11y`: {prayer}, {time}, prayed · `unmarkedA11y`: {prayer}, {time}, not marked yet. Double-tap to mark as prayed.
- `firstPrayerLine`: May God accept it from you.
- `undo`: Marked {prayer} as prayed. **Undo**
- `continue` (line 67, before the stage after a middle dot): Continue · `continueStage` (line 67): Stage {n} {stageTitle}
- `lessonPosition` (line 71; the parts are joined by middle dots): Lesson {n} of {count} · `steps` (line 71, guide lessons only): {count} steps · `minutes` (line 71): about {minutes} min
- `dimensionsTitle`: The three dimensions
- `islam.name` (the frame's script, name above sub): Islam · `islam.sub`: Practice · `iman.name`: Iman · `iman.sub`: Faith · `ihsan.name`: Ihsan · `ihsan.sub`: Refinement
- `dhikrKicker`: Daily remembrance · `dhikrSalawat`: Send blessings on the Prophet ﷺ, ten times · `dhikrA11y`: Count one blessing. {count} of 10.
- `welcomeBack`: Welcome back. Pick up where you left off, or start the day with the prayer.
- `fridayCard`: It's Jumuʿah. Read about the Friday prayer before you go.
- `essentialsDoneTitle`: You've learned the essentials. · `essentialsDoneBody`: Everything else can be learned at your own pace. When you started, you wrote: "{intention}" · (if no intention) Everything else can be learned at your own pace. Keep God at the center, and keep going.

### 7.5 Permissions (`permissions.*`)
- `location.title`: Prayer times for where you are
- `location.body`: Usool uses your location to work out today's prayer times and the direction of the qiblah. It stays on your phone; we only send a rounded area (about 1 km) to look up prayer times.
- `location.allow`: Use my location · `location.city`: Choose a city instead
- iOS purpose string (`NSLocationWhenInUseUsageDescription`): Usool uses your location to show prayer times and the qiblah direction for where you are.
- `notifications.title`: A gentle reminder at each prayer?
- `notifications.body`: Get a quiet notification when each prayer time begins. You can choose which prayers in Settings, and turn them off any time.
- `notifications.allow`: Turn on reminders · `notifications.later`: Not now
- `compass.body`: Your phone's compass shows which way to turn. Hold it flat and away from metal.
- `faceID.settingLabel`: Lock my notes with Face ID · (on devices without Face ID) Lock my notes with Touch ID · (no biometrics, passcode only) Lock my notes with your passcode
- `faceID.settingFooter`: Your intention and reflection notes will ask for Face ID or your passcode before they open.
- `faceID.reason` (shown in the system prompt): Unlock your private notes.
- iOS purpose string (`NSFaceIDUsageDescription`): Usool uses Face ID to keep your private notes locked.
- `notes.locked`: Locked · `notes.unlock`: Unlock

The compass on iOS needs no separate permission, so v1.0's motion purpose string is not used.

### 7.6 Notifications (`notifications.*`)
- `prayerBegun.title`: {prayer} has begun · `prayerBegun.body`: {time} · Tap to see today's prayers.
- `friday.title`: It's Jumuʿah · `friday.body`: The Friday prayer starts after the call at midday.
- `nudge.title`: Your next lesson · `nudge.body`: About {minutes} minutes: {lessonTitle}.

### 7.7 Empty states and errors

| Key | Title | Body | Action |
|---|---|---|---|
| `empty.noLocation` | Add your location | Add your location to see today's prayer times and the qiblah. | Use my location · Choose a city |
| `empty.circleNoPartners` | No partner masjids near you yet | We're adding masjids and new-Muslim circles as they join. You can still find Friday prayer near you. | Find Friday prayer near me (opens a Maps search for "mosque") · Tell us about your masjid |
| `empty.circleNoLocation` | Find people near you | Choose a city to see masjids and new-Muslim circles near you. | Choose a city |
| `empty.mentor` | Find a mentor | A mentor is a friend and guide who has walked this path. Partner masjids match new Muslims with mentors they know and trust. | Ask {partner} for a mentor · See masjids near you |
| `empty.pathDone` | You've reached the end of the path | (use prototype 7.8 end text) | Back to Today |
| `error.timesOffline` | n/a (inline) | Calculated on your phone. We'll update from the internet when you're back online. | n/a |
| `error.timesFailed` | Couldn't load prayer times | Check your connection and try again. Times calculated on your phone are shown for now. | Try again |
| `error.nisabFailed` | Couldn't update the nisab | Showing the last value we had, from {date}. | Try again |
| `error.compassNone` | (prototype) | This device didn't share a compass reading. Move away from metal and try again, or turn the dial below to see how it works. | n/a |
| `error.compassMagnetic` | n/a (inline) | Location is off, so the compass is using magnetic north, which can be a few degrees off. Turn on location for true north. | Open Settings |
| `error.compassUnavailable` | (prototype) | This iPhone can't read a compass heading right now. Use the dial below and the bearing in degrees. | n/a |
| `banner.offline` | n/a | You're offline. Lessons and guides still work. | n/a |
| `error.startupFailed` | n/a (the Opening stays; its begin button becomes the action, H-43 (a), 31 Dec 2026) | n/a | Try again |

v1.0's `error.compassDenied` (motion access turned off) doesn't happen on iOS and is replaced by `error.compassMagnetic`.

### 7.8 Circle (`circle.*`)
- `title` (prototype/Circle.dc.html, the heading): Your circle
- `back` (the frame's back button label): Back to Today
- `intro` (verbatim): Books and apps inform you. Good friends carry you. Keep your old friends too: Islam doesn't replace who you are, it brings out the best of you.
- The mentor empty state's two actions from §7.7, one key each, 31 Dec 2026 (`circle.mentor.*`):
  - `ask` (a partner is set): Ask {partner} for a mentor
  - `find` (no partner): See masjids near you
- The no-partners empty state's two actions from §7.7, one key each, 31 Dec 2026 (`circle.noPartners.*`):
  - `friday` (opens a Maps search for "mosque"): Find Friday prayer near me
  - `tellUs`: Tell us about your masjid
- `nearYou.title`: Near you · `nearYou.jumuah`: Friday prayer (Jumuʿah) · `nearYou.circle`: New Muslims circle · row: {name} · {time}
- `tellUs`: Don't see your masjid? Tell us
- Partner data (names, times, venues) comes only from `partner_orgs` rows that Josh has verified, served by `/directory`. **No partner is listed until it has confirmed its details in writing.**

### 7.9 Settings (`settings.*`)
Sections and labels: **Prayer times** (Location · Calculation method · ʿAsr time: Follows your school / Standard / Hanafi · Reminders: Fajr, Zuhr, ʿAsr, Maghrib, ʿIshaʾ · Quiet hours) · **Learning** (School of law · Where you're starting from · Show Arabic · Replay the tour) · **Zakah** (Currency) · **Privacy** (Share anonymous usage · Lock my notes with Face ID · Export my data · Reset progress) · **About** (Why Usool exists · How content is checked · Share Usool with a new Muslim · Licences · Version {v}).
- `title` (PRD §6.17's heading): Settings
- `back` (the back button, approved by Josh 2 Jan 2027, H-56): Back
- The labels above get one key each below (31 Dec 2026, G3-18); the words are this section's, and the method names are PRD §6.17's.
- Section headers (`settings.section.*`):
  - `prayerTimes`: Prayer times
  - `learning`: Learning
  - `zakah`: Zakah
  - `privacy`: Privacy
  - `about`: About
- Rows (`settings.row.*`):
  - `location`: Location
  - `method`: Calculation method
  - `asr`: ʿAsr time
  - `reminders` (the header over the five prayers, which use the today.prayer words): Reminders
  - `quietHours`: Quiet hours
  - `school`: School of law
  - `start`: Where you're starting from
  - `arabic`: Show Arabic
  - `tour`: Replay the tour
  - `currency`: Currency
  - `export`: Export my data
  - `reset`: Reset progress
  - `why`: Why Usool exists
  - `content`: How content is checked
  - `share`: Share Usool with a new Muslim
  - `licences`: Licences
  - `version`: Version {v}
- The ʿAsr time choices (`settings.asr.*`):
  - `school`: Follows your school
  - `standard`: Standard
  - `hanafi`: Hanafi
- The city search under Location, approved by Josh 2 Jan 2027 (H-40 (d) found none; H-56) (`settings.location.*`):
  - `search` (the field's label): Search for a city
  - `noResults`: No cities match that
  - `error`: Couldn't search right now
  - `retry`: Try again
- The calculation methods, PRD §6.17 (`settings.method.*`):
  - `isna`: ISNA
  - `muslimWorldLeague`: Muslim World League
  - `ummAlQura`: Umm al-Qura
  - `egyptian`: Egyptian
  - `karachi`: Karachi
- `about.why`: Usool is built as a form of Sadaqah on behalf of the Rehman family. Please keep them in your duʿa. It is free, with no ads, and always will be.
- `about.content`: Lessons follow the order of Being Muslim: A Practical Guide by Asad Tarsin. Step-by-step guides follow the Maliki school, as the book does, and show the Hanafi, Shafiʿi and Hanbali rulings wherever they differ. Every lesson is checked against classical sources and reviewed by {reviewer}. Found something that looks wrong? Use "Report an issue" at the end of any lesson. *(Book attribution wording final only after the Sandala permission decision; see Roadmap launch gate.)*
- `privacy.analytics`: Share anonymous usage
- `privacy.analyticsNote` (the footer under it): Helps us see which lessons work. No personal details, no location, nothing you write.
- `privacy.reset.confirm`: Reset all progress? This clears your lessons, prayer log and notes on this phone. It can't be undone.
- `privacy.reset.title` (the confirm's title: its first sentence, as H-40 e proposed, same words): Reset all progress?
- `privacy.reset.message` (the confirm's message: the rest, same words): This clears your lessons, prayer log and notes on this phone. It can't be undone.
- `privacy.reset.button` (the confirm's button): Reset everything
- `privacy.reset.cancel` (the confirm's other button): Cancel
- `share.message`: I've been using Usool to learn the basics of Islam, step by step. It's free and has no ads: {storeLink}

### 7.10 Report an issue (`report.*`)
- `title`: Report an issue with this lesson
- `body`: Tell us what looks wrong. We read every report, and a teacher checks anything about a ruling.
- `placeholder`: What did you notice?
- `send`: Send · `sent`: Thank you. JazakAllahu khayran.
- `privacy`: We only receive the lesson and what you write here.
- `cancel` (the approved Cancel button of the 7.9 reset confirm line; keyed 31 Dec 2026, Josh): Cancel
- `failed` (under Send when a report could not be sent, sheet kept open with the text; approved 31 Dec 2026, Josh): Couldn't send your report. Check your connection and try again.

---

### 7.11 Path (`path.*`), verbatim from prototype (H-43, 31 Dec 2026)
- `progress` (prototype/txt/Path.txt line 2; {done} and {total} are counted from the pack and the progress store): {done} of {total} lessons complete
- `title` (Path.txt line 3): Your path
- `intro` (Path.txt line 4): Seven stages, in the order of Being Muslim: A Practical Guide. Essential lessons come first so you can pray within your first weeks.
- `filter.all` (Path.dc.html line 143): All lessons · `filter.essentials` (Path.dc.html line 143): Essentials first
- `essential` (the tag on a lesson row, Path.txt line 13): Essential

### 7.12 Tour controls (`tour.*`), verbatim from prototype/TourBody.dc.html (H-43, 31 Dec 2026; stops and tips stay in the pack, 7.3)
- `title` (line 23, before the position): Quick tour
- `position` (line 327; {n} is the stop, {count} the number of stops): {n} of {count}
- `skip` (line 25): Skip tour
- `start` (line 339, Next on the first stop): Start the tour
- `next` (line 339): Next · `back` (TourBody.txt line 58): Back
- `finish` (line 215, the last stop's button): Go to Today

### 7.13 Check-in (`checkin.*`), verbatim from prototype/Quiz.dc.html (H-43, 31 Dec 2026; questions, whys and pass messages stay in the pack, section 5)
- `close` (line 24, the top bar's close button): Close check-in
- `counter` (line 104; {n} is the question, {total} the number of questions): {n} / {total}
- `done` (line 104, the counter on the results): Done
- `correct` (line 106): That’s right.
- `wrong` (line 106): Not quite. Here’s why:
- `nextQuestion` (line 107): Next question
- `seeResults` (line 107, on the last question): See results
- `hint` (line 65, before an answer): Choose an answer. There's no penalty for getting it wrong.
- `tryAgain` (line 77): Try again
- `lowScore` (section 5, the message for 0 or 1 right): Good start. Read the lesson once more when you're ready; it'll stick.
- `next` (PRD 6.5, the results button when a next lesson is waiting; {title} is its title): Next: {title}

### 7.14 Guide mode (`guide.*`), new screen with no frame (PRD 6.7; approved by Josh, 31 Dec 2026)
- `start` (PRD 6.7, the button on a guide lesson): Step through it
- `position` ({n} is the step, {count} the number of steps): Step {n} of {count}
- `next`: Next step
- `previous`: Previous step
- `finish` (the last step's button): Done
- `close` (VoiceOver label of the close button): Close step by step

### 7.15 Large steps and the "pray now" bridge (`largeSteps.*`), new screens with no frame (PRD 6.8, 10 Onboarding §3.1)
- `open` (PRD 6.8's name for the mode, the button on the prayer walkthrough): Large steps
- `bridge` (10 Onboarding §3.1; {prayer} is the prayer whose time is in progress): It's {prayer} time now. Ready to pray it? Keep this guide open on the floor beside you, or switch on Large steps.
- `prayWithGuide` (10 Onboarding §3.1): Pray with the guide · `later` (10 Onboarding §3.1): Later
- `hint` (approved by Josh 2 Jan 2027, H-47; PRD 6.8 "tap anywhere to advance"): Tap anywhere for the next step
- `close` (approved by Josh 2 Jan 2027, H-47; VoiceOver label of the close button): Close large steps
- `markPrayed` (PRD 6.8, offered on Today after Large steps): Mark {prayer} as prayed

### 7.16 Prayer tab (`prayerTab.*`), verbatim from prototype/Times.dc.html unless marked (H-43, 31 Dec 2026; the checklist stays in lesson 3.7, the Qiblah card's words in UsoolUI)
- `title` (line 27; above it, line 26 is the place, a middle dot, then the weekday, day, month and year): Prayer · `hijri` (line 28): {day} {month} {year} AH
- `howToPray` (line 30): How to pray
- `en.fajr` (the frame's script, after the name and a middle dot): Dawn · `en.zuhr`: Midday · `en.asr`: Afternoon · `en.maghrib`: Sunset · `en.isha`: Night
- Windows, from the frame's script (`prayerTab.window.*`):
  - `fajr`: From first light on the eastern horizon until sunrise ({sunrise}).
  - `zuhr`: From when the sun passes its highest point until ʿAsr begins.
  - `asr`: From when a shadow equals its object’s length until the sun touches the horizon. Hanafi ʿAsr begins at twice the length: {hanafiAsr} today.
  - `asrHanafi` (approved by Josh 2 Jan 2027, H-48; for Hanafi readers, who see the Hanafi time as the main one): From when a shadow is twice its object’s length until the sun touches the horizon. The other schools begin it at one length: {standardAsr} today.
  - `maghrib`: Once the sun has fully set. Pray it soon after its time begins.
  - `isha`: From when the red twilight fades until first light.
- `fasting.title` (line 70): If fasting today · `fasting.suhurEnds` (line 71): Suhur ends · `fasting.iftar` (line 72): Iftar · `fasting.length` (line 73): Length · `fasting.note` (line 74): Mondays and Thursdays are blessed days to fast.
- `avoid.title` (line 79): Times to avoid voluntary prayer · `avoid.sunrise` (the frame's script): Sunrise · `avoid.beforeNoon`: Before noon · `avoid.sunset`: Sunset
- `footnote` (line 99; {method} is one of the method names below): Times: {method} method. ʿAsr at one shadow-length (Maliki, Shafiʿi, Hanbali); Hanafi ʿAsr {hanafiAsr}.
- `footnoteHanafi` (approved by Josh 2 Jan 2027, H-48): Times: {method} method. ʿAsr at twice the shadow-length (Hanafi); the other schools' ʿAsr {standardAsr}.
- `method.isna` (line 99, the method's name in the footnote): ISNA · `method.karachi` (approved by Josh 2 Jan 2027, H-48): Karachi · `method.muslimWorldLeague` (approved by Josh 2 Jan 2027, H-48): Muslim World League · `method.ummAlQura` (approved by Josh 2 Jan 2027, H-48): Umm al-Qura · `method.egyptian` (approved by Josh 2 Jan 2027, H-48): Egyptian
- `markLearned` (PRD 6.10, the lesson footer; completes lesson 3.7): Mark this lesson as learned

### 7.17 Qiblah (`qiblah.*`), verbatim from prototype/Qibla.dc.html unless marked (H-43, 31 Dec 2026; the failure lines are `error.compass*` in 7.7, the dial's and the stats' own words in UsoolUI)
- `back` (the back button's label in the frame): Back to prayer times
- `kicker` (line 2): Prayer · `title` (line 3): Qiblah compass
- `heading` (line 4): Find the qiblah
- `instruction` (line 5): Hold your phone flat and turn until the Kaʿbah sits under the green pointer. Then lay your mat along that line.
- Instructions, from the frame's script (`qiblah.status.*`):
  - `off`: Turn on the compass to start
  - `turnRight`: Turn right {degrees}°
  - `turnLeft`: Turn left {degrees}°
  - `facing`: You’re facing the qiblah
  - `atKaabah` (QA QB-13, not in the frame): You're at the Kaʿbah
- `start` (line 19): Turn on compass
- `locate` (the frame's script): Use my location · `located`: Location updated
- `place.approximate` (the frame's script, under the chosen city): approximate · `place.yourLocation` (under the phone's position): your location
- `waiting` (the frame's script): Waiting for the compass…
- `finding` (the frame's script): Finding your location…
- `locationNotShared` (the frame's script, which names Toronto, its default place; here {place} is the chosen city): Location wasn’t shared, so the qiblah is worked out from {place}.
- `tips.title` (line 23): Getting an accurate reading
- `tips.flat` (line 24): Lay the phone flat, screen up, and keep it away from metal, magnets and speakers.
- `tips.calibrate` (line 25): If the dial jumps around, move the phone in a slow figure-eight to recalibrate it.
- `tips.point` (line 26): Point the top of the phone where the Kaʿbah sits, then line your mat up with the phone.
- `tips.check` (line 27): Phone compasses can be off by several degrees. When you can, check it against a nearby mosque.
- `tips.direction` (line 28): Far from Makkah, most scholars say you need to face the general direction of the Kaʿbah, so being a few degrees off does not affect your prayer.

### 7.18 Zakah (`zakat.*`), verbatim from prototype/Zakat.dc.html unless marked (H-43, 31 Dec 2026; the nisab card's own words in UsoolUI, the failure line `error.nisabFailed` in 7.7)
- `calculator.title` (line 14): Try it with a number
- `calculator.hint` (line 15, which names CAD; here {currency} is the user's currency): Cash, bank balances, stocks and funds you held all year ({currency})
- Results, from the frame's script (`zakat.result.*`):
  - `aboveBoth`: Above both nisab levels
  - `aboveBothNote`: Zakah owed at 2.5%, if this amount stayed above the nisab for a full lunar year.
  - `between`: Above silver, below gold
  - `betweenNote`: Owed if your teacher measures by silver. Not owed if they measure by gold. Scholars differ here.
  - `below`: Below the nisab
  - `belowNote`: No zakah is owed. Voluntary charity (sadaqah) is always welcome, and even a smile counts.
- `loading` (approved by Josh 2 Jan 2027, H-50; not in the frame: the nisab card's place while the nisab loads): Loading today's nisab…
- `unavailable` (approved by Josh 2 Jan 2027, H-50; not in the frame: no nisab has ever loaded, so there is no last value to show): Today's nisab needs the internet the first time. Connect and try again.

### 7.19 Schools compared (`schools.*`), verbatim from prototype/SchoolsCompare.dc.html and SchoolsCompare2.dc.html (H-43, 31 Dec 2026; the titles, intros, issues, footer and link stay in the pack, the school names are `welcome.school.*`)
- `back` (the back link's label in the frame): Back
- `kicker` (line 2): Reference
- `filter.label` (the filter group's label in the frame): Show rulings for
- `filter.all` (the frame's script): All four
- Summary lines, from the frame's script (`schools.summary.*`):
  - `all`: {count} differences on this page.
  - `school`: Showing the {school} ruling for each of the {count} differences.

### 7.20 Words (`words.*`), verbatim from prototype/Words.dc.html (H-43, 31 Dec 2026; the words themselves, the Names card's Arabic and title stay in the pack)
- `kicker` (line 2, which says 58; {count} is the pack's number of words): {count} words from the book, in three sets
- `title` (line 3): Words
- `intro` (line 4): The Arabic terms the book asks you to learn, with what each one means. Arabic is the language of prayer and the Quran; for everything else, English works just as well.
- `namesCaption` (line 7, the Names card's caption): Every Name, with its transliteration, translation and meaning
- The sets' names, in the frame's order (`words.set.*`):
  - `iman`: Belief
  - `islam`: Worship
  - `ihsan`: The heart
- The sets' dimensions, shown beside the count (`words.dimension.*`):
  - `iman`: Iman
  - `islam`: Islam
  - `ihsan`: Ihsan

### 7.21 The 99 Names (`names.*`), verbatim from prototype/Names.dc.html and NamesMore.dc.html unless marked (H-43, 31 Dec 2026; the Names and the title stay in the pack)
- `back` (the back button's label in the frame): Back to Words
- `stage` (line 2's first part; {n} is lesson 2.4's stage number, and the screen adds the stage's kicker from the pack after a middle dot, without the frame's "Names 1–50" because the app shows one list): Stage {n}
- `intro` (line 5, without "Names 1 to 50 of 99.", for the same reason): God is beyond anything the mind can picture, yet He has told us of His attributes through these Names, so we can know our Lord. Each one could fill a book, and there is benefit even in reading them slowly and reflecting.
- `source` (the last line): Names, translations and meanings: islamicapi.com, 29 Nov 2026.
- `jump` (approved by Josh 2 Jan 2027, H-52; PRD 6.14's jump-to-number control has no frame): Go to a Name
- `jumpItem` (approved by Josh 2 Jan 2027, H-52; each row of that control's menu): {number}. {name}

## 8. Live data display rules

| Field | Source | Display | Fallback |
|---|---|---|---|
| Prayer times | `/prayer-times` | `h:mm AM` in the device's 12/24-hour setting | Device-calculated (Adhan Swift) + note |
| Sunrise, avoid windows | `/prayer-times` | `7:29–7:44` | Device-calculated |
| Hijri date | `/prayer-times` | `19 Jumada al-Thani 1448 AH` | Device calculation (`Calendar(identifier: .islamicUmmAlQura)`) with "approximately" in the VoiceOver label |
| Suhur ends / iftar / length | `/fasting` (or Fajr/Maghrib) | `6:04 AM`, `4:43 PM`, `10h 39m` | From prayer times |
| Nisab gold / silver | `/nisab` | `$14,223`, `$167.33 per gram` | Last cached value + date |
| Qiblah bearing / distance | Device | `54.6°`, `10,496 km` | Always available |

---

## 9. Not shipping in the MVP
Audio recitation · positional diagrams · check-ins for non-Essential lessons (Phase 2) · French and Spanish · Ramadan mode copy (Phase 2, written in Feb) · mentor messaging copy · any AI-generated text.
