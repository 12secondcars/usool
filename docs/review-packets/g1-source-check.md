# G1 source check: content, Quran snapshot, allowlist, ReviewRecords, String Catalogs

**Gate:** content (09 §6.3 step 1) · **Checked by:** code-reviewer, fresh context, 2 Dec 2026 · **Base:** `ec2bf57` (`claude/usool-g1-engine-complete-500b96`)
**Scope:** `git diff 9bbb6b6..ec2bf57 -- content tools/build_content docs/review-packets ios/Usool/Resources ios/Packages/UsoolUI/Sources/UsoolUI/Previews`

This is a source check, not an approval. Nothing here changes content, Arabic or any ReviewRecord. Every Arabic string in this packet was copied into it by a script from the file named beside it (`content/sources/quran-uthmani.json`, the content pack, `git show 9bbb6b6:content/lessons/*.md`, or the comparison copies listed under Method); none was typed.

**How to use the tables.** "Reviewer" is my finding: ✓ (matches its source), change (a fix is needed; not a religious judgement), question (Josh decides). The "Josh" column is for your mark (✓ / change / question), as in 09 §6.3 step 2.

## Summary

| # | Claim checked | Verdict | Reviewer |
|---|---|---|---|
| 1 | 1.1, 1.2 and the 12 check-ins equal 09 §4 and §5 | pass | ✓ (2 questions) |
| 2 | Snapshot hash, text against independent copies, translation-key assumption | pass | ✓ |
| 3 | The 8 migrated blocks differ only in encoding; 1.4 span is the quoted fragment | pass | change (packet incomplete), question (5:6 English) |
| 4 | Only snapshot bytes and the one separator reach a `quran` block | pass | ✓ |
| 5 | The 15 allowlist entries are justified and minimal | pass | change (one reason text), question (routes after 1.3 and 3.7) |
| 6 | 49 ReviewRecords pending, current, §6.4 references present | pass | change (stale and misleading lines, missed refs, check-ins not hash-covered) |
| 7 | Quran and duʿaʾ outside `quran` blocks | question for Josh | TODO(content) list below |
| 8 | Arabic preview samples in `UsoolUI` | pass (byte-identical, DEBUG only) | question (keep as fixtures or load from pack) |
| 9 | String Catalogs against 09 §7 | fail (tooling; no text altered) | change (key prefix bug, silent drops) |
| 10 | The 99 Names and 46 phrases against the islamicapi.com recordings (G1-31, added 10 Dec 2026) | question for Josh | 83 of 99 Names and 1 of 46 phrases codepoint-identical; 16 Names and 23 phrases differ; 22 phrases have no entry (TODO(content)) |

**Blockers before Josh can approve anything in this wave:** (a) check-in files are not covered by any ReviewRecord hash, so an edited answer index would pass CI (`tools/build_content/checks.py:360`, `ct9_reviews`, hashes lesson files only; `tools/build_content/loader.py:47`); (b) the Quran passage in 6.3 b8 (surah 97) is outside CT-4 and its surah is not in the snapshot. Neither changes any text today.

---

## 1. Lessons 1.1, 1.2 and the 12 check-ins against 09 §4 and §5

**Method (independent of `test_spec_import.py`).** I rebuilt the doc's lines from the content files in the opposite direction: from each check-in YAML, the line `n. **topic.** prompt · opt · **answer ✓** · opt · *Why:* why`, putting the ✓ on the option at index `answer`; from each lesson file, `**Intro:**`, `**Heading**`, `:::quran ref="…"`, `en:`, key points, words line, `**Reflect:**`, `**Button:**`. Each rebuilt line was compared byte for byte with the doc line. Separately, I located the ✓ in each doc line by splitting on ` · ` and compared its position with `answer` (0-based; `UsoolDomain/Checkin/Checkin.swift` compares `picked == answer` with 0-based option indices). I also checked that no prompt, option or why contains ` · `, `**` or ✓, so no option was split or merged.

| Item | Result | Reviewer | Josh |
|---|---|---|---|
| 12 check-in files, ids and `lessonId` equal the 12 doc sections (1.3, 2.1, 2.2, 3.2, 3.3, 3.4, 3.5, 3.7, 5.7, 6.2, 7.2, 7.5) | equal | ✓ | |
| 36 questions: topic, prompt, every option in order, why | 36/36 byte-identical after rebuild | ✓ | |
| 36 correct-answer indices against the ticked option | 36/36 match (1.3: 2, 1, 0 · 2.2 Q1: 0 · 3.5 Q1: 0 · 6.2 Q2: 0 · all others: 1). 3.3 Q1 has 4 options, all others 3 | ✓ | |
| 12 pass messages | 12/12 byte-identical | ✓ | |
| 1.3 Q1 and 3.3 Q1 against the prototype `Quiz` frame | prompt, options, `a:` index and why equal `prototype/Quiz.dc.html` lines 87 to 95. The doc renames 3.3 Q1's topic from "Wudu" to "The essentials"; the file follows the doc | ✓ | |
| Lesson 1.1: 36 doc lines | 36/36 byte-identical | ✓ | |
| Lesson 1.2: 38 doc lines | 38/38 byte-identical | ✓ | |
| What the import drops | Only: the two **Kicker** lines (re-derived from `stages.yaml` and checked equal by the script), the `(prototype)` marker after 1.3 Q1 and 3.3 Q1 whys, the §5.1 note "The prototype's three questions are redistributed…", and the closing "English renderings…" note. Nothing reordered | ✓ | |
| Word chips | 1.1: fard, shahadah, sunnah, masjid; 1.2: fitrah, nabi, rasul, akhirah. All eight ids exist in `content/words.yaml` | ✓ | |
| `next` | 1.1 → 1.2 "Next: The human story"; 1.2 → 1.3 "Next: The three dimensions of Islam" | ✓ | |
| 1.3 pass message says "Next up: … the testimony of faith" (lesson 2.1), but the path order after 1.3 is 1.4 | Right for "Essentials first", not for "All lessons" | question | |
| §6.4 "each answer must match its lesson's reviewed text": 3.7's answers (Maghrib 3 units, Zuhr silent, Hanafi ʿAsr at twice the shadow) are not in `content/lessons/3.7.md`, which holds only the checklist; they rest on the Prayer tab copy (09 §7.4) and `content/fixtures/toronto-2026-11-29.yaml`, which no ReviewRecord covers | Spot checks of 1.3 Q2 and Q3, 2.2 Q3, 3.2 Q3, 3.4 Q3, 6.2 Q3 and 7.2 Q3 found each answer in its lesson | question | |

## 2. The Quran snapshot

**Hash.** `shasum -a 256 content/sources/quran-uthmani.json` and the committed blob (`git show HEAD:…`) both give `8f8536d7979144df3ac5601b5e8e5a94d719cd9a0c32de2583ede5b170c74d4b`, the value in `content/sources/SOURCES.md`. 39 surahs, 2,834 ayas.

**Method.** Comparison copies were fetched to a scratch folder only (never into the repo) on 2 Dec 2026: quranenc.com `translation/sura/{key}/{n}` for four keys; api.quran.com v4 `quran/verses/qpc_hafs` (King Fahd Complex Hafs text from a different distributor, trailing NBSP and aya number removed) and `quran/verses/uthmani`; and the Tanzil Uthmani text (tanzil.net, `quranType=uthmani`). Byte comparison against QPC Hafs; letter-only comparison against Tanzil and quran.com Uthmani, because those use a different encoding (U+0652 sukun instead of U+06E1, U+0649 for final yeh). Letter-only means: NFD, keep only Unicode category Lo, fold U+0649 to U+064A, drop Tanzil's basmala prefix on aya 1.

| Check | Result | Reviewer | Josh |
|---|---|---|---|
| Recorded SHA-256 equals the file | equal | ✓ | |
| Requested verses: 1:1 to 1:7, 2:255, 112:1 to 112:4, and the cited 2:185, 2:286, 5:6, 51:56, 6:164, 67:2 (18 ayas, 7 surahs) | 18/18 byte-identical to quran.com QPC Hafs; 18/18 letter-identical to Tanzil | ✓ | |
| Whole snapshot against quran.com QPC Hafs | 2,829/2,834 byte-identical. The 5 others (26:15, 26:62, 96:6, 96:15, 96:19) differ only by one tatweel after the kaf of the same word: snapshot كَلَّآ (`U+0643 U+064E U+0644 U+0651 U+064E U+0627 U+0653`), quran.com كـَلَّآ (`U+0643 U+0640 U+064E U+0644 U+0651 U+064E U+0627 U+0653`). None of these ayas is shown in a `quran` block | ✓ | |
| Whole snapshot against Tanzil, letters only | 2,833/2,834 identical. 2:72 differs in how the hamza is encoded: snapshot فَٱدَّٰرَٰءۡتُمۡ (`U+0641 U+064E U+0671 U+062F U+0651 U+064E U+0670 U+0631 U+064E U+0670 U+0621 U+06E1 U+062A U+064F U+0645 U+06E1`, standalone U+0621), Tanzil فَٱدَّٰرَْٰٔتُمْ (`U+0641 U+064E U+0671 U+062F U+0651 U+064E U+0670 U+0631 U+064E U+0670 U+0654 U+0652 U+062A U+064F U+0645 U+0652`, combining U+0654). Encoding, not letters. 2:72 is not shown in the app | ✓ | |
| Whole snapshot against quran.com Uthmani, letters only | 2,833/2,834, same single aya (2:72) | ✓ | |
| Builder's assumption "any translation key returns the same `arabic_text`" (`tools/build_content/fetch_quran.py:38`) | Holds for every aya tested: `english_saheeh`, `english_rwwad`, `english_hilali_khan` and `french_rashid` × surahs 1, 2, 5, 6, 51, 67, 103, 109, 112, 113 return `arabic_text` byte-identical to each other and to the snapshot (re-fetched today, so quranenc has not changed since the pin) | ✓ | |
| Surahs the lessons cite but the snapshot lacks | Only 97 ("Chapter 97 · Al-Qadr" in 6.3 b8; `refs_in_text` only reads "Quran N" forms). See item 7 | question | |

## 3. `docs/review-packets/quran-snapshot-diff.md`: the 8 blocks

**Method.** "Prototype" is the `ar:` line of each block at `9bbb6b6`; each is byte-identical to its frame (`prototype/Schools.dc.html`, `prototype/Quran3.dc.html`, one occurrence each). "Snapshot" is my own rebuild from `quran-uthmani.json` (verses joined by U+0020 U+06DD U+0020; 1.4 = words 34 to 36 of 5:6 split on U+0020). For each pair: raw bytes; NFC; NFD; NFC after removing U+0640 tatweel; letters only (NFD, category Lo); and per-letter mark sets (each base letter with the sorted set of its combining marks, tatweel removed). "Encoding only" means letters and mark sets are identical.

| Block | Raw | NFC / NFD | Without tatweel | Letters | Mark sets | Kind of difference | Reviewer | Josh |
|---|---|---|---|---|---|---|---|---|
| 1.4 b12, 5:6 words 34 to 36 | differ | equal / equal | equal | equal | equal | Mark order and precomposition only, in one word. Prototype ٱلنِّسَآءَ `U+0671 U+0644 U+0646 U+0650 U+0651 U+0633 U+064E U+0622 U+0621 U+064E`; snapshot ٱلنِّسَآءَ `U+0671 U+0644 U+0646 U+0651 U+0650 U+0633 U+064E U+0627 U+0653 U+0621 U+064E`: kasra and shadda in the other order, and alef with madda precomposed (U+0622) versus alef + combining madda (U+0627 U+0653). Canonically equivalent | change (see below) | |
| 5.7 b2, 112 | identical | | | | | none | ✓ | |
| 5.7 b3, 113 | differ | differ | equal | equal | equal | One tatweel. Prototype ٱلنَّفَّـٰثَٰتِ `U+0671 U+0644 U+0646 U+0651 U+064E U+0641 U+0651 U+064E U+0640 U+0670 U+062B U+064E U+0670 U+062A U+0650`; snapshot ٱلنَّفَّٰثَٰتِ `U+0671 U+0644 U+0646 U+0651 U+064E U+0641 U+0651 U+064E U+0670 U+062B U+064E U+0670 U+062A U+0650` | ✓ | |
| 5.7 b4, 114 | identical | | | | | none | ✓ | |
| 5.7 b5, 108 | identical | | | | | none | ✓ | |
| 5.7 b6, 103 | differ | differ | equal | equal | equal | One tatweel. Prototype ٱلصَّـٰلِحَٰتِ `U+0671 U+0644 U+0635 U+0651 U+064E U+0640 U+0670 U+0644 U+0650 U+062D U+064E U+0670 U+062A U+0650`; snapshot ٱلصَّٰلِحَٰتِ `U+0671 U+0644 U+0635 U+0651 U+064E U+0670 U+0644 U+0650 U+062D U+064E U+0670 U+062A U+0650` | ✓ | |
| 5.7 b7, 110 | identical | | | | | none | ✓ | |
| 5.7 b8, 109 | differ | differ | equal | equal | equal | One tatweel. Prototype يَـٰٓأَيُّهَا `U+064A U+064E U+0640 U+0670 U+0653 U+0623 U+064E U+064A U+0651 U+064F U+0647 U+064E U+0627`; snapshot يَٰٓأَيُّهَا `U+064A U+064E U+0670 U+0653 U+0623 U+064E U+064A U+0651 U+064F U+0647 U+064E U+0627` | ✓ | |

No block differs in letters or words. Separator counts match the prototype in every block (3, 4, 5, 2, 2, 2, 5).

**Change for the existing packet.** `docs/review-packets/quran-snapshot-diff.md:8` reports only the first difference for 1.4 (U+0650 against U+0651) and does not show the second (U+0622 against U+0627 U+0653). The generator (`tools/build_content/quran_migration.py`) should list every difference, or state "canonically equivalent (NFC equal)". The conclusion does not change.

**1.4 span.** Snapshot 5:6 splits into 61 space-separated tokens with no standalone pause marks, and quran.com's word-by-word API also numbers 5:6 as 61 words. Positions 33 to 37:

| Position | Snapshot word | Code points | quran.com word gloss (for orientation only) |
|---|---|---|---|
| 33 | ٱلۡغَآئِطِ | `U+0671 U+0644 U+06E1 U+063A U+064E U+0627 U+0653 U+0626 U+0650 U+0637 U+0650` | the toilet |
| 34 | أَوۡ | `U+0623 U+064E U+0648 U+06E1` | or |
| 35 | لَٰمَسۡتُمُ | `U+0644 U+064E U+0670 U+0645 U+064E U+0633 U+06E1 U+062A U+064F U+0645 U+064F` | has (had) contact |
| 36 | ٱلنِّسَآءَ | `U+0671 U+0644 U+0646 U+0651 U+0650 U+0633 U+064E U+0627 U+0653 U+0621 U+064E` | (with) the women |
| 37 | فَلَمۡ | `U+0641 U+064E U+0644 U+064E U+0645 U+06E1` | and not |

