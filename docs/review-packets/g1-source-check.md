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

## Questions for Josh

1. 5:6 in lesson 1.4: is "…or you have touched women…" the English you want for words 34 to 36 (item 3)?
2. Quran outside `quran` blocks: should 2.2 b3, 3.5 steps 2 and 3, 6.3 b8 (surah 97, which would need adding to the snapshot) and 7.8 b22 become `quran` blocks checked by CT-4? Should the Opening bismillah keep its approved bytes or use the snapshot's (item 7)?
3. Duʿaʾ and dhikr: which source and reference should each block in the item 7 table carry? Only 3.3 b7 has one, and no duʿaʾ source file is in the repo.
4. The end-of-ayah sign between lines that are not Quran: keep or replace (item 7)?
5. Preview fixtures: are DEBUG-only Quran and duʿaʾ samples in Swift acceptable, or should previews load from the pack (item 8)?
6. 1.3 pass message names the testimony of faith as next while the path order is 1.4; and what counts as 3.7's "reviewed text" for its check-in (item 1)?