| Item | Result | Reviewer | Josh |
|---|---|---|---|
| `span: words 34-36` is exactly the fragment the prototype quoted | Prototype أَوۡ لَٰمَسۡتُمُ ٱلنِّسَآءَ; snapshot words 34 to 36 أَوۡ لَٰمَسۡتُمُ ٱلنِّسَآءَ. Same three words, same letters, same marks (difference above is encoding only); quran.com positions 34 to 36 are the same words | ✓ | |
| Transliteration `aw lamastumun-nisaʾ` covers the same three words | yes, one transliterated word per Arabic word | ✓ | |
| English "“…or you have touched women…” (Quran 5:6)" corresponds to those words | Word for word it lines up (or / you touched / the women). Whether "touched" is the right English is the very difference the lesson goes on to explain (al-Shafiʿi literal, Abu Hanifa "a courteous word for intercourse"), so I do not decide it | question | |
| Note | Searched letters only in the whole Tanzil text, these three words occur in exactly two ayas, 4:43 and 5:6. The lesson calls 5:6 "the verse on wudu" and cites 5:6 | ✓ | |

## 4. The verse separator

| Check | Result | Reviewer | Josh |
|---|---|---|---|
| Constant | `tools/build_content/quran.py:31` `VERSE_SEPARATOR` (written in the source as a backslash-u escape: U+0020 U+06DD U+0020). Used only in `QuranSnapshot.text` (join of whole verses) and `compare_block` | ✓ | |
| Span path | `segments()` returns one string, `" ".join(words[a-1:b])` of `aya.split(" ")`, so it is a contiguous substring of the aya; no separator is added | ✓ | |
| Pack | All 13 `quran` blocks in `ios/Usool/Resources/content-pack.json` (sha256 `9f70f952…`, equal to `manifest.json`) equal my independent rebuild from the snapshot. Each block's `ar` splits on the separator into exactly the verse count. Other block fields (`en`, `translit`, `title`, `subtitle`, `intro`) are English or transliteration from the lesson file | ✓ | |
| Failure paths | Typed `ar` is kept but CT-4 requires it to equal the snapshot segments byte for byte; with the snapshot present, the placeholder string fails CT-4; a hash mismatch fails CT-4; `cli.py:63` writes no pack when any check fails | ✓ | |
| App | `QuranBlock` → `ArabicPanel` → `ArabicText`, which builds `AttributedString(text)` and sets only `speechLanguage`; no trimming, normalisation or replacement | ✓ | |
| Phrase blocks with U+06DD | The prototype typed ۝ between lines in several `phrase` blocks (item 7); those bytes come from the prototype, not from the constant | ✓ | |

## 5. The 15 new parity-allowlist entries

**Method.** `tools/build_content/parity.py:50` applies an entry by finding its exact `prototype` line sequence in that lesson's frame text and swapping in exactly its `content` lines; the rest of the lesson must still match the frame character for character (CT-11). Entries are filtered by `lessonId` (`checks.py`, `ct11_parity`). I confirmed that the 15 pre-existing entries are unchanged, that each new entry's prototype lines occur exactly once in its frame's `prototype/txt/*.txt`, and that each Arabic `content` side equals my snapshot rebuild.

| Lesson | Prototype → content | Justified by | Minimal / can hide other text? | Route to next lesson | Reviewer | Josh |
|---|---|---|---|---|---|---|
| 1.4 | typed 5:6 fragment → snapshot words 34 to 36 | CLAUDE.md rule 1, G0-31 | one line, Arabic only, equals the snapshot | `next` unchanged | ✓ | |
| 5.7 | typed 113 → snapshot 113 | same | one line | not affected | ✓ | |
| 5.7 | typed 103 → snapshot 103 | same | one line | not affected | ✓ | |
| 5.7 | typed 109 → snapshot 109 | same | one line | not affected | ✓ | |
| 2.1 | "Next: The oneness of God" → "Check your understanding" | PRD §6.5 ("primary button: 'Check your understanding' if the lesson has a check-in, else 'Next: {title}'") | one line | front matter `next` → 2.2 kept | ✓ | |
| 2.2 | "Next: Faith built on reason" → same | PRD §6.5 | one line | `next` → 2.3 kept | ✓ | |
| 3.2 | "Next: Wudu: the ritual washing" → same | PRD §6.5 | one line | `next` → 3.3 kept | ✓ | |
| 3.3 | "Next: Ghusl, the ritual bath" → same | PRD §6.5 | one line | `next` → 3.4 kept | ✓ | |
| 3.4 | "Next: The prayer, step by step" → same | PRD §6.5 | one line | `next` → 3.5 kept | ✓ | |
| 3.5 | "Next: prayer reference" → same | PRD §6.5 | one line | `next` → 3.6 kept | ✓ | |
| 5.7 | "Stage complete: back to the path" → same | PRD §6.5 | one line | `next` label kept (no lessonId, as before) | ✓ | |
| 6.2 | "Next: Ramadan and ʿId al-Fitr" → same | PRD §6.5 | one line | `next` → 6.3 kept | ✓ | |
| 7.2 | "Next: Dress, modesty and hygiene" → same | PRD §6.5 | one line | `next` → 7.3 kept | ✓ | |
| 7.5 | "Next: Men, women and marriage" → same | PRD §6.5 | one line | `next` → 7.6 kept | ✓ | |
| 3.7 | "Covered: men navel to knee; …" → the same line + "Check your understanding" | PRD §6.5 | The `Times` frame has no Next link, so the entry anchors on its last content line; that line is byte-identical on both sides, so it cannot hide a change to it. But the `reason` (`content/parity-allowlist.yaml:281`) says "where the prototype frame shows its Next link", which is not true for 3.7 | 3.7 has no `next` (unchanged since G0) | change | |

**Question (for the orchestrator; not religious).** 1.3 and 3.7 have `checkInId` but no `next`, and no check-in YAML carries `next`, so the check-in results screen's "next CTA" (PRD §6.6) has nothing to route to after 1.3 or 3.7. No route was lost in G1; it was never there. The check-in screen task should say where those two go.

## 6. ReviewRecords

| Check | Result | Reviewer | Josh |
|---|---|---|---|
| Count | 49 files in `content/reviews/`, one per lesson file, ids equal | ✓ | |
| Status | 49 × `status: pending`; `reviewedBy: []`, `reviewedAt: null`, `sourceCheckedBy: null` in all 49 | ✓ | |
| Hashes | Recomputed `sha256` of each `content/lessons/<id>.md`: 49/49 equal `contentHash` (CT-9 agrees) | ✓ | |
| §6.4 references | 1.1 sources: "Sahih al-Bukhari 6464; Sahih Muslim 121; Quran 2:185, 2:286, 31:15"; 1.2: "Quran 51:56, 2:30–31, 2:37, 6:164, 30:30, 16:36, 33:40, 67:2; Sahih al-Bukhari 1385". Both byte-identical to 09 §6.4 | ✓ | |
| Approval or scholar-review markers anywhere in `content/`, `docs/review-packets/`, the pack | none | ✓ | |
| 1.2 `notes` "References cited in the text" omits Quran 2:37 and 33:40 | `tools/build_content/reviews.py:40` `_QURAN_REF` only matches references prefixed "Quran ", so the second reference in "Quran 2:30–31, 2:37" and "Quran 16:36; 33:40" is missed (`quran.py` `_CITATION` already handles this form) | change | |
| 23 records still say "pinned snapshot pending (G0-29)" | The snapshot is pinned; the line is stale in the records and in the shipped pack (each lesson carries its `review` object) | change | |
| The source line "Quran English: our own renderings, source-checked by code-reviewer and approved by Josh" | Copied from 09 §6.1 as policy, but it reads as done, and it ships inside every lesson's `review` object in the pack while status is `pending`. Suggest "to be source-checked … and approved by Josh" | change | |
| Check-ins (and the Prayer-tab copy that backs 3.7's answers) are not covered by any ReviewRecord hash | CT-9 hashes lesson files only (`checks.py:360`), so a changed `answer:` in `content/checkins/*.yaml` would pass CI. Must be closed before any check-in is approved (blocker a) | change | |

## 7. Arabic outside `quran` blocks (outside CT-4): TODO(content) list for Josh

**Method.** Every string in the pack containing an Arabic letter (the U+FDFA salawat ligature used in English copy ignored) was listed with its path. Each was searched, letters only, against the whole Tanzil text (6,236 ayas): a full-passage hit means Quran text; a short hit (two to four words) is a formula that also occurs in the Quran. "Backed in repo" means a pinned, reviewed source file in this repo holds the text; today only `content/sources/quran-uthmani.json` qualifies. No duʿaʾ snapshot from islamicapi.com is in the repo (09 §6.1 names it as the duʿaʾ source). The doc's own 29 Nov notes (09 §6.2) are quoted as context, not as a source.

**Quran text in `phrase` blocks and elsewhere**

| Where | Arabic (first words) | What it is | Backed in repo | Reviewer | Josh |
|---|---|---|---|---|---|
| 2.2 b3 `phrase` | قُلۡ هُوَ ٱللَّهُ أَحَدٌ … | Quran 112, whole surah | Bytes equal the snapshot (joined with the separator), but CT-4 does not check it | question: make it a `quran` block? | |
| 3.5 b4 step 2 `phrase` | بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ … | Quran 1 (al-Fatihah), whole | Bytes equal the snapshot; not checked by CT-4 | question | |
| 3.5 b4 step 3 `phrase` | قُلۡ هُوَ ٱللَّهُ أَحَدٌ … | Quran 112, whole | Bytes equal the snapshot; not checked by CT-4 | question | |
| 6.3 b8 `phrase`, source "Chapter 97 · Al-Qadr" | إِنَّآ أَنزَلۡنَٰهُ فِي لَيۡلَةِ … | Quran 97, whole | **No**: 97 is not in the snapshot. Against quranenc 97 (fetched for comparison only) it differs by one tatweel: prototype ٱلۡمَلَـٰٓئِكَةُ `U+0671 U+0644 U+06E1 U+0645 U+064E U+0644 U+064E U+0640 U+0670 U+0653 U+0626 U+0650 U+0643 U+064E U+0629 U+064F`, quranenc ٱلۡمَلَٰٓئِكَةُ `U+0671 U+0644 U+06E1 U+0645 U+064E U+0644 U+064E U+0670 U+0653 U+0626 U+0650 U+0643 U+064E U+0629 U+064F`. Letters equal | question (blocker b) | |
| 7.8 b22 `phrase`, no transliteration | ٱلْحَمْدُ لِلَّهِ رَبِّ ٱلْعَٰلَمِينَ | The words of Quran 1:2, used as a closing phrase | Letters equal snapshot 1:2 ٱلۡحَمۡدُ لِلَّهِ رَبِّ ٱلۡعَٰلَمِينَ, encoding differs (first word `U+0671 U+0644 U+0652 U+062D U+064E U+0645 U+0652 U+062F U+064F` against `U+0671 U+0644 U+06E1 U+062D U+064E U+0645 U+06E1 U+062F U+064F`). Not checked by CT-4; CT-5 already reports the missing transliteration | question: Quran (cite 1:2) or a phrase of praise? | |
| `opening.bismillah` (String Catalog, 09 §7.1 "founder-approved") | بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ | The words of Quran 1:1 | Letters equal snapshot 1:1 بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ, encoding differs (`U+0628 U+0650 U+0633 U+0652 U+0645 U+0650` against `U+0628 U+0650 U+0633 U+06E1 U+0645 U+0650`). Matches 09 §7.1 byte for byte | question: keep the approved Opening bytes, or use the snapshot's? | |

**Duʿaʾ, dhikr and recited formulas**

| Where | Arabic (first words) | What it is | Reference in the lesson | Backed in repo | Reviewer | Josh |
|---|---|---|---|---|---|---|
| 2.1 b1 | أَشْهَدُ أَنْ لَا إِلَٰهَ … | The shahadah | none | no | question | |
| 2.2 b8 | لَا حَوْلَ وَلَا قُوَّةَ … | Dhikr (hawqalah) | none | no | question | |
| 2.5 b8 | أَعُوذُ بِٱللَّهِ مِنَ ٱلشَّيْطَانِ … | Seeking refuge (istiʿadhah) | none | no | question | |
| 3.3 b7 | أَشْهَدُ أَنْ لَا إِلَٰهَ … | Duʿaʾ after wudu | "Sahih Muslim 234 · via islamicapi.com" | no islamicapi snapshot in repo (PRD §6.7 says "text bundled from islamicapi.com dua 170") | question | |
| 3.5 b4 steps 1 and 9 | ٱللَّهُ أَكْبَرُ | Takbir | none | no | question | |
| 3.5 b4 step 4 | سُبْحَانَ رَبِّيَ ٱلْعَظِيمِ | Said in bowing | none | no | question | |
| 3.5 b4 step 5 (two phrases) | سَمِعَ ٱللَّهُ لِمَنْ حَمِدَهُ / رَبَّنَا لَكَ ٱلْحَمْدُ | Said rising from bowing | none | no | question | |
| 3.5 b4 steps 6 and 8 | سُبْحَانَ رَبِّيَ ٱلْأَعْلَىٰ | Said in prostration | none | no | question | |
| 3.5 b4 step 7 | رَبِّ ٱغْفِرْ لِي وَٱرْحَمْنِي | Between prostrations | none | no | question | |
| 3.5 b4 step 10 | ٱلتَّحِيَّاتُ لِلَّهِ ٱلزَّاكِيَاتُ لِلَّهِ … | Tashahhud | none (09 §6.2: "Maliki tashahhud matches Muwatta Malik 3:56 (ʿUmar)") | no | question | |
| 3.5 b4 step 11 | ٱللَّهُمَّ صَلِّ عَلَىٰ مُحَمَّدٍ … | The Abrahamic prayer (salawat) | none | no | question | |
| 3.5 b4 step 12 | ٱلسَّلَامُ عَلَيْكُمْ وَرَحْمَةُ ٱللَّهِ | Closing greeting | none | no | question | |
| 3.6 b7 | ٱللَّهُمَّ إِنَّا نَسْتَعِينُكَ وَنَسْتَغْفِرُكَ … | Qunut (Maliki) | none (09 §6.2: "checked against Bewley's Maliki text; one phrase fixed") | no | question | |
| 3.6 b9 | ٱللَّهُ أَكْبَرُ ×٤ ۝ … | Adhan (repeat counts are written inside the Arabic line as a multiplication sign and an Arabic-Indic digit) | none (09 §6.2: "the adhan shown is the Hanafi/Hanbali form") | no | question | |
| 3.6 b12 | ٱللَّهُ أَكْبَرُ ×٢ ۝ … | Iqamah (repeat counts written the same way) | none | no | question | |
| 3.11 b7 | لَبَّيْكَ ٱللَّهُمَّ لَبَّيْكَ ۝ … | Talbiyah | none | no | question | |
| 3.12 b18 to b22 | سُبْحَانَ ٱللَّهِ · ٱلْحَمْدُ لِلَّهِ · لَا إِلَٰهَ إِلَّا ٱللَّهُ · ٱللَّهُ أَكْبَرُ · أَسْتَغْفِرُ ٱللَّهَ | Five dhikr formulas | none (Quran 33:41 cited nearby for dhikr in general) | no | question | |
| 3.12 b23, 5.2 b8 | ٱللَّهُمَّ صَلِّ وَسَلِّمْ عَلَىٰ … | Short salawat | none | no | question | |
| 5.2 b6 | ٱللَّهُمَّ صَلِّ عَلَىٰ مُحَمَّدٍ … | The Abrahamic prayer (same as 3.5 step 11) | none | no | question | |
| 6.4 b12 | ٱللَّهُ أَكْبَرُ ٱللَّهُ أَكْبَرُ … | ʿId takbir | none (09 §6.2: "ʿId takbir: Maliki formula"; §6.1: Mukhtasar Ibn ʿAbd al-Hakam) | no | question | |
| 7.5 b3 | ٱلسَّلَامُ عَلَيْكُمْ ۝ وَعَلَيْكُمُ … | Greeting and reply | none | no | question | |
| 7.5 b15 to b21 | ٱلْحَمْدُ لِلَّهِ ٱلَّذِي أَحْيَانَا … · بِٱسْمِكَ ٱللَّهُمَّ أَمُوتُ وَأَحْيَا · بِسْمِ ٱللَّهِ تَوَكَّلْتُ عَلَى … · ٱللَّهُمَّ إِنِّي أَعُوذُ بِكَ … · غُفْرَانَكَ · بِسْمِ ٱللَّهِ · ٱلْحَمْدُ لِلَّهِ | Seven daily duʿaʾs (waking, sleeping, leaving home, bathroom in and out, eating) | none (09 §6.2: "Daily duʿaʾs: Bukhari 6324, 142; Abu Dawud 5095, 30", four references for seven phrases, not mapped) | no | question | |

**Terms and names (not Quran or duʿaʾ)**

| Where | Arabic | What it is | Reviewer | Josh |
|---|---|---|---|---|
| 1.3 b3 `terms` | إسلام / إيمان / إحسان | Three terms | ✓ (term) | |
| 2.4 b7 `phrase` "First two Names" | ٱلرَّحْمَٰنُ ۝ ٱلرَّحِيمُ | Two Divine Names, nominative, joined with ۝ (the end-of-ayah sign) although they are not two verses | question: separator | |
| `imams` | أبو حنيفة / مالك بن أنس / الشافعي / أحمد بن حنبل | Names of the four imams | ✓ (names) | |
| `heart.states` | ٱلْحَمْدُ لِلَّهِ / أَسْتَغْفِرُ ٱللَّهَ / ٱلشُّكْرُ لِلَّهِ / لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِٱللَّهِ | Short formulas on the Heart page | question (no reference) | |
| `words` (58), `names` (99) | not listed | Terms and the 99 Names (`names.yaml` records islamicapi.com asma-ul-husna as its source; no snapshot of the API response is in the repo) | question (source file) | |

**Question on the separator.** U+06DD is the end-of-ayah sign. The prototype also uses it between lines that are not Quran (2.1 shahadah, 2.4 names, 3.6 adhan and iqamah, 3.11 talbiyah, 6.4 takbir, 7.5 greeting). A reader may take those lines for verses. Josh decides whether to keep it there.

## 8. Arabic preview samples in `UsoolUI`

| Sample (file) | Source | Byte-identical to source | Reviewer | Josh |
|---|---|---|---|---|
| `bismillah` (`Previews/PreviewSamples.swift`) | `prototype/Splash.dc.html` | yes (also equals 09 §7.1 `opening.bismillah`) | ✓ | |
| `asr` | `prototype/Home.dc.html` | yes | ✓ | |
| `takbir` | `prototype/Prayer.dc.html` | yes | ✓ | |
| `longVerses` (al-Fatihah) | `prototype/Prayer.dc.html` | yes; also equals the snapshot's surah 1 joined with the separator | ✓ | |
| `duaArabic`, `duaTransliteration`, `duaEnglish`, `duaSource` (`Previews/BlockPreviewSamples.swift`) | `prototype/Wudu.dc.html` | yes | ✓ | |
| `ikhlasArabic` and its heading, transliteration and English lines | `prototype/Quran3.dc.html` | yes; Arabic also equals the snapshot's surah 112 | ✓ | |
| `takbirTransliteration`, `takbirEnglish`, `fatihahTransliteration`, `fatihahEnglish` | `prototype/Prayer.dc.html` | yes, every line | ✓ | |
| `quoteText`, `quoteReference` (Quran 62:9 English) | `prototype/Year2.dc.html` | yes | ✓ | |

**Where they are used.** Both files are wrapped in `#if DEBUG`. Uses: `#Preview` blocks inside `#if DEBUG` in `ArabicText`, `PhraseBlock`, `QuranBlock`, `QuoteBlock`, `SchoolDiffCard`, `SchoolFooter`; the component catalog (`Catalog/CatalogPages.swift`, `Catalog/BlockCatalogPages.swift`, both `#if DEBUG`), reached only through `ios/Usool/Debug/DebugLaunch.swift` (`#if DEBUG`, launch argument `-componentCatalog`); and `UsoolUIComponentTests`. A Release build cannot reference them.

| Point | Finding | Reviewer | Josh |
|---|---|---|---|
| CLAUDE.md rule 1 ("Lesson text lives in `content/`, never in Swift"; Arabic never typed) | The bytes were not typed (they match the prototype exactly) and never ship, so in my reading they are test fixtures, not lesson text. But they are Quran and duʿaʾ text in Swift | question: accept as DEBUG fixtures, or load previews from the pack | |
| "Copied by script" | No script that writes these files is committed, and no test ties them to their source, so a later edit would not be caught | change: add a test (owner swiftui-builder or test-runner) that each sample equals its frame or snapshot bytes, or generate them from the pack | |

## 9. String Catalogs against 09 §7

**Method.** I parsed `ios/Usool/Resources/Localizable.xcstrings` (95 keys) and `InfoPlist.xcstrings` (2 keys) and searched for each value in 09 §7 as an exact substring; then listed every backticked key in §7 that has no catalog entry, and every value that stops before the end of its doc line.

| Check | Result | Reviewer | Josh |
|---|---|---|---|
| `opening.dedication` | Byte-identical to 09 §7.1: "This app is built as a form of **Sadaqah** on behalf of the Rehman family, please keep them in your dua." (104 bytes each, Markdown bold kept; the Opening view must render it as bold, not show the asterisks) | ✓ | |
| Other `opening.*` (bismillah, sadaqahJariyah, begin, firstTime, loadingLabel) | byte-identical | ✓ (bismillah: see item 7) | |
| All 95 + 2 values | each is a verbatim substring of 09 §7; no em dashes | ✓ | |
| `NSLocationWhenInUseUsageDescription`, `NSFaceIDUsageDescription` | byte-identical to §7.5 | ✓ | |
| Key prefix | Six keys are `today.today.prayerDesc.*` (`Localizable.xcstrings:829` onward); 09 §7.4 names them `today.prayerDesc.*`. Cause: `tools/build_content/strings_import.py:106` prepends the section prefix to a group that already carries it | change | |
| Builder's TODO list (14 keys: `empty.circleNoPartners.action`, `empty.mentor.action`, `empty.noLocation.action`, `empty.pathDone.body`, `notifications.prayerBegun.body`, `settings.privacy.analytics`, `today.continueKicker`, `today.greeting`, `today.ihsan`, `today.iman`, `today.islam`, `welcome.startQuestion.months`, `.new`, `.refresh`) | Correct as far as it goes, but several of these are written in the doc and only contain a literal " · " (for example `today.greeting` "Assalamu alaykum · {hijriDay} {hijriMonth}", `today.continueKicker`, `notifications.prayerBegun.body`), so "unwritten" is inaccurate | change | |
| Dropped with no report | Welcome school notes (09 §7.2 `unsure`, `maliki`, `hanafi` / `shafii` / `hanbali`, under "School notes:" at `docs/09-content-spec.md:457`); all §7.9 section labels ("Prayer times", "Location", "Calculation method", "ʿAsr time" options, reminders, "Quiet hours", "Learning", …, "Version {v}") | change | |
| Variants cut with no report | `permissions.faceID.settingLabel` keeps "Lock my notes with Face ID" and drops the Touch ID and passcode variants; `today.essentialsDoneBody` drops the no-intention variant; `settings.privacy.reset.confirm` drops the buttons "Reset everything" / "Cancel"; `circle.nearYou.circle` drops the row format "{name} · {time}" | change | |
| Placeholders | Values keep `{n}`, `{prayer}`, `{time}` as literal text; String Catalog substitution needs format specifiers or code-side replacement (for whoever wires the views) | change | |

<!-- g1-31:start (written by tools/source_check; rerun it instead of editing) -->
## 10. The 99 Names and the duʿaʾ texts against the islamicapi.com recordings (G1-31)

**Compared.**

- `content/names.yaml` (99 names) against `api/tests/fixtures/islamicapi/asma-ul-husna__language=en.json` (99 names, sha256 `2368db396e58bc91676ad693e37d15739b72d6a01e1b428e207ccd586f25d7fa`).
- 46 phrases (42 in `phrase` blocks and steps of `content/lessons/*.md`, 4 in `content/heart.yaml`) against `api/tests/fixtures/islamicapi/dua__lang=en__type=translation.json` (1001 entries, 906 with Arabic, sha256 `69f0225032e9043334aac513ca7dd99243e0166e52bcad1eff7c00510a518e0f`).
- `api/tests/fixtures/islamicapi/dua__dua_id=170__lang=en__type=translation.json` (sha256 `2c0bfef62be82282e01a611aa5c366000b385e5bec64d18e838a814300eb25e4`): its `arabic` is the same codepoints as entry 170 of the list, so the list is used throughout.

**Method.** `tools/source_check` (`cd tools && uv run python -m source_check`) read `content/` through the content loader and the recordings as committed, and compared each pair of strings codepoint for codepoint. Nothing was normalised: two strings that render alike but are encoded differently are listed as different. "At" counts codepoints from 0 in the content string. A Name is paired with the recorded name of the same number. Content gives no entry number for a phrase, so each phrase was looked up in the recording by a letters-only key (canonical decomposition, codepoints of category Lo only, alef wasla read as alef). The key only finds entries to compare with and hides hamza and vowel differences, so it never decides a match: "match" means an entry whose `arabic` is codepoint-identical. Every Arabic string below was copied by the script from the file named beside it; none was typed.

### 10.1 The 99 Names: Arabic

**83 of 99 codepoint-identical.** `content/names.yaml` `ar` against the recording's `name`, paired by number.

| Key | Content `ar` | Recording `name` | Result | Differing codepoints |
|---|---|---|---|---|
| n: 1 | الرَّحْمَنُ | الرَّحْمَنُ | match |  |
| n: 2 | الرَّحِيمُ | الرَّحِيمُ | match |  |
| n: 3 | الْمَلِكُ | الْمَلِكُ | match |  |
| n: 4 | الْقُدُّوسُ | الْقُدُّوسُ | match |  |
| n: 5 | السَّلَامُ | السَّلاَمُ | differs | content U+064E, recording nothing (at 6)<br>content nothing, recording U+064E (at 8) |
| n: 6 | الْمُؤْمِنُ | الْمُؤْمِنُ | match |  |
| n: 7 | الْمُهَيْمِنُ | الْمُهَيْمِنُ | match |  |
| n: 8 | الْعَزِيزُ | الْعَزِيزُ | match |  |
| n: 9 | الْجَبَّارُ | الْجَبَّارُ | match |  |
| n: 10 | الْمُتَكَبِّرُ | الْمُتَكَبِّرُ | match |  |
| n: 11 | الْخَالِقُ | الْخَالِقُ | match |  |
| n: 12 | الْبَارِئُ | الْبَارِئُ | match |  |
| n: 13 | الْمُصَوِّرُ | الْمُصَوِّرُ | match |  |
| n: 14 | الْغَفَّارُ | الْغَفَّارُ | match |  |
| n: 15 | الْقَهَّارُ | الْقَهَّارُ | match |  |
| n: 16 | الْوَهَّابُ | الْوَهَّابُ | match |  |
| n: 17 | الرَّزَّاقُ | الرَّزَّاقُ | match |  |
| n: 18 | الْفَتَّاحُ | الْفَتَّاحُ | match |  |
| n: 19 | الْعَلِيمُ | اَلْعَلِيْمُ | differs | content nothing, recording U+064E (at 1)<br>content nothing, recording U+0652 (at 8) |
| n: 20 | الْقَابِضُ | الْقَابِضُ | match |  |
| n: 21 | الْبَاسِطُ | الْبَاسِطُ | match |  |
| n: 22 | الْخَافِضُ | الْخَافِضُ | match |  |
| n: 23 | الرَّافِعُ | الرَّافِعُ | match |  |
| n: 24 | الْمُعِزُّ | الْمُعِزُّ | match |  |
| n: 25 | الْمُذِلُّ | المُذِلُّ | differs | content U+0652, recording nothing (at 2) |
| n: 26 | السَّمِيعُ | السَّمِيعُ | match |  |
| n: 27 | الْبَصِيرُ | الْبَصِيرُ | match |  |
| n: 28 | الْحَكَمُ | الْحَكَمُ | match |  |
| n: 29 | الْعَدْلُ | الْعَدْلُ | match |  |
| n: 30 | اللَّطِيفُ | اللَّطِيفُ | match |  |
| n: 31 | الْخَبِيرُ | الْخَبِيرُ | match |  |
| n: 32 | الْحَلِيمُ | الْحَلِيمُ | match |  |
| n: 33 | الْعَظِيمُ | الْعَظِيمُ | match |  |
| n: 34 | الْغَفُورُ | الْغَفُورُ | match |  |
| n: 35 | الشَّكُورُ | الشَّكُورُ | match |  |
| n: 36 | الْعَلِيُّ | الْعَلِيُّ | match |  |
| n: 37 | الْكَبِيرُ | الْكَبِيرُ | match |  |
| n: 38 | الْحَفِيظُ | الْحَفِيظُ | match |  |
| n: 39 | الْمُقِيتُ | المُقيِت | differs | content U+0652, recording nothing (at 2)<br>content U+0650, recording nothing (at 6)<br>content nothing, recording U+0650 (at 8)<br>content U+064F, recording nothing (at 9) |
| n: 40 | الْحَسِيبُ | الْحسِيبُ | differs | content U+064E, recording nothing (at 4) |
| n: 41 | الْجَلِيلُ | الْجَلِيلُ | match |  |
| n: 42 | الْكَرِيمُ | الْكَرِيمُ | match |  |
| n: 43 | الرَّقِيبُ | الرَّقِيبُ | match |  |
| n: 44 | الْمُجِيبُ | الْمُجِيبُ | match |  |
| n: 45 | الْوَاسِعُ | الْوَاسِعُ | match |  |
| n: 46 | الْحَكِيمُ | الْحَكِيمُ | match |  |
| n: 47 | الْوَدُودُ | الْوَدُودُ | match |  |
| n: 48 | الْمَجِيدُ | الْمَجِيدُ | match |  |
| n: 49 | الْبَاعِثُ | الْبَاعِثُ | match |  |
| n: 50 | الشَّهِيدُ | الشَّهِيدُ | match |  |
| n: 51 | الْحَقُّ | الْحَقُّ | match |  |
| n: 52 | الْوَكِيلُ | الْوَكِيلُ | match |  |
| n: 53 | الْقَوِيُّ | الْقَوِيُّ | match |  |
| n: 54 | الْمَتِينُ | الْمَتِينُ | match |  |
| n: 55 | الْوَلِيُّ | الْوَلِيُّ | match |  |
| n: 56 | الْحَمِيدُ | الْحَمِيدُ | match |  |
| n: 57 | الْمُحْصِي | الْمُحْصِي | match |  |
| n: 58 | الْمُبْدِئُ | الْمُبْدِئُ | match |  |
| n: 59 | الْمُعِيدُ | الْمُعِيدُ | match |  |
| n: 60 | الْمُحْيِي | الْمُحْيِي | match |  |
| n: 61 | الْمُمِيتُ | اَلْمُمِيتُ | differs | content nothing, recording U+064E (at 1) |
| n: 62 | الْحَيُّ | الْحَيُّ | match |  |
| n: 63 | الْقَيُّومُ | الْقَيُّومُ | match |  |
| n: 64 | الْوَاجِدُ | الْوَاجِدُ | match |  |
| n: 65 | الْمَاجِدُ | الْمَاجِدُ | match |  |
| n: 66 | الْوَاحِدُ | الْواحِدُ | differs | content U+064E, recording nothing (at 4) |
| n: 67 | الْأَحَدُ | اَلاَحَدُ | differs | content nothing, recording U+064E (at 1)<br>content U+0652 U+0623, recording U+0627 (at 2) |
| n: 68 | الصَّمَدُ | الصَّمَدُ | match |  |
| n: 69 | الْقَادِرُ | الْقَادِرُ | match |  |
| n: 70 | الْمُقْتَدِرُ | الْمُقْتَدِرُ | match |  |
| n: 71 | الْمُقَدِّمُ | الْمُقَدِّمُ | match |  |
| n: 72 | الْمُؤَخِّرُ | الْمُؤَخِّرُ | match |  |
| n: 73 | الْأَوَّلُ | الأوَّلُ | differs | content U+0652, recording nothing (at 2)<br>content U+064E, recording nothing (at 4) |
| n: 74 | الْآخِرُ | الآخِرُ | differs | content U+0652, recording nothing (at 2) |
| n: 75 | الظَّاهِرُ | الظَّاهِرُ | match |  |
| n: 76 | الْبَاطِنُ | الْبَاطِنُ | match |  |
| n: 77 | الْوَالِي | الْوَالِي | match |  |
| n: 78 | الْمُتَعَالِي | الْمُتَعَالِي | match |  |
| n: 79 | الْبَرُّ | الْبَرُّ | match |  |
| n: 80 | التَّوَّابُ | التَّوَابُ | differs | content U+0651, recording nothing (at 7) |
| n: 81 | الْمُنْتَقِمُ | الْمُنْتَقِمُ | match |  |
| n: 82 | الْعَفُوُّ | العَفُوُّ | differs | content U+0652, recording nothing (at 2) |
| n: 83 | الرَّؤُوفُ | الرَّؤُوفُ | match |  |
| n: 84 | مَالِكُ الْمُلْكِ | مَالِكُ الْمُلْكِ | match |  |
| n: 85 | ذُو الْجَلَالِ وَالْإِكْرَامِ | ذُوالْجَلاَلِ وَالإكْرَامِ | differs | content U+0020, recording nothing (at 3)<br>content U+064E, recording nothing (at 10)<br>content nothing, recording U+064E (at 12)<br>content U+0652, recording nothing (at 19)<br>content U+0650, recording nothing (at 21) |
| n: 86 | الْمُقْسِطُ | الْمُقْسِطُ | match |  |
| n: 87 | الْجَامِعُ | الْجَامِعُ | match |  |
| n: 88 | الْغَنِيُّ | الْغَنِيُّ | match |  |
| n: 89 | الْمُغْنِي | الْمُغْنِي | match |  |
| n: 90 | الْمَانِعُ | اَلْمَانِعُ | differs | content nothing, recording U+064E (at 1) |
| n: 91 | الضَّارُّ | الضَّارَّ | differs | content U+064F, recording U+064E (at 7) |
| n: 92 | النَّافِعُ | النَّافِعُ | match |  |
| n: 93 | النُّورُ | النُّورُ | match |  |
| n: 94 | الْهَادِي | الْهَادِي | match |  |
| n: 95 | الْبَدِيعُ | الْبَدِيعُ | match |  |
| n: 96 | الْبَاقِي | اَلْبَاقِي | differs | content nothing, recording U+064E (at 1) |
| n: 97 | الْوَارِثُ | الْوَارِثُ | match |  |
| n: 98 | الرَّشِيدُ | الرَّشِيدُ | match |  |
| n: 99 | الصَّبُورُ | الصَّبُورُ | match |  |

### 10.2 The 99 Names: transliteration and English name

**Transliteration: 0 of 99 identical. English name: 93 of 99 identical.** `translit` against `transliteration`, `en` against `translation`.

| Key | Content `translit` | Recording `transliteration` | Result | Content `en` | Recording `translation` | Result |
|---|---|---|---|---|---|---|
| n: 1 | Ar-Rahmaan | Ar Rahmaan | differs | The Most Merciful | The Most Merciful | match |
| n: 2 | Ar-Raheem | Ar Raheem | differs | The Most Compassionate | The Most Compassionate | match |
| n: 3 | Al-Malik | Al Malik | differs | The King | The King | match |
| n: 4 | Al-Quddus | Al Quddus | differs | The Most Holy | The Most Holy | match |
| n: 5 | As-Salaam | As Salaam | differs | The Source of Peace | The Source of Peace | match |
| n: 6 | Al-Mu'min | Al Mu'min | differs | The Guardian of Faith | The Guardian of Faith | match |
| n: 7 | Al-Muhaymin | Al Muhaymin | differs | The Guardian | The Guardian | match |
| n: 8 | Al-Azeez | Al Azeez | differs | The Almighty | The Almighty | match |
| n: 9 | Al-Jabbaar | Al Jabbaar | differs | The Compeller | The Compeller | match |
| n: 10 | Al-Mutakabbir | Al Mutakabbir | differs | The Supreme | The Supreme | match |
| n: 11 | Al-Khaaliq | Al Khaaliq | differs | The Creator | The Creator | match |
| n: 12 | Al-Baari | Al Baari | differs | The Maker of Order | The Maker of Order | match |
| n: 13 | Al-Musawwir | Al Musawwir | differs | The Shaper of Beauty | The Shaper of Beauty | match |
| n: 14 | Al-Ghaffaar | Al Ghaffaar | differs | The Forgiving | The Forgiving | match |
| n: 15 | Al-Qahhaar | Al Qahhaar | differs | The Subduer | The Subduer | match |
| n: 16 | Al-Wahhaab | Al Wahhaab | differs | The Bestower | The Bestower | match |
| n: 17 | Ar-Razzaaq | Ar Razzaaq | differs | The Provider | The Provider | match |
| n: 18 | Al-Fattaah | Al Fattaah | differs | The Opener | The Opener | match |
| n: 19 | Al-'Aleem | Al 'Aleem | differs | The All-Knowing | The All-Knowing | match |
| n: 20 | Al-Qaabid | Al Qaabid | differs | The Constrictor | The Constrictor | match |
| n: 21 | Al-Baasit | Al Baasit | differs | The Expander | The Expander | match |
| n: 22 | Al-Khaafid | Al Khaafid | differs | The Abaser | The Abaser | match |
| n: 23 | Ar-Raafi' | Ar Raafi' | differs | The Exalter | The Exalter | match |
| n: 24 | Al-Mu'iz | Al Mu'iz | differs | The Bestower of Honour | The Bestower of Honour | match |
| n: 25 | Al-Mudhil | Al Mudhil | differs | The Humiliator | The Humiliator | match |
| n: 26 | As-Samee' | As Samee' | differs | The All-Hearing | The All-Hearing | match |
| n: 27 | Al-Baseer | Al Baseer | differs | The All-Seeing | The All-Seeing | match |
| n: 28 | Al-Hakam | Al Hakam | differs | The Judge | The Judge | match |
| n: 29 | Al-'Adl | Al 'Adl | differs | The Just | The Just | match |
| n: 30 | Al-Lateef | Al Lateef | differs | The Subtle One | The Subtle One | match |
| n: 31 | Al-Khabeer | Al Khabeer | differs | The All-Aware | The All-Aware | match |
| n: 32 | Al-Haleem | Al Haleem | differs | The Forbearing | The Forbearing | match |
| n: 33 | Al-'Azeem | Al 'Azeem | differs | The Magnificent | The Magnificent | match |
| n: 34 | Al-Ghafoor | Al Ghafoor | differs | The Great Forgiver | The Great Forgiver | match |
| n: 35 | Ash-Shakoor | Ash Shakoor | differs | The Rewarder of Thankfulness | The Rewarder of Thankfulness | match |
| n: 36 | Al-'Aliyy | Al 'Aliyy | differs | The Most High | The Most High | match |
| n: 37 | Al-Kabeer | Al Kabeer | differs | The Most Great | The Most Great | match |
| n: 38 | Al-Hafeez | Al Hafeez | differs | The Preserver | The Preserver | match |
| n: 39 | Al-Muqeet | Al Muqeet | differs | The Nourisher | The Nourisher | match |
| n: 40 | Al-Haseeb | Al Haseeb | differs | The Reckoner | The Reckoner | match |
| n: 41 | Al-Jaleel | Al Jaleel | differs | The Majestic | The Majestic | match |
| n: 42 | Al-Kareem | Al Kareem | differs | The Generous | The Generous | match |
| n: 43 | Ar-Raqeeb | Ar Raqeeb | differs | The Watchful One | The Watchful One | match |
| n: 44 | Al-Mujeeb | Al Mujeeb | differs | The Responder to Prayer | The Responder to Prayer | match |
| n: 45 | Al-Waasi' | Al Waasi' | differs | The All-Encompassing | The All-Encompassing | match |
| n: 46 | Al-Hakeem | Al Hakeem | differs | The Perfectly Wise | The Perfectly Wise | match |
| n: 47 | Al-Wadood | Al Wudood | differs | The Loving One | The Loving One | match |
| n: 48 | Al-Majeed | Al Majeed | differs | The Most Glorious One | The Most Glorious One | match |
| n: 49 | Al-Baa'ith | Al Baa'ith | differs | The Resurrector | The Resurrector | match |
| n: 50 | Ash-Shaheed | Ash Shaheed | differs | The Witness | The Witness | match |
| n: 51 | Al-Haqq | Al Haqq | differs | The Truth | The Truth | match |
| n: 52 | Al-Wakeel | Al Wakeel | differs | The Trustee | The Trustee | match |
| n: 53 | Al-Qawiyy | Al Qawiyy | differs | The Possessor of All Strength | The Possessor of all strength | differs |
| n: 54 | Al-Mateen | Al Mateen | differs | The Forceful | The Forceful | match |
| n: 55 | Al-Waliyy | Al Waliyy | differs | The Protector | The Protector | match |
| n: 56 | Al-Hameed | Al Hameed | differs | The Praiseworthy | The Praiseworthy | match |
| n: 57 | Al-Muhsi | Al Muhsi | differs | The Reckoner | The Reckoner | match |
| n: 58 | Al-Mubdi | Al Mubdi | differs | The Originator | The Originator | match |
| n: 59 | Al-Mu'eed | Al Mu'eed | differs | The Restorer | The Restorer | match |
| n: 60 | Al-Muhyi | Al Muhiy | differs | The Giver of Life | The Giver of Life | match |
| n: 61 | Al-Mumeet | Al Mumeet | differs | The Bringer of Death | The Bringer of Death | match |
| n: 62 | Al-Hayy | Al Haiyy | differs | The Ever-Living | The Ever-Living | match |
| n: 63 | Al-Qayyoom | Al Qayyoom | differs | The Self-Sustaining | The Self-Sustaining | match |
| n: 64 | Al-Waajid | Al Waajid | differs | The Finder | The Finder | match |
| n: 65 | Al-Maajid | Al Maajid | differs | The Most Glorious | The Most Glorious | match |
| n: 66 | Al-Waahid | Al Waahid | differs | The Only One | The Only One | match |
| n: 67 | Al-Ahad | Al Ahad | differs | The Unique | The Unique | match |
| n: 68 | As-Samad | As Samad | differs | The Eternal | The Eternal | match |
| n: 69 | Al-Qaadir | Al Qaadir | differs | The Capable | The Capable | match |
| n: 70 | Al-Muqtadir | Al Muqtadir | differs | The Creator of All Power | The Creator of all power | differs |
| n: 71 | Al-Muqaddim | Al Muqaddim | differs | The Expediter | The Expediter | match |
| n: 72 | Al-Mu'akhkhir | Al Mu'akhir | differs | The Delayer | The Delayer | match |
| n: 73 | Al-Awwal | Al Awwal | differs | The First | The First | match |
| n: 74 | Al-Aakhir | Al Aakhir | differs | The Last | The Last | match |
| n: 75 | Az-Zaahir | Az Zaahir | differs | The Manifest | The Manifest | match |
| n: 76 | Al-Baatin | Al Baatin | differs | The Hidden | The Hidden | match |
| n: 77 | Al-Waali | Al Waali | differs | The Governor | The Governor | match |
| n: 78 | Al-Muta'ali | Al Muta'ali | differs | The Self-Exalted | The Self Exalted | differs |
| n: 79 | Al-Barr | Al Barr | differs | The Source of All Goodness | The Source of All Goodness | match |
| n: 80 | At-Tawwaab | At Tawwaab | differs | The Acceptor of Repentance | The Acceptor of Repentance | match |
| n: 81 | Al-Muntaqim | Al Muntaqim | differs | The Avenger | The Avenger | match |
| n: 82 | Al-'Afuww | Al Afuww | differs | The Pardoner | The Pardoner | match |
| n: 83 | Ar-Ra'oof | Ar Ra'oof | differs | The Most Kind | The Most Kind | match |
| n: 84 | Maalik-ul-Mulk | Maalik Ul Mulk | differs | Master of the Kingdom | Master of the Kingdom | match |
| n: 85 | Dhul-Jalaali wal-Ikraam | Dhu Al Jalaali Wa Al Ikraam | differs | Lord of Majesty and Bounty | Lord of Majesty and Bounty | match |
| n: 86 | Al-Muqsit | Al Muqsit | differs | The Equitable | The Equitable | match |
| n: 87 | Al-Jaami' | Al Jaami' | differs | The Gatherer | The Gatherer | match |
| n: 88 | Al-Ghaniyy | Al Ghaniyy | differs | The Self-Sufficient | The Self-Sufficient | match |
| n: 89 | Al-Mughni | Al Mughi | differs | The Enricher | The Enricher | match |
| n: 90 | Al-Maani' | Al Maani' | differs | The Preventer of Harm | The Preventer of harm | differs |
| n: 91 | Ad-Daarr | Ad Daaarr | differs | The Distresser | The Harmer | differs |
| n: 92 | An-Naafi' | An Naafi' | differs | The Benefactor | The Benefactor | match |
| n: 93 | An-Noor | An Noor | differs | The Light | The Light | match |
| n: 94 | Al-Haadi | Al Haadi | differs | The Guide | The Guider | differs |
| n: 95 | Al-Badee' | Al Badi' | differs | The Incomparable Originator | The Incomparable Originator | match |
| n: 96 | Al-Baaqi | Al Baaqi | differs | The Everlasting One | The Everlasting One | match |
| n: 97 | Al-Waarith | Al Waarith | differs | The Inheritor | The Inheritor | match |
| n: 98 | Ar-Rasheed | Ar Rasheed | differs | The Most Righteous Guide | The Most Righteous Guide | match |
| n: 99 | As-Saboor | As Saboor | differs | The Patient One | The Patient One | match |

### 10.3 The 99 Names: meanings

**1 of 99 identical.** `meaning` against the recording's `meaning`.

<details><summary>All 99 pairs</summary>

| Key | Content `meaning` | Recording `meaning` | Result |
|---|---|---|---|
| n: 1 | Shows vast mercy to everyone, and especially to believers in the next life. | The One who has plenty of mercy for the believers and the blasphemers in this world and especially for the believers in the hereafter. | differs |
| n: 2 | Grants abundant mercy specifically to those who believe. | The One who has plenty of mercy for the believers. | differs |
| n: 3 | Holds complete sovereignty and ownership over all creation. | The Sovereign Lord, The One who has absolute ownership and authority over all creation. | differs |
| n: 4 | Perfectly pure, free from any flaw or imperfection. | The One who is pure from any imperfection and clear from children and adversaries. | differs |
| n: 5 | Grants peace and calm to all of creation. | The One who grants peace and calm to all creation. | differs |
| n: 6 | Grants safety and security, guarding creation from harm. | The One who grants safety and security to His creation. | differs |
| n: 7 | Watches over and witnesses every word and deed. | The One who witnesses the saying and deeds of His creatures. | differs |
| n: 8 | Mighty and unbeaten, never overcome by anything. | The strong, the defeater who is not defeated. | differs |
| n: 9 | Nothing happens in His dominion except by His will. | The One that nothing happens in His dominion except that which He willed. | differs |
| n: 10 | Supremely great, standing above all of creation. | The Supreme, The One who is supremely great and above all creation. | differs |
| n: 11 | Brings everything from nonexistence into existence. | The One who brings everything from non-existence to existence. | differs |
| n: 12 | Creates with precision, giving each creation its proper form. | The Maker, The Creator who has the power to materialize and proportion His creation. | differs |
| n: 13 | Forms each creature in its own distinct shape. | The Fashioner, The One who forms His creatures in different shapes and forms. | differs |
| n: 14 | Forgives the sins of His servants again and again. | The One who forgives the sins of His slaves time and time again. | differs |
| n: 15 | Holds absolute power and control over all things. | The Subduer, The One who has perfect Power and absolute control over all things. | differs |
| n: 16 | Gives generously and abundantly, expecting nothing in return. | The One who is Generous in giving plenty without any return. | differs |
| n: 17 | Provides every creature with what it needs. | The One who provides all the creatures their needs. | differs |
| n: 18 | Opens closed doors in both worldly and spiritual matters. | The One who opens for His slaves the closed worldly and religious matters. | differs |
| n: 19 | Nothing is hidden from His complete knowledge. | The One nothing is absent from His knowledge. | differs |
| n: 20 | Restricts provision according to His wisdom. | The One who constricts the sustenance by His wisdom. | differs |
| n: 21 | Widens provision and blessings for whomever He wills. | The One who expands and widens. | differs |
| n: 22 | Lowers whomever He wills by His decree. | The One who lowers whoever He willed by His Destruction. | differs |
| n: 23 | Raises whomever He wills by His favor. | The One who raises whoever He willed by His endowment. | differs |
| n: 24 | Grants honor to whomever He chooses. | He gives esteem to whoever He willed, hence there is no one to degrade Him. | differs |
| n: 25 | Humbles whomever He chooses, and none can restore them. | The One who degrades whoever he willed, hence there is no one to give him esteem. | differs |
| n: 26 | Hears everything, without ears or any instrument. | The One who Hears all things that are heard by His Eternal Hearing without an ear, instrument or organ. | differs |
| n: 27 | Sees everything, without eyes or any instrument. | The One who Sees all things that are seen by His Eternal Seeing without a pupil or any other instrument. | differs |
| n: 28 | Decides between His creatures with complete authority. | The One who is the judge, the arbitrator, the One who has the complete authority to decide between the creatures. | differs |
| n: 29 | Acts with perfect justice in all that He does. | The One who is entitled to do what He does. | differs |
| n: 30 | Gentle and kind to His servants, bestowing favor on them. | The One who is kind to His slaves and endows upon them. | differs |
| n: 31 | Knows the inner reality of all things. | The One who knows the truth of things. | differs |
| n: 32 | Delays punishment for those who deserve it, and may forgive them. | The One who delays the punishment for those who deserve it and then He might forgive them. | differs |
| n: 33 | Deserves complete exaltation, glory and majesty. | The One deserving the attributes of Exaltment, Glory, Extolement, and complete Majesty. | differs |
| n: 34 | Forgives abundantly. | The One who forgives a lot. | differs |
| n: 35 | Generously rewards even small acts of obedience. | The One who gives a lot of reward for a little obedience. | differs |
| n: 36 | Exalted and free from the attributes of creation. | The One who is clear from the attributes of the creatures. | differs |
| n: 37 | Greater than everything in status and dignity. | The One who is greater than everything in status. | differs |
| n: 38 | Protects whatever and whoever He chooses. | The One who protects whatever and whoever He willed to protect. | differs |
| n: 39 | Sustains and nourishes, with power over all things. | The One who has the Power. | differs |
| n: 40 | Takes account of all, and is sufficient for His servants. | The One who gives the satisfaction. | differs |
| n: 41 | Possesses great power and exalted, majestic status. | The One who is attributed with greatness of Power and Glory of status. | differs |
| n: 42 | Noble and generous, free from any baseness. | The One who is clear from abjectness. | differs |
| n: 43 | Watchful, with nothing absent from His awareness. | The One that nothing is absent from Him. | differs |
| n: 44 | Answers those in need who ask, and rescues those who call. | The One who answers the one in need if he asks Him and rescues the yearner if he calls upon Him. | differs |
| n: 45 | His knowledge and generosity encompass everything. | The Knowledgeable; The One nothing is absent from His knowledge. | differs |
| n: 46 | Perfectly wise, always right in His actions. | The One who is correct in His doings. | differs |
| n: 47 | Loves His faithful servants, who love Him in return. | The One who loves His believing slaves and His believing slaves love Him. | differs |
| n: 48 | Possesses perfect power, high status and generosity. | The One who is with perfect Power, High Status, Compassion, Generosity and Kindness. | differs |
| n: 49 | Raises the dead for reward or punishment. | The One who resurrects His slaves after death for reward and/or punishment. | differs |
| n: 50 | Witnesses all, with nothing hidden from Him. | The Witness, The One from whom nothing is hidden. | differs |
| n: 51 | The One whose existence is real and certain. | The One who truly exists. | differs |
| n: 52 | The One relied upon to handle every matter. | The Trustee, The One who is relied upon for all affairs. | differs |
| n: 53 | The One whose power is complete and perfect. | The One with the complete Power. | differs |
| n: 54 | The One whose firm strength never weakens or tires. | The Firm, The One with steadfast power who never tires. | differs |
| n: 55 | The Friend who supports and manages His servants' affairs. | The Protecting Friend, The One who supports and manages the affairs of His servants. | differs |
| n: 56 | The One who deserves all praise. | The praised One who deserves to be praised. | differs |
| n: 57 | The One who knows and counts everything precisely. | The One who the count of things are known to him. | differs |
| n: 58 | The One who began the creation of all things. | The One who started the human being. That is, He created him. | differs |
| n: 59 | The One who brings creatures back after death. | The One who brings back the creatures after death. | differs |
| n: 60 | The One who grants life, even from lifeless origins. | The One who took out a living human from semen that does not have a soul. | differs |
| n: 61 | The One who causes living beings to die. | The One who renders the living dead. | differs |
| n: 62 | The One whose life has no beginning and no end. | The One attributed with a life that is neither born nor is it coming to an end. | differs |
| n: 63 | The One who endures forever and sustains all things. | The One who remains and does not end. | differs |
| n: 64 | The One who lacks nothing and is always rich. | The Rich who is never poor. Al-Wajd is Richness. | differs |
| n: 65 | The One of boundless glory and high status. | The One who is Majid. | differs |
| n: 66 | The One who has no partner. | The One without a partner. | differs |
| n: 67 | The One who is unique in His essence and attributes. | The One who is unique in His essence and attributes. | match |
| n: 68 | The Master whom all depend on and turn to in need. | The Master who is relied upon in matters and reverted to in ones needs. | differs |
| n: 69 | The One who is endowed with power. | The One attributed with Power. | differs |
| n: 70 | The One whose perfect power nothing can hold back. | The One with the perfect Power that nothing is withheld from Him. | differs |
| n: 71 | Brings forward whatever He wills, in its right place. | The One who puts things in their right place. He makes ahead what He wills. | differs |
| n: 72 | Holds back whatever He wills, in its right place. | The One who puts things in their right place. He makes behind what He wills. | differs |
| n: 73 | The One whose existence has no beginning. | The One whose Existence is without a beginning. | differs |
| n: 74 | The One whose existence has no end. | The One whose Existence is without an end. | differs |
| n: 75 | Nothing is above Him, and His existence is evident in all things. | The One that nothing is above Him and nothing is underneath Him, hence He exists without a place. | differs |
| n: 76 | Nothing is below Him; hidden from sight, beyond any place. | The One that nothing is above Him and nothing is underneath Him, hence He exists without a place. | differs |
| n: 77 | The One who owns all things and manages them. | The One who owns things and manages them. | differs |
| n: 78 | The One who is far above the attributes of creation. | The One who is clear from the attributes of the creation. | differs |
| n: 79 | Kind to His creatures, and generous in providing for them. | The One who is kind to His creatures, who covered them with His sustenance and specified whoever He willed among them by His support, protection, and special mercy. | differs |
| n: 80 | Grants repentance and accepts those who return to Him. | The One who grants repentance to whoever He willed among His creatures and accepts his repentance. | differs |
| n: 81 | Defeats His enemies and brings justice for wrongdoing. | The One who victoriously prevails over His enemies and punishes them for their sins. | differs |
| n: 82 | The One whose forgiveness is vast and wide. | The One with wide forgiveness. | differs |
| n: 83 | The One of tender mercy toward His creatures. | The One with extreme Mercy. The Mercy of Allah is His will to endow upon whoever He willed among His creatures. | differs |
| n: 84 | Controls all dominion and grants it to whomever He wills. | The One who controls the Dominion and gives dominion to whoever He willed. | differs |
| n: 85 | Deserving of exaltation, and generous to those who ask. | The One who deserves to be Exalted and not denied. | differs |
| n: 86 | The One who judges with perfect fairness. | The One who is Just in His judgment. | differs |
| n: 87 | Gathers all creation together on the Day of Judgment. | The One who gathers the creatures on a day that there is no doubt about, that is the Day of Judgment. | differs |
| n: 88 | The One who needs nothing from His creation. | The One who does not need the creation. | differs |
| n: 89 | The One who meets the needs of all creatures. | The One who satisfies the necessities of the creatures. | differs |
| n: 90 | Holds back harm, and protects and supports the righteous. | The Supporter who protects and gives victory to His pious believers. | differs |
| n: 91 | Allows harm to reach whomever He wills, by His wisdom. | The One who makes harm reach to whoever He willed and benefit to whoever He willed. | differs |
| n: 92 | Gives benefit to whomever He chooses. | The One who gives benefit to whoever He willed. | differs |
| n: 93 | The One whose light guides people. | The One who guides. | differs |
| n: 94 | The One who guides to the truth. | The One who guides. | differs |
| n: 95 | Created everything without any prior example. | The One who created the creation and formed it without any preceding example. | differs |
| n: 96 | The One for whom non-existence is impossible. | The One that the state of non-existence is impossible for Him. | differs |
| n: 97 | Remains forever, after all else has passed away. | The One whose Existence remains. | differs |
| n: 98 | Directs all things wisely to their right ends. | The One who guides. | differs |
| n: 99 | The One who does not hasten to punish wrongdoers. | The One who does not quickly punish the sinners. | differs |

</details>

### 10.4 Duʿaʾ and other phrases

**46 phrases: 1 match, 23 differs, 22 not in the recording.** Each row is one Arabic string in content, compared with every recording entry that has the same letters. Where several entries carry the same letters with different marks, each distinct recorded string has its own row.

| Where | Content Arabic | Cited in content | Result | Recording entry (id · title · reference) | Recording `arabic` | Differing codepoints |
|---|---|---|---|---|---|---|
| `content/lessons/2.1.md` b1 | أَشْهَدُ أَنْ لَا إِلَٰهَ إِلَّا ٱللَّهُ ۝ وَأَشْهَدُ أَنَّ مُحَمَّدًا رَسُولُ ٱللَّهِ |  | not in the recording · TODO(content): no entry in the pinned duʿaʾ source | no entry has these letters; they occur inside longer entries 868 |  |  |
| `content/lessons/2.2.md` b3 | قُلۡ هُوَ ٱللَّهُ أَحَدٌ ۝ ٱللَّهُ ٱلصَّمَدُ ۝ لَمۡ يَلِدۡ وَلَمۡ يُولَدۡ ۝ وَلَمۡ يَكُن لَّهُۥ كُفُوًا أَحَدُۢ |  | not in the recording · TODO(content): no entry in the pinned duʿaʾ source | no entry has these letters; they occur inside longer entries 26, 97, 119, 120, 255, 537, 576 |  |  |
| `content/lessons/2.2.md` b8 | لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِٱللَّهِ |  | differs | 28 · Dua for Jannah (Lahaula Walaquwata) · Bukhari: 6384<br>782 · Benefits of Reciting La Hawla Wala Quwwata Illa Billah · Bukhari: 6384 | لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ | content U+064E, recording nothing (at 20, 28, 37)<br>content nothing, recording U+064E (at 22, 30, 39)<br>content U+0671, recording U+0627 (at 34) |
| `content/lessons/2.4.md` b7 | ٱلرَّحْمَٰنُ ۝ ٱلرَّحِيمُ |  | not in the recording · TODO(content): no entry in the pinned duʿaʾ source | no entry has these letters; they occur inside longer entries 26, 97, 113, 118, 119, 120, 255, 277, 531, 537, 554, 559, 562, 574, 575, 576, 577, 578, 635, 681, 907 |  |  |
| `content/lessons/2.5.md` b8 | أَعُوذُ بِٱللَّهِ مِنَ ٱلشَّيْطَانِ ٱلرَّجِيمِ |  | differs | 193 · Dua for Whisperings in Prayer (Auzubillah Minashaitan Nirajeem) · Muslim: 2203<br>861 · Dua for Protection from Shaytaan (Auzubillah Minashaitan Nirajeem) · Muslim: 2203 | أَعُوْذُ بِاللَّهِ مِنَ الشَّيْطَانِ الرَّجِيْمِ | content nothing, recording U+0652 (at 5, 44)<br>content U+0671, recording U+0627 (at 10, 23, 36)<br>content U+064E, recording nothing (at 13)<br>content nothing, recording U+064E (at 15) |
| `content/lessons/2.5.md` b8 | (same string) |  | also compared | 144 · Dua for Bad Dreams · [1] Bukhari: 7044 [2] Muslim: 6041 [3] Sahih (Albani). Tirmidhi: 2280<br>353 · Dua for Protection from Shaytan (Masnun Dua) · Bukhari: 3282<br>356 · Dua against Shaytan Whisper · Muslim: 2203<br>369 · Dua for Protection from Satan · Bukhari: 3276<br>374 · Dua for Protection from Whisperings · Ha-meem Sajdah 41:36 | أَعُوْذُ بِاللَّهِ مِنَ الشَّيْطَانِ الرَّجِيمِ | content nothing, recording U+0652 (at 5)<br>content U+0671, recording U+0627 (at 10, 23, 36)<br>content U+064E, recording nothing (at 13, 26, 39)<br>content nothing, recording U+064E (at 15, 28, 41) |
| `content/lessons/2.5.md` b8 | (same string) |  | also compared | 368 · Dua When Rooster Crows or Donkey Brays (Auzubillah Minashaitan Nirajeem) · [1] Bukhari: 3303 [2] Sahih. Abu Dawud: 5103<br>512 · Dua for Protection from Shaytan · [1] Bukhari: 3303 [2] Sahih. Abu Dawud: 5103<br>823 · Dua for Safety from Shaytan at Night · Sahih. Abu Dawud: 5103 | أَعُوْذُ بِاللَّهِ مِنَ الشَّيْطَانِ الرَّجِيـمِ | content nothing, recording U+0652 (at 5)<br>content U+0671, recording U+0627 (at 10, 23, 36)<br>content U+064E, recording nothing (at 13, 26, 39)<br>content nothing, recording U+064E (at 15, 28, 41)<br>content nothing, recording U+0640 (at 44) |
| `content/lessons/2.5.md` b8 | (same string) |  | also compared | 482 · Dua for Anger (Masnun Dua) · Bukhari: 3282 | أَعُوْذُ بِاللَّهِ مِنَ الشَّيْطَانِ الرَّجِيْمِ | content nothing, recording U+0652 (at 5, 44)<br>content U+0671, recording U+0627 (at 10, 23, 36)<br>content U+064E, recording nothing (at 13, 26, 39)<br>content nothing, recording U+064E (at 15, 28, 41) |
| `content/lessons/3.3.md` b7 | أَشْهَدُ أَنْ لَا إِلَٰهَ إِلَّا ٱللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ وَأَشْهَدُ أَنَّ مُحَمَّدًا عَبْدُهُ وَرَسُولُهُ | Dua after wudu · Sahih Muslim 234 · via islamicapi.com | differs | 170 · Dua After Wudu (Ablution) · Muslim: 234 , 576<br>(entry 170 is the one the docs name) | أَشْهَدُ أَنْ لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيْكَ لَهُ وَأَشْهَدُ أَنَّ مُحَمَّدًا عَبْدُهُ وَرَسُوْلُهُ | content U+0670, recording nothing (at 22)<br>content U+064E, recording nothing (at 29, 36, 81, 89)<br>content nothing, recording U+064E (at 31, 38, 83, 91)<br>content U+0671, recording U+0627 (at 33)<br>content nothing, recording U+0652 (at 59, 111) |
| `content/lessons/3.3.md` b7 | (same string) |  | also compared | 58 · Dua after Wudu (Ablution) · Muslim: 234 | أَشْهَدُ أَنْ لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيْكَ لَهُ وَأَشْهَدُ أَنَّ مُحَمَّدًا عَبْدُهُ وَرَسُوْلُهُ | content U+0623, recording U+0627 U+0654 (at 0, 9, 69, 78)<br>content U+0625, recording U+0627 U+0655 (at 18, 26)<br>content U+0670, recording nothing (at 22)<br>content U+064E, recording nothing (at 29, 36, 81, 89)<br>content nothing, recording U+064E (at 31, 38, 83, 91)<br>content U+0671, recording U+0627 (at 33)<br>content nothing, recording U+0652 (at 59, 111) |
| `content/lessons/3.5.md` b4 step 1 phrase | ٱللَّهُ أَكْبَرُ |  | differs | 282 · When waking up for Tahajjud prayer (Dhikr & Dua) · Hasan (Albani). Abu Dawud: 766<br>328 · Dhikr & Dua for Travelling (Takbir) · Bukhari: 2993<br>330 · Powerful Dhikr and Dua for Travel · Bukhari: 1797<br>332 · Dhikr & Dua for Journey (Allahu Akbar) · Muslim 2/978, Hadith No. 1342<br>342 · Takbir when passing the black stone · Bukhari: 1613, 1632<br>343 · Sacred Site in Muzdalifah · Muslim: 1218<br>344 · Sunnah of Rami at the Jamarat · Bukhari: 1751<br>842 · Dua to see any Superiority or Greatness of Allah (Allahu Akbar) · Bukhari: 6218<br>855 · Dua for Ascending Heights (Allahu Akbar) · Bukhari: 2993<br>859 · Dua for Victory or Hope to Win (Allahu Akbaar) · Bukhari: 610 | اَللَّهُ أَكْبَرُ | content U+0671, recording U+0627 U+064E (at 0)<br>content U+064E, recording nothing (at 3)<br>content nothing, recording U+064E (at 5) |
| `content/lessons/3.5.md` b4 step 1 phrase | (same string) |  | also compared | 267 · Dhikr After Salah · Bukhari: 842<br>877 · Dhikr and Dua after waking up · Hasan Sahih (Al-Albani). Abu Dawud: 5085<br>878 · Dhikr and Dua before Tahajjud prayer · Hasan Sahih (Al-Albani). Abu Dawud: 766 | اَللَّهُ اَكْبَرُ | content U+0671, recording U+0627 U+064E (at 0)<br>content U+064E, recording nothing (at 3)<br>content nothing, recording U+064E (at 5)<br>content U+0623, recording U+0627 (at 8) |
| `content/lessons/3.5.md` b4 step 2 phrase | بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ ۝ ٱلۡحَمۡدُ لِلَّهِ رَبِّ ٱلۡعَٰلَمِينَ ۝ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ ۝ مَٰلِكِ يَوۡمِ ٱلدِّينِ ۝ إِيَّاكَ نَعۡبُدُ وَإِيَّاكَ نَسۡتَعِينُ ۝ ٱهۡدِنَا ٱلصِّرَٰطَ ٱلۡمُسۡتَقِيمَ ۝ صِرَٰطَ ٱلَّذِينَ أَنۡعَمۡتَ عَلَيۡهِمۡ غَيۡرِ ٱلۡمَغۡضُوبِ عَلَيۡهِمۡ وَلَا ٱلضَّآلِّينَ |  | not in the recording · TODO(content): no entry in the pinned duʿaʾ source | no entry has these letters |  |  |
| `content/lessons/3.5.md` b4 step 3 phrase | قُلۡ هُوَ ٱللَّهُ أَحَدٌ ۝ ٱللَّهُ ٱلصَّمَدُ ۝ لَمۡ يَلِدۡ وَلَمۡ يُولَدۡ ۝ وَلَمۡ يَكُن لَّهُۥ كُفُوًا أَحَدُۢ |  | not in the recording · TODO(content): no entry in the pinned duʿaʾ source | no entry has these letters; they occur inside longer entries 26, 97, 119, 120, 255, 537, 576 |  |  |
| `content/lessons/3.5.md` b4 step 4 phrase | سُبْحَانَ رَبِّيَ ٱلْعَظِيمِ |  | differs | 195 · Dua in Ruku (Subhana Rabbiyal Azeem) · Sahih (Albani). Tirmidhi: 262 | سُبْحَانَ رَبِّيَ الْعَظِيمِ | content U+0650, recording nothing (at 13)<br>content nothing, recording U+0650 (at 15)<br>content U+0671, recording U+0627 (at 18) |
| `content/lessons/3.5.md` b4 step 5 phrase | سَمِعَ ٱللَّهُ لِمَنْ حَمِدَهُ |  | differs | 202 · Dua After Ruku (Sami Allahu Liman Hamidah) · Bukhari: 796 | سَمِعَ اللَّهُ لِمَنْ حَمِدَهُ | content U+0671, recording U+0627 (at 7)<br>content U+064E, recording nothing (at 10)<br>content nothing, recording U+064E (at 12) |
| `content/lessons/3.5.md` b4 step 5 phrases[0] | رَبَّنَا لَكَ ٱلْحَمْدُ |  | not in the recording · TODO(content): no entry in the pinned duʿaʾ source | no entry has these letters; they occur inside longer entries 203, 204, 207, 208, 876 |  |  |
| `content/lessons/3.5.md` b4 step 6 phrase | سُبْحَانَ رَبِّيَ ٱلْأَعْلَىٰ |  | differs | 213 · Dua in Sujood (Subhana Rabbiyal Ala) · Muslim: 772 | سُبْحَانَ رَبِّيَ الْأَعْلَى | content U+0650, recording nothing (at 13)<br>content nothing, recording U+0650 (at 15)<br>content U+0671, recording U+0627 (at 18)<br>content U+0670, recording nothing (at 28) |
| `content/lessons/3.5.md` b4 step 7 phrase | رَبِّ ٱغْفِرْ لِي وَٱرْحَمْنِي |  | not in the recording · TODO(content): no entry in the pinned duʿaʾ source | no entry has these letters |  |  |
| `content/lessons/3.5.md` b4 step 8 phrase | سُبْحَانَ رَبِّيَ ٱلْأَعْلَىٰ |  | differs | 213 · Dua in Sujood (Subhana Rabbiyal Ala) · Muslim: 772 | سُبْحَانَ رَبِّيَ الْأَعْلَى | content U+0650, recording nothing (at 13)<br>content nothing, recording U+0650 (at 15)<br>content U+0671, recording U+0627 (at 18)<br>content U+0670, recording nothing (at 28) |
| `content/lessons/3.5.md` b4 step 9 phrase | ٱللَّهُ أَكْبَرُ |  | differs | 282 · When waking up for Tahajjud prayer (Dhikr & Dua) · Hasan (Albani). Abu Dawud: 766<br>328 · Dhikr & Dua for Travelling (Takbir) · Bukhari: 2993<br>330 · Powerful Dhikr and Dua for Travel · Bukhari: 1797<br>332 · Dhikr & Dua for Journey (Allahu Akbar) · Muslim 2/978, Hadith No. 1342<br>342 · Takbir when passing the black stone · Bukhari: 1613, 1632<br>343 · Sacred Site in Muzdalifah · Muslim: 1218<br>344 · Sunnah of Rami at the Jamarat · Bukhari: 1751<br>842 · Dua to see any Superiority or Greatness of Allah (Allahu Akbar) · Bukhari: 6218<br>855 · Dua for Ascending Heights (Allahu Akbar) · Bukhari: 2993<br>859 · Dua for Victory or Hope to Win (Allahu Akbaar) · Bukhari: 610 | اَللَّهُ أَكْبَرُ | content U+0671, recording U+0627 U+064E (at 0)<br>content U+064E, recording nothing (at 3)<br>content nothing, recording U+064E (at 5) |
| `content/lessons/3.5.md` b4 step 9 phrase | (same string) |  | also compared | 267 · Dhikr After Salah · Bukhari: 842<br>877 · Dhikr and Dua after waking up · Hasan Sahih (Al-Albani). Abu Dawud: 5085<br>878 · Dhikr and Dua before Tahajjud prayer · Hasan Sahih (Al-Albani). Abu Dawud: 766 | اَللَّهُ اَكْبَرُ | content U+0671, recording U+0627 U+064E (at 0)<br>content U+064E, recording nothing (at 3)<br>content nothing, recording U+064E (at 5)<br>content U+0623, recording U+0627 (at 8) |
| `content/lessons/3.5.md` b4 step 10 phrase | ٱلتَّحِيَّاتُ لِلَّهِ ٱلزَّاكِيَاتُ لِلَّهِ ٱلطَّيِّبَاتُ ٱلصَّلَوَاتُ لِلَّهِ ۝ ٱلسَّلَامُ عَلَيْكَ أَيُّهَا ٱلنَّبِيُّ وَرَحْمَةُ ٱللَّهِ وَبَرَكَاتُهُ ۝ ٱلسَّلَامُ عَلَيْنَا وَعَلَىٰ عِبَادِ ٱللَّهِ ٱلصَّالِحِينَ ۝ أَشْهَدُ أَنْ لَا إِلَٰهَ إِلَّا ٱللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ ۝ وَأَشْهَدُ أَنَّ مُحَمَّدًا عَبْدُهُ وَرَسُولُهُ |  | not in the recording · TODO(content): no entry in the pinned duʿaʾ source | no entry has these letters |  |  |
| `content/lessons/3.5.md` b4 step 11 phrase | ٱللَّهُمَّ صَلِّ عَلَىٰ مُحَمَّدٍ وَعَلَىٰ آلِ مُحَمَّدٍ كَمَا صَلَّيْتَ عَلَىٰ إِبْرَاهِيمَ وَعَلَىٰ آلِ إِبْرَاهِيمَ ۝ وَبَارِكْ عَلَىٰ مُحَمَّدٍ وَعَلَىٰ آلِ مُحَمَّدٍ كَمَا بَارَكْتَ عَلَىٰ إِبْرَاهِيمَ وَعَلَىٰ آلِ إِبْرَاهِيمَ ۝ فِي ٱلْعَالَمِينَ إِنَّكَ حَمِيدٌ مَجِيدٌ |  | not in the recording · TODO(content): no entry in the pinned duʿaʾ source | no entry has these letters |  |  |
| `content/lessons/3.5.md` b4 step 12 phrase | ٱلسَّلَامُ عَلَيْكُمْ وَرَحْمَةُ ٱللَّهِ |  | not in the recording · TODO(content): no entry in the pinned duʿaʾ source | no entry has these letters; they occur inside longer entries 158, 480, 860 |  |  |
| `content/lessons/3.6.md` b7 | ٱللَّهُمَّ إِنَّا نَسْتَعِينُكَ وَنَسْتَغْفِرُكَ وَنُؤْمِنُ بِكَ وَنَتَوَكَّلُ عَلَيْكَ وَنُثْنِي عَلَيْكَ ٱلْخَيْرَ كُلَّهُ نَشْكُرُكَ وَلَا نَكْفُرُكَ وَنَخْنَعُ لَكَ وَنَخْلَعُ وَنَتْرُكُ مَنْ يَكْفُرُكَ ۝ ٱللَّهُمَّ إِيَّاكَ نَعْبُدُ وَلَكَ نُصَلِّي وَنَسْجُدُ وَإِلَيْكَ نَسْعَىٰ وَنَحْفِدُ نَرْجُو رَحْمَتَكَ وَنَخَافُ عَذَابَكَ ٱلْجِدَّ إِنَّ عَذَابَكَ بِٱلْكَافِرِينَ مُلْحِقٌ |  | not in the recording · TODO(content): no entry in the pinned duʿaʾ source | no entry has these letters |  |  |
| `content/lessons/3.6.md` b9 | ٱللَّهُ أَكْبَرُ ×٤ ۝ أَشْهَدُ أَنْ لَا إِلَٰهَ إِلَّا ٱللَّهُ ×٢ ۝ أَشْهَدُ أَنَّ مُحَمَّدًا رَسُولُ ٱللَّهِ ×٢ ۝ حَيَّ عَلَى ٱلصَّلَاةِ ×٢ ۝ حَيَّ عَلَى ٱلْفَلَاحِ ×٢ ۝ ٱللَّهُ أَكْبَرُ ×٢ ۝ لَا إِلَٰهَ إِلَّا ٱللَّهُ |  | not in the recording · TODO(content): no entry in the pinned duʿaʾ source | no entry has these letters |  |  |
| `content/lessons/3.6.md` b12 | ٱللَّهُ أَكْبَرُ ×٢ ۝ أَشْهَدُ أَنْ لَا إِلَٰهَ إِلَّا ٱللَّهُ ۝ أَشْهَدُ أَنَّ مُحَمَّدًا رَسُولُ ٱللَّهِ ۝ حَيَّ عَلَى ٱلصَّلَاةِ ۝ حَيَّ عَلَى ٱلْفَلَاحِ ۝ قَدْ قَامَتِ ٱلصَّلَاةُ ۝ ٱللَّهُ أَكْبَرُ ×٢ ۝ لَا إِلَٰهَ إِلَّا ٱللَّهُ |  | not in the recording · TODO(content): no entry in the pinned duʿaʾ source | no entry has these letters |  |  |
| `content/lessons/3.11.md` b7 | لَبَّيْكَ ٱللَّهُمَّ لَبَّيْكَ ۝ لَبَّيْكَ لَا شَرِيكَ لَكَ لَبَّيْكَ ۝ إِنَّ ٱلْحَمْدَ وَٱلنِّعْمَةَ لَكَ وَٱلْمُلْكَ ۝ لَا شَرِيكَ لَكَ |  | differs | 336 · Talbiyah For Hajj (Labaik Allahuma Labaik Dua) · Bukhari, 1549, Muslim 2/841, No. 1184 | لَبَّيْكَ اللَّهُمَّ لَبَّيْكَ، لَبَّيْكَ لَا شَرِيكَ لَكَ لَبَّيْكَ، إِنَّ الْحَمْدَ، وَالنِّعْمَةَ، لَكَ وَالْمُلْكَ، لَا شَرِيكَ لَكَ | content U+064E, recording nothing (at 3, 13, 18, 24, 36, 63, 75)<br>content nothing, recording U+064E (at 5, 15, 20, 26, 38, 65, 77)<br>content U+0671, recording U+0627 (at 10, 78, 90, 109)<br>content U+0020 U+06DD, recording U+060C (at 30, 69, 118)<br>content nothing, recording U+060C (at 87, 101)<br>content U+0650, recording nothing (at 93)<br>content nothing, recording U+0650 (at 95) |
| `content/lessons/3.12.md` b18 | سُبْحَانَ ٱللَّهِ |  | differs | 25 · Benefits of Saying Subhan Allah · Muslim: 2698<br>94 · Best Dhikr and Dua (Tasbih) · Hasan Garib (Tirmidhi). Tirmidhi: 3471<br>115 · Dua Before Sleep (Tasbih) · Al-Bukhari, Fathul Bari 7/71 no. 3705, Muslim 4/2091 no. 2726<br>256 · Subhanallah, Alhamdulillah, Allahu Akbar 33 Times · Bukhari: 843<br>836 · Islamic Dhikr When surprised (SubhaanAllah) · Muslim: 6077<br>843 · Dua of Seeing any surprisingly good things (Subhanallah) · Bukhari: 6218<br>856 · Dua for Going Up and Down Stairs (Subhanallah) · Bukhari: 2993 | سُبْحَانَ اللَّهِ | content U+0671, recording U+0627 (at 10)<br>content U+064E, recording nothing (at 13)<br>content nothing, recording U+064E (at 15) |
| `content/lessons/3.12.md` b19 | ٱلْحَمْدُ لِلَّهِ |  | differs | 31 · Most Powerful Dhikr and Dua in Islam · Hasan (Albani). Tirmidhi: 3383<br>468 · Dua for Sneezing · Bukhari: 6224<br>844 · Dua of eating Something or listening to good news (Alhamdulillah) · Ibn Majah: 3805<br>848 · Dua for Sneezing (Alhamdulillah) · [1] Bukhari: 6224 [2] Sahih. Tirmidhi: 2741<br>851 · Dua When Asked How Are You? · Ibn Majah: 3805 | اَلْحَمْدُ لِلَّهِ | content U+0671, recording U+0627 U+064E (at 0)<br>content U+064E, recording nothing (at 13)<br>content nothing, recording U+064E (at 15) |
| `content/lessons/3.12.md` b19 | (same string) |  | also compared | 501 · Dua of Eating and Drinking (Alhamdulillah) · Muslim: 2734 | اَلْحَمْدُ لِلَّهِ‎ | content U+0671, recording U+0627 U+064E (at 0)<br>content U+064E, recording nothing (at 13)<br>content nothing, recording U+064E (at 15)<br>content nothing, recording U+200E (at 17) |
| `content/lessons/3.12.md` b20 | لَا إِلَٰهَ إِلَّا ٱللَّهُ |  | differs | 449 · Dua for Distress (Masnun Dua) · Bukhari: 3346<br>545 · Virtue of Saying La ilaha illallah · Sahih. Abu Dawud: 3116<br>546 · Dua for Dying Person (Masnun Dua) · Muslim: 916 | لَا إِلَهَ إِلَّا اللَّهُ | content U+0670, recording nothing (at 8)<br>content U+064E, recording nothing (at 15, 22)<br>content nothing, recording U+064E (at 17, 24)<br>content U+0671, recording U+0627 (at 19) |
| `content/lessons/3.12.md` b21 | ٱللَّهُ أَكْبَرُ |  | differs | 282 · When waking up for Tahajjud prayer (Dhikr & Dua) · Hasan (Albani). Abu Dawud: 766<br>328 · Dhikr & Dua for Travelling (Takbir) · Bukhari: 2993<br>330 · Powerful Dhikr and Dua for Travel · Bukhari: 1797<br>332 · Dhikr & Dua for Journey (Allahu Akbar) · Muslim 2/978, Hadith No. 1342<br>342 · Takbir when passing the black stone · Bukhari: 1613, 1632<br>343 · Sacred Site in Muzdalifah · Muslim: 1218<br>344 · Sunnah of Rami at the Jamarat · Bukhari: 1751<br>842 · Dua to see any Superiority or Greatness of Allah (Allahu Akbar) · Bukhari: 6218<br>855 · Dua for Ascending Heights (Allahu Akbar) · Bukhari: 2993<br>859 · Dua for Victory or Hope to Win (Allahu Akbaar) · Bukhari: 610 | اَللَّهُ أَكْبَرُ | content U+0671, recording U+0627 U+064E (at 0)<br>content U+064E, recording nothing (at 3)<br>content nothing, recording U+064E (at 5) |
| `content/lessons/3.12.md` b21 | (same string) |  | also compared | 267 · Dhikr After Salah · Bukhari: 842<br>877 · Dhikr and Dua after waking up · Hasan Sahih (Al-Albani). Abu Dawud: 5085<br>878 · Dhikr and Dua before Tahajjud prayer · Hasan Sahih (Al-Albani). Abu Dawud: 766 | اَللَّهُ اَكْبَرُ | content U+0671, recording U+0627 U+064E (at 0)<br>content U+064E, recording nothing (at 3)<br>content nothing, recording U+064E (at 5)<br>content U+0623, recording U+0627 (at 8) |
| `content/lessons/3.12.md` b22 | أَسْتَغْفِرُ ٱللَّهَ |  | differs | 377 · Masnoon dua (Astaghfirullah) · Bukhari: 6307<br>850 · Dua for Speaking Bad Things (Astaghfirullah) · Sura Muhammad: 19 | أَسْتَغْفِرُ اللَّهَ | content U+0671, recording U+0627 (at 13)<br>content U+064E, recording nothing (at 16)<br>content nothing, recording U+064E (at 18) |
| `content/lessons/3.12.md` b22 | (same string) |  | also compared | 250 · Dua After Salah (Astaghfirullah) · Sahih Muslim: 591 | أَسْتَغْفِرُ اللَّهَ | content U+0623, recording U+0627 U+0654 (at 0)<br>content U+0671, recording U+0627 (at 13)<br>content U+064E, recording nothing (at 16)<br>content nothing, recording U+064E (at 18) |
| `content/lessons/3.12.md` b23 | ٱللَّهُمَّ صَلِّ وَسَلِّمْ عَلَىٰ سَيِّدِنَا مُحَمَّدٍ |  | not in the recording · TODO(content): no entry in the pinned duʿaʾ source | no entry has these letters |  |  |
| `content/lessons/5.2.md` b6 | ٱللَّهُمَّ صَلِّ عَلَىٰ مُحَمَّدٍ وَعَلَىٰ آلِ مُحَمَّدٍ كَمَا صَلَّيْتَ عَلَىٰ إِبْرَاهِيمَ وَعَلَىٰ آلِ إِبْرَاهِيمَ ۝ وَبَارِكْ عَلَىٰ مُحَمَّدٍ وَعَلَىٰ آلِ مُحَمَّدٍ كَمَا بَارَكْتَ عَلَىٰ إِبْرَاهِيمَ وَعَلَىٰ آلِ إِبْرَاهِيمَ ۝ فِي ٱلْعَالَمِينَ إِنَّكَ حَمِيدٌ مَجِيدٌ |  | not in the recording · TODO(content): no entry in the pinned duʿaʾ source | no entry has these letters |  |  |
| `content/lessons/5.2.md` b8 | ٱللَّهُمَّ صَلِّ وَسَلِّمْ عَلَىٰ سَيِّدِنَا مُحَمَّدٍ وَعَلَىٰ آلِهِ |  | not in the recording · TODO(content): no entry in the pinned duʿaʾ source | no entry has these letters |  |  |
| `content/lessons/6.3.md` b8 | إِنَّآ أَنزَلۡنَٰهُ فِي لَيۡلَةِ ٱلۡقَدۡرِ ۝ وَمَآ أَدۡرَىٰكَ مَا لَيۡلَةُ ٱلۡقَدۡرِ ۝ لَيۡلَةُ ٱلۡقَدۡرِ خَيۡرٞ مِّنۡ أَلۡفِ شَهۡرٖ ۝ تَنَزَّلُ ٱلۡمَلَـٰٓئِكَةُ وَٱلرُّوحُ فِيهَا بِإِذۡنِ رَبِّهِم مِّن كُلِّ أَمۡرٖ ۝ سَلَٰمٌ هِيَ حَتَّىٰ مَطۡلَعِ ٱلۡفَجۡرِ | Chapter 97 · Al-Qadr | not in the recording · TODO(content): no entry in the pinned duʿaʾ source | no entry has these letters |  |  |
| `content/lessons/6.4.md` b12 | ٱللَّهُ أَكْبَرُ ٱللَّهُ أَكْبَرُ ۝ لَا إِلَٰهَ إِلَّا ٱللَّهُ ۝ وَٱللَّهُ أَكْبَرُ ٱللَّهُ أَكْبَرُ ۝ وَلِلَّهِ ٱلْحَمْدُ |  | differs | 926 · Takbir for Eid (Takbir al Eid) · Hassan (Albani). Musannaf: 5650 | اَللَّهُ أَكْبرُ اَللَّهُ أَكْبَرُ، لَا إِلَهَ إِلَّا اللَّهُ، وَاللَّهُ أَكْبَرُ اَللَّهُ أَكْبَرُ وَلِلَّهِ الْحَمْدُ | content U+0671, recording U+0627 U+064E (at 0, 17, 84)<br>content U+064E, recording nothing (at 3, 13, 20, 51, 58, 70, 87, 108)<br>content nothing, recording U+064E (at 5, 22, 53, 60, 72, 89, 110)<br>content U+0020 U+06DD, recording U+060C (at 33, 62)<br>content U+0670, recording nothing (at 44)<br>content U+0671, recording U+0627 (at 55, 67, 113)<br>content U+06DD U+0020, recording nothing (at 101) |
| `content/lessons/7.5.md` b3 | ٱلسَّلَامُ عَلَيْكُمْ ۝ وَعَلَيْكُمُ ٱلسَّلَامُ |  | not in the recording · TODO(content): no entry in the pinned duʿaʾ source | no entry has these letters |  |  |
| `content/lessons/7.5.md` b15 | ٱلْحَمْدُ لِلَّهِ ٱلَّذِي أَحْيَانَا بَعْدَ مَا أَمَاتَنَا وَإِلَيْهِ ٱلنُّشُورُ |  | differs | 141 · Dua After Waking Up · Al-Bukhari, cf. Al-Asqalani, Fathul-Bari 11/113 no. 6314; Muslim 4/2083 no. 2711 | اَلْحَمْدُ لِلَّهِ الَّذِي أَحْيَانَا بَعْدَ مَا أَمَاتَنَا، وَإِلَيْهِ النُّشُوْرُ | content U+0671, recording U+0627 U+064E (at 0)<br>content U+064E, recording nothing (at 13, 20)<br>content nothing, recording U+064E (at 15, 22)<br>content U+0671, recording U+0627 (at 18, 70)<br>content nothing, recording U+060C (at 58)<br>content U+064F, recording nothing (at 73)<br>content nothing, recording U+064F (at 75)<br>content nothing, recording U+0652 (at 78) |
| `content/lessons/7.5.md` b16 | بِٱسْمِكَ ٱللَّهُمَّ أَمُوتُ وَأَحْيَا |  | differs | 123 · Before Sleep Dua · Al-Bukhari, Fathul Bari 11/113 no. 6324, Muslim 4/2083 no. 2711 | بِاسْمِكَ اَللَّهُمَّ أَمُوْتُ وَأَحْيَا | content U+0671, recording U+0627 (at 2)<br>content U+0671, recording U+0627 U+064E (at 10)<br>content U+064E, recording nothing (at 13, 18)<br>content nothing, recording U+064E (at 15, 20)<br>content nothing, recording U+0652 (at 26) |
| `content/lessons/7.5.md` b17 | بِسْمِ ٱللَّهِ تَوَكَّلْتُ عَلَى ٱللَّهِ وَلَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِٱللَّهِ |  | not in the recording · TODO(content): no entry in the pinned duʿaʾ source | no entry has these letters |  |  |
| `content/lessons/7.5.md` b18 | ٱللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ ٱلْخُبُثِ وَٱلْخَبَائِثِ |  | not in the recording · TODO(content): no entry in the pinned duʿaʾ source | no entry has these letters; they occur inside longer entries 160 |  |  |
| `content/lessons/7.5.md` b19 | غُفْرَانَكَ |  | match | 161 · Dua for Leaving the Toilet · Sahih (Albani). Abu Dawud: 30 | غُفْرَانَكَ | none: identical |
| `content/lessons/7.5.md` b20 | بِسْمِ ٱللَّهِ |  | differs | 169 · Dua Before Wudu (Ablution Dua) · Irwa'ul-Ghalil 1/122 ,Ibn Majah No. 397<br>327 · Power of Saying Bismillah · Sahih. Abu Dawud: 4982<br>346 · Dua for Qurbani (Bismillah) · Bukhari: 985<br>498 · Dua Before Eating (Bismillah) · Tirmidhi 4/254, No. 1858<br>536 · Dua for Protection and pain relief · Muslim: 2202, Sahih (Albani). Abu Dawud: 3891<br>840 · Dua Before Starting Anything (Bismillah) · Bukhari: 5376 | بِسْمِ اللَّهِ | content U+0671, recording U+0627 (at 7)<br>content U+064E, recording nothing (at 10)<br>content nothing, recording U+064E (at 12) |
| `content/lessons/7.5.md` b20 | (same string) |  | also compared | 149 · Dua Before Undressing (Bismillah) · Sahih (Albani). Tirmidhi: 606 | بِسْمِ اللَّه | content U+0671, recording U+0627 (at 7)<br>content U+064E, recording nothing (at 10)<br>content nothing, recording U+064E (at 12)<br>content U+0650, recording nothing (at 13) |
| `content/lessons/7.5.md` b21 | ٱلْحَمْدُ لِلَّهِ |  | differs | 31 · Most Powerful Dhikr and Dua in Islam · Hasan (Albani). Tirmidhi: 3383<br>468 · Dua for Sneezing · Bukhari: 6224<br>844 · Dua of eating Something or listening to good news (Alhamdulillah) · Ibn Majah: 3805<br>848 · Dua for Sneezing (Alhamdulillah) · [1] Bukhari: 6224 [2] Sahih. Tirmidhi: 2741<br>851 · Dua When Asked How Are You? · Ibn Majah: 3805 | اَلْحَمْدُ لِلَّهِ | content U+0671, recording U+0627 U+064E (at 0)<br>content U+064E, recording nothing (at 13)<br>content nothing, recording U+064E (at 15) |
| `content/lessons/7.5.md` b21 | (same string) |  | also compared | 501 · Dua of Eating and Drinking (Alhamdulillah) · Muslim: 2734 | اَلْحَمْدُ لِلَّهِ‎ | content U+0671, recording U+0627 U+064E (at 0)<br>content U+064E, recording nothing (at 13)<br>content nothing, recording U+064E (at 15)<br>content nothing, recording U+200E (at 17) |
| `content/lessons/7.8.md` b22 | ٱلْحَمْدُ لِلَّهِ رَبِّ ٱلْعَٰلَمِينَ |  | not in the recording · TODO(content): no entry in the pinned duʿaʾ source | no entry has these letters |  |  |
| `content/heart.yaml` states[0] | ٱلْحَمْدُ لِلَّهِ |  | differs | 31 · Most Powerful Dhikr and Dua in Islam · Hasan (Albani). Tirmidhi: 3383<br>468 · Dua for Sneezing · Bukhari: 6224<br>844 · Dua of eating Something or listening to good news (Alhamdulillah) · Ibn Majah: 3805<br>848 · Dua for Sneezing (Alhamdulillah) · [1] Bukhari: 6224 [2] Sahih. Tirmidhi: 2741<br>851 · Dua When Asked How Are You? · Ibn Majah: 3805 | اَلْحَمْدُ لِلَّهِ | content U+0671, recording U+0627 U+064E (at 0)<br>content U+064E, recording nothing (at 13)<br>content nothing, recording U+064E (at 15) |
| `content/heart.yaml` states[0] | (same string) |  | also compared | 501 · Dua of Eating and Drinking (Alhamdulillah) · Muslim: 2734 | اَلْحَمْدُ لِلَّهِ‎ | content U+0671, recording U+0627 U+064E (at 0)<br>content U+064E, recording nothing (at 13)<br>content nothing, recording U+064E (at 15)<br>content nothing, recording U+200E (at 17) |
| `content/heart.yaml` states[1] | أَسْتَغْفِرُ ٱللَّهَ |  | differs | 377 · Masnoon dua (Astaghfirullah) · Bukhari: 6307<br>850 · Dua for Speaking Bad Things (Astaghfirullah) · Sura Muhammad: 19 | أَسْتَغْفِرُ اللَّهَ | content U+0671, recording U+0627 (at 13)<br>content U+064E, recording nothing (at 16)<br>content nothing, recording U+064E (at 18) |
| `content/heart.yaml` states[1] | (same string) |  | also compared | 250 · Dua After Salah (Astaghfirullah) · Sahih Muslim: 591 | أَسْتَغْفِرُ اللَّهَ | content U+0623, recording U+0627 U+0654 (at 0)<br>content U+0671, recording U+0627 (at 13)<br>content U+064E, recording nothing (at 16)<br>content nothing, recording U+064E (at 18) |
| `content/heart.yaml` states[2] | ٱلشُّكْرُ لِلَّهِ |  | not in the recording · TODO(content): no entry in the pinned duʿaʾ source | no entry has these letters |  |  |
| `content/heart.yaml` states[3] | لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِٱللَّهِ |  | differs | 28 · Dua for Jannah (Lahaula Walaquwata) · Bukhari: 6384<br>782 · Benefits of Reciting La Hawla Wala Quwwata Illa Billah · Bukhari: 6384 | لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ | content U+064E, recording nothing (at 20, 28, 37)<br>content nothing, recording U+064E (at 22, 30, 39)<br>content U+0671, recording U+0627 (at 34) |

### 10.5 Kinds of difference

Each distinct difference, with the number of Names and the number of phrases that show it at least once. A phrase is counted against its first recording row in 10.4, the entry with the fewest differences.

| Content | Recording | Names | Phrases |
|---|---|---|---|
| nothing | U+060C | 0 | 2 |
| nothing | U+064E | 7 | 20 |
| nothing | U+064F | 0 | 1 |
| nothing | U+0650 | 1 | 4 |
| nothing | U+0652 | 1 | 4 |
| U+0020 | nothing | 1 | 0 |
| U+0020 U+06DD | U+060C | 0 | 2 |
| U+064E | nothing | 5 | 20 |
| U+064F | nothing | 1 | 1 |
| U+064F | U+064E | 1 | 0 |
| U+0650 | nothing | 2 | 4 |
| U+0651 | nothing | 1 | 0 |
| U+0652 | nothing | 6 | 0 |
| U+0652 U+0623 | U+0627 | 1 | 0 |
| U+0670 | nothing | 0 | 5 |
| U+0671 | U+0627 | 0 | 17 |
| U+0671 | U+0627 U+064E | 0 | 9 |
| U+06DD U+0020 | nothing | 0 | 1 |

### 10.6 Codepoints named in the differences

| Codepoint | Unicode name |
|---|---|
| U+0020 | SPACE |
| U+060C | ARABIC COMMA |
| U+0623 | ARABIC LETTER ALEF WITH HAMZA ABOVE |
| U+0625 | ARABIC LETTER ALEF WITH HAMZA BELOW |
| U+0627 | ARABIC LETTER ALEF |
| U+0640 | ARABIC TATWEEL |
| U+064E | ARABIC FATHA |
| U+064F | ARABIC DAMMA |
| U+0650 | ARABIC KASRA |
| U+0651 | ARABIC SHADDA |
| U+0652 | ARABIC SUKUN |
| U+0654 | ARABIC HAMZA ABOVE |
| U+0655 | ARABIC HAMZA BELOW |
| U+0670 | ARABIC LETTER SUPERSCRIPT ALEF |
| U+0671 | ARABIC LETTER ALEF WASLA |
| U+06DD | ARABIC END OF AYAH |
| U+200E | LEFT-TO-RIGHT MARK |

<!-- g1-31:end -->

### 10.7 What the comparison shows (reviewer, 10 Dec 2026, base `fb8872e`)

Written by hand from the tables above. It contains no Arabic; every string is in 10.1 to 10.4. Nothing under `content/` and no ReviewRecord was changed. G1-31 is no longer blocked on H-08: the recordings of 7 Dec 2026 hold the 99 Names and 1,001 duʿaʾ entries. The service was not called.

| Finding | Evidence | Reviewer | Josh |
|---|---|---|---|
| 83 of the 99 Names are codepoint-identical to the recording | 10.1, rows marked match | ✓ | |
| 16 Names differ in their Arabic: n: 5, 19, 25, 39, 40, 61, 66, 67, 73, 74, 80, 82, 85, 90, 91, 96 | 10.1. In 13 the two strings carry the same letters and differ in which marks are written or where (5, 19, 25, 39, 40, 61, 66, 73, 74, 80, 82, 90, 96). The other three: n: 67 has alef with hamza above (U+0623) in content where the recording has plain alef (U+0627); n: 85 has a space after the first word in content that the recording lacks; n: 91 ends in a damma (U+064F) in content and a fatha (U+064E) in the recording | question | |
| `content/names.yaml` says its text is islamicapi.com's as of 29 Nov 2026, and the recording of 7 Dec differs in those 16 | Either the service changed in those eight days or the prototype's text was adjusted before extraction. Nothing in the repo says which | question | |
| No transliteration is identical (0 of 99) | 10.2. Content writes a hyphen where the recording writes a space; 89 of the 99 differ only in that (counted apart from the tool, by replacing each hyphen with a space). The other 10 are spelled or capitalised differently | question | |
| 93 of 99 English names are identical | 10.2. Four differ in capitals or a hyphen (n: 53, 70, 78, 90). Two differ in the word: n: 91 "The Distresser" in content, "The Harmer" in the recording; n: 94 "The Guide" in content, "The Guider" in the recording | question | |
| 1 of 99 meanings is identical (n: 67) | 10.3. The other 98 are worded differently from the recording, while the `source:` line of `content/names.yaml` names islamicapi.com for "Names, translations and meanings". The repo does not record who reworded them or from what | question | |
| The duʿaʾ after wudu (`content/lessons/3.3.md` b7) is not codepoint-identical to entry 170, the entry 09 §0 and the PRD name | 10.4. Same letters. Content has a superscript alef the recording lacks (once) and alef wasla where the recording has alef (once); the recording has a sukun content lacks (twice); a fatha sits before the shadda in content and after it in the recording (four times). Entry 58 holds the same duʿaʾ with its hamzas encoded as separate marks | question | |
| The reference for that duʿaʾ | Content cites "Sahih Muslim 234". The recording's `reference` is "Muslim: 234 , 576" (entry 170) and "Muslim: 234" (entry 58) | question | |
| 09 §6.1 "each checked against its cited hadith" cannot be done from the repo | In the single-entry recording, the `hadith` block of entry 170 ends "Sahih Muslim 576" and its English describes a prostration during the recital of Surat al-Najm, not wudu. The wudu narration appears only in English, in the entry's `translation`. No hadith text is pinned anywhere in the repo. TODO(content): a pinned text for each cited hadith, or Josh's own check | question | |
| 1 phrase is codepoint-identical to a recording entry: `content/lessons/7.5.md` b19, entry 161 | 10.4. The entry's reference is "Sahih (Albani). Abu Dawud: 30"; 09 §6.2 lists Abu Dawud 30 among the daily duʿaʾ references. The lesson itself cites nothing | ✓ (text), question (reference) | |
| 22 more phrases have the letters of a recording entry and differ from it in marks or encoding | 10.4 and 10.5. The recurring kinds: alef wasla in content where the recording has alef, with or without a fatha; a vowel written before the shadda in content and after it in the recording (listed as one mark removed and the same mark added two places later); a superscript alef only in content; a sukun only in the recording; lines joined with a space and the end-of-ayah sign (U+06DD) in content where the recording has an Arabic comma (`3.11.md` b7, `6.4.md` b12); an Arabic comma only in the recording (`3.11.md` b7, `7.5.md` b15). `6.4.md` b12 also has one fatha (at 13) with no counterpart in the recording | question | |
| For those 22, content does not say which entry it came from | No phrase carries `apiRef` and none cites a reference. The tool found the entries by their letters, and several phrases have more than one entry (10.4 lists each). Whether any of them is the source is not recorded | question | |
| 22 phrases have no entry of their own in the recording | 10.4, rows marked TODO(content). Item 7 of the 2 Dec check classed five of them as Quran text (`2.2.md` b3, `3.5.md` b4 steps 2 and 3, `6.3.md` b8, `7.8.md` b22) and one as two Names (`2.4.md` b7). The other 16: `2.1.md` b1; `3.5.md` b4 step 5 phrases[0], steps 7, 10, 11 and 12; `3.6.md` b7, b9 and b12; `3.12.md` b23; `5.2.md` b6 and b8; `7.5.md` b3, b17 and b18; `content/heart.yaml` states[2]. TODO(content): a pinned source for each, since 09 §6.1 names only islamicapi.com for duʿaʾ text | question | |

**Not covered here.** The transliteration and English of the phrases (09 §6.1: our own renderings), the 58 Words and the imams' names. The tool's tests (`tools/source_check/tests`) pass locally but, like those of `tools/copy_prayer_fixtures`, are not in the `testpaths` of `tools/pyproject.toml`, so CI does not run them.


## Questions for Josh

1. 5:6 in lesson 1.4: is "…or you have touched women…" the English you want for words 34 to 36 (item 3)?
2. Quran outside `quran` blocks: should 2.2 b3, 3.5 steps 2 and 3, 6.3 b8 (surah 97, which would need adding to the snapshot) and 7.8 b22 become `quran` blocks checked by CT-4? Should the Opening bismillah keep its approved bytes or use the snapshot's (item 7)?
3. Duʿaʾ and dhikr: which source and reference should each block in the item 7 table carry? Only 3.3 b7 has one, and no duʿaʾ source file is in the repo.
4. The end-of-ayah sign between lines that are not Quran: keep or replace (item 7)?
5. Preview fixtures: are DEBUG-only Quran and duʿaʾ samples in Swift acceptable, or should previews load from the pack (item 8)?
6. 1.3 pass message names the testimony of faith as next while the path order is 1.4; and what counts as 3.7's "reviewed text" for its check-in (item 1)?
7. The 16 Names whose Arabic differs from the recording (10.1): for each, keep content's string or take the recording's? And is the 29 Nov date in `content/names.yaml` still the right description of where the text came from (item 10)?
8. Names in English: keep content's hyphenated transliterations and its six different English names (10.2)? Where do the 98 reworded meanings come from, and should the `source:` line say so (10.3)?
9. Duʿaʾ after wudu (`3.3.md` b7): should the text be the recording's entry 170 codepoint for codepoint, or is the prototype's fuller marking intended? Which reference should the lesson show, given the recording's "Muslim: 234 , 576" (item 10)?
10. The 22 phrases that share letters with a recording entry: is islamicapi.com their source, and if so which entry for each? If not, which source should each be checked against (10.4)?
11. The 16 duʿaʾ and dhikr phrases with no entry in the recording, and the hadith texts that 09 §6.1 says each duʿaʾ is checked against: which pinned source should be added for them (TODO(content), item 10)?
