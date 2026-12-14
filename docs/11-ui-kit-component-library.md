# 11 · UI Kit / Component Library

**Product:** Usool · **Status:** v2.0 · **Last updated:** 1 Dec 2026
**Built from:** 03 Design System tokens (`UsoolDesign`) · **Lives in:** `ios/Packages/UsoolUI` (SwiftUI), with a `#Preview` for every variant and a component catalog screen in debug builds
**v2.0 change:** components are SwiftUI views, not React Native. Storybook is replaced by Xcode previews plus snapshot tests; TalkBack checks are dropped (iOS only).

---

## 1. How this tracker works (and why it's honest)

Each component has five status columns. A tick only goes in when there is proof, and the proof is linked in the PR that changes the tick.

| Column | Means | Proof required |
|---|---|---|
| **Proto** | Exists in the Claude Design prototype | Frame name where it appears |
| **Code** | Implemented in `UsoolUI` | Merged PR |
| **Preview** | `#Preview` for every variant and state, and listed in the debug component catalog | File path |
| **Test** | Snapshot tests (default text and AX3) plus interaction tests where it has behaviour, written before the view | Test file path, CI green |
| **A11y** | Checked with VoiceOver, at AX5 text, with Reduce Motion, and passes `performAccessibilityAudit()` in the catalog | Checklist in the PR, approved by `test-runner` |

Legend: ✅ done · 🟡 in progress · ⬜ not started · ⚠️ exists but has a known issue (see notes)

**Today's honest state:** the prototype is HTML in a design canvas. **No app code exists yet**, so every Code, Preview, Test and A11y cell is ⬜. The Proto column shows what has been designed and where to copy it from. Agents update this file in the same PR as the component.

**Rule:** a screen may only be built from components that are at least Code ✅ + Preview ✅ + Test ✅. No one-off styled views in screens.

**Naming:** where a component name would clash with a SwiftUI type, it takes the `Usool` prefix (`UsoolText`, `UsoolButton`, `UsoolTabBar`, `UsoolDivider`). Everything else keeps the name below.

---

## 2. Summary

| Group | Components | Proto | Code | Preview | Test | A11y |
|---|---|---|---|---|---|---|
| Foundations & primitives | 12 | 12 | 0 | 0 | 0 | 0 |
| Navigation & structure | 7 | 6 (+1 new) | 0 | 0 | 0 | 0 |
| Learning | 14 | 13 (+1 new) | 0 | 0 | 0 | 0 |
| Arabic & content blocks | 8 | 8 | 0 | 0 | 0 | 0 |
| Four schools | 4 | 4 | 0 | 0 | 0 | 0 |
| Prayer & tools | 12 | 12 | 0 | 0 | 0 | 0 |
| Words, Names & Heart | 7 | 7 | 0 | 0 | 0 | 0 |
| Circle & onboarding | 8 | 6 (+2 new) | 0 | 0 | 0 | 0 |
| System (new for the app) | 8 | 0 | 0 | 0 | 0 | 0 |
| **Total** | **80** | **68 designed, 12 new** | **0** | **0** | **0** | **0** |

80 components: `NotesLockGate` (new in v2.0) takes the System slot that `ShareCard` held in v1.0 (`ShareCard` moves to Phase 2 with the shareable guide images, Growth §3.3), and `AskTeacherCard` was removed on 1 Dec 2026 along with the Ask a teacher feature.

---

## 3. Inventory

### 3.1 Foundations & primitives

| Component | Variants / states | Proto | Code | Preview | Test | A11y | Notes |
|---|---|---|---|---|---|---|---|
| `UsoolText` | display, title.l/m/s, headline, body.l/body/body.s/body.xs, caption, caption.s, micro, kicker | ✅ all frames | ✅ | ✅ | ✅ | 🟡 | Wraps `Text`; token fonts with `relativeTo:` so Dynamic Type scales; no size below 12 G0-18 to G0-25: `UsoolUI/Primitives/UsoolText.swift`, `UsoolTextTests.swift`, catalog page. A11y 🟡: unit and UI checks pass, but the catalog audit still reports open items (backlog G0-25). |
| `ArabicText` | quran, l, m, s; `hidden` | ✅ 00, 01, 08, lessons | ✅ | ✅ | ✅ | 🟡 | Amiri; `.environment(\.layoutDirection, .rightToLeft)` on this view only; `AttributedString` with `accessibilitySpeechLanguage = "ar"`; extra line spacing token G0-18 to G0-25: `UsoolUI/Primitives/ArabicText.swift`, `ArabicTextTests.swift`, catalog page. A11y 🟡: unit and UI checks pass, but the catalog audit still reports open items (backlog G0-25). |
| `UsoolButton` | primary (green pill 56), secondary (white pill 44 with green text), on-dark (white on black), ghost link | ✅ 04, 05, 00, 02 | ✅ | ✅ | ✅ | 🟡 | `ButtonStyle`s. Primary is `#007A00`, never `#009000` G0-18 to G0-25: `UsoolUI/Primitives/UsoolButton.swift`, `UsoolButtonTests.swift`, catalog page. A11y 🟡: unit and UI checks pass, but the catalog audit still reports open items (backlog G0-25). |
| `IconButton` | 44 round, white with border | ✅ 02 header, lessons back | ✅ | ✅ | ✅ | 🟡 | Initializer requires an accessibility label (no label-less init) G0-18 to G0-25: `UsoolUI/Primitives/IconButton.swift`, `IconButtonTests.swift`, catalog page. A11y 🟡: unit and UI checks pass, but the catalog audit still reports open items (backlog G0-25). |
| `Card` | default (white, 1 pt border, r20), feature (black, r22), tint-gold, tint-green, outlined-gold (next prayer) | ✅ everywhere | ✅ | ✅ | ✅ | 🟡 | G0-18 to G0-25: `UsoolUI/Primitives/Card.swift`, `CardTests.swift`, catalog page. `compact: true` (12 pt top and bottom, 16 at the sides, 8 between rows) is for dense list cards such as the Prayer tab's (`CardMetrics`); the default is unchanged. A11y 🟡: unit and UI checks pass, but the catalog audit still reports open items (backlog G0-25). |
| `Tag` | essential (green), recommended (gold), school (×5), neutral | ✅ 02, 03, 06 | ✅ | ✅ | ✅ | 🟡 | Text label always present G0-18 to G0-25: `UsoolUI/Primitives/Tag.swift`, `TagTests.swift`, catalog page. A11y 🟡: unit and UI checks pass, but the catalog audit still reports open items (backlog G0-25). |
| `ProgressBar` | green, gold; heights 5 and 6 | ✅ 02, 03 | ✅ | ✅ | ✅ | 🟡 | `.accessibilityValue("27 percent")` G0-18 to G0-25: `UsoolUI/Primitives/ProgressBar.swift`, `ProgressBarTests.swift`, catalog page. A11y 🟡: unit and UI checks pass, but the catalog audit still reports open items (backlog G0-25). |
| `SegmentedProgress` | n segments: done green, current gold, todo grey | ✅ 05 | ⬜ | ⬜ | ⬜ | ⬜ | |
| `Chip` / `ChipGroup` | single-select; school-coloured selected | ✅ 01, 03, 13 | ⬜ | ⬜ | ⬜ | ⬜ | `.isSelected` trait; group announces "1 of 5" |
| `OptionCard` | radio option with label + sub-label; selected (2 pt green) | ✅ 01 | ⬜ | ⬜ | ⬜ | ⬜ | |
| `TextArea` | intention field, 3 to 5 lines | ✅ 01 | ⬜ | ⬜ | ⬜ | ⬜ | `TextField(axis: .vertical)`; stored on device only |
| `UsoolDivider` | subtle | ✅ lessons | ✅ | ✅ | ✅ | 🟡 | Consolidate `#E6E4DD` and `#E7E5DE` G1-41/42: `UsoolUI/Primitives/UsoolDivider.swift`, `UsoolDividerTests.swift`, catalog page. Catalog audit in `make test-ui` (every section, three runs in a row, 10 Dec 2026): no finding. A11y 🟡: the audit passes; the VoiceOver pass and the checklist that §1 asks for are owed (H-37). |

### 3.2 Navigation & structure

| Component | Variants / states | Proto | Code | Preview | Test | A11y | Notes |
|---|---|---|---|---|---|---|---|
| `UsoolTabBar` | 5 tabs: Today, Path, Prayer, Words, Heart; active green 700, inactive muted 600 | ✅ 02, 03, 07, 09, 10 | ✅ | ✅ | ✅ | 🟡 | Custom bar over a `TabView` with the system bar hidden; 78 pt + safe area; icons + labels always; `.isSelected` and "Tab, 2 of 5" G0-18 to G0-25: `UsoolUI/Navigation/UsoolTabBar.swift`, `UsoolTabBarTests.swift`, catalog page. A11y 🟡: unit and UI checks pass, but the catalog audit still reports open items (backlog G0-25). |
| `ScreenHeader` | greeting line + title + right icon buttons | ✅ 02, 03, 07 | ✅ | ✅ | ✅ | 🟡 | Greeting shows Hijri date; title has `.isHeader` G0-18 to G0-25: `UsoolUI/Navigation/ScreenHeader.swift`, `ScreenHeaderTests.swift`, catalog page. A11y 🟡: unit and UI checks pass, but the catalog audit still reports open items (backlog G0-25). |
| `LessonTopBar` | back, position ("1 / 8") | ⚠️ 04 | ✅ | ✅ | ✅ | 🟡 | Prototype 04 shows "2 / 4" for lesson 3; must derive from data G1-41/42: `UsoolUI/Navigation/LessonTopBar.swift`, `LessonTopBarTests.swift`, catalog page. Catalog audit in `make test-ui` (every section, three runs in a row, 10 Dec 2026): no finding. A11y 🟡: the audit passes; the VoiceOver pass and the checklist that §1 asks for are owed (H-37). |
| `LessonHeader` | kicker (Stage · Lesson n of m), title, meta (min read · Essential) | ✅ all lessons | ✅ | ✅ | ✅ | 🟡 | G0-18 to G0-25: `UsoolUI/Navigation/LessonHeader.swift`, `LessonHeaderTests.swift`, catalog page. A11y 🟡: unit and UI checks pass, but the catalog audit still reports open items (backlog G0-25). |
| `SectionHeading` | h2, h3 inside lessons | ✅ lessons | ✅ | ✅ | ✅ | 🟡 | `.accessibilityAddTraits(.isHeader)` and heading level for the rotor G1-37 to G1-40: `UsoolUI/Navigation/SectionHeading.swift`, `SectionHeadingTests.swift`, catalog page. Catalog audit in `make test-ui` (every section, three runs in a row, 10 Dec 2026): no finding. A11y 🟡: the audit passes; the VoiceOver pass and the checklist that §1 asks for are owed (H-37). |
| `NextLessonButton` | "Next: {title}" / "Check your understanding" / end of path | ✅ lessons, 7.8 | ✅ | ✅ | ✅ | 🟡 | G1-37 to G1-40: `UsoolUI/Navigation/NextLessonButton.swift`, `NextLessonButtonTests.swift`, catalog page. Catalog audit in `make test-ui` (every section, three runs in a row, 10 Dec 2026): no finding. A11y 🟡: the audit passes; the VoiceOver pass and the checklist that §1 asks for are owed (H-37). |
| `SettingsList` | grouped rows, toggles, pickers | ⬜ **NEW** | ⬜ | ⬜ | ⬜ | ⬜ | No Settings screen in prototype; styled `Form` sections in tokens |

### 3.3 Learning

| Component | Variants / states | Proto | Code | Preview | Test | A11y | Notes |
|---|---|---|---|---|---|---|---|
| `NextPrayerCard` | black feature card: kicker, name + time, Arabic name, description, 5 prayer ticks, CTA | ✅ 02 | ✅ | ✅ | ✅ | 🟡 | G2-03: `UsoolUI/Prayer/NextPrayerCard.swift`, `PrayerTickList.swift`, `TwoStyleTitle.swift`, `NextPrayerCardTests.swift`, catalog page. Hanafi ʿAsr is a different time and description passed in (the card composes no ruling). The Hanafi description is `today.prayerDesc.asrHanafi` (docs/09 §7.4) with `{standardAsr}` filled in; previews, catalog and tests get it, and every other sample, from `UsoolUI/Scripts/generate_prayer_preview_samples.py` (fixture plus app String Catalog), never by hand. No-location variant: no times, text from the caller (docs/09 §7.7 `empty.noLocation`), two closures. Each `Prayer` carries its `state` and the whole sentence VoiceOver says for it; `onToggle` and `onNotStartedTap` (the prayer's id) go out as closures. Five ticks in a row (6 pt between circle, name and time), as rows from the first accessibility size: time under the name, rows 8 pt apart (`stackedRowSpacing`), so no word breaks mid-word at AX5 on 375 pt. VoiceOver: five stops, one per tick; the printed names and times are hidden. The title uses `TwoStyleTitle`: the style's font and tracking (not below the no-ligature floor), as `UsoolText`. CTA is the shared secondary pill (1 pt border) on black. Fidelity: `docs/fidelity/g2/NextPrayerCard.png`. A11y 🟡: unit tests read the modifiers attached in the view value (`ViewReflection`: label, selected trait, hidden; this is what the view attaches, not what SwiftUI resolves, and every "not applied" assertion has a positive control); one layout test at AX3 and AX5 on 375 pt (every name and time on its own line, rows 8 pt apart); snapshots at default, AX3 and AX5 on 402 and 375 pt; the catalog audit and the VoiceOver pass are owed (H-37). |
| `PrayerTick` | todo (green ring), done (gold fill + check) | ✅ 02 | ✅ | ✅ | ✅ | 🟡 | G2-03: `UsoolUI/Prayer/PrayerTick.swift`, `PrayerTickTests.swift`, catalog page. State is one enum, `PrayerTickState` (todo, done, notStarted). Tappable toggle (static in the prototype, docs/11 §6 issue 4): todo reports `true`, done reports `false` through `onToggle`; holds no state; undo is the screen's job (G3). A not-started tick is dimmed (62%, not the prototype's 50%: 3:1 for the ring, 03 §8, H-39 (t)) but not disabled (PRD §6.3, H-39 d): a tap goes out through `onNotStartedTap` so the screen can show "{prayer} starts at {time}.", and it never toggles. VoiceOver: the caller passes one sentence as the label (`today.markedA11y` "Fajr, 6:04 AM, prayed"; `today.unmarkedA11y` "Fajr, 6:04 AM, not marked yet. Double-tap to mark as prayed."; `today.notStartedToast` "Fajr starts at 6:04 AM."), no value, no hint, and `.isSelected` when done. 30 pt circle, 44 pt hit area; the focus ring (3 pt, 2 pt offset) hugs the circle. Check is 10 pt (the prototype's 14 pt box holds an 8 pt glyph). Fidelity: `docs/fidelity/g2/PrayerTick.png`. A11y 🟡: unit tests read the modifiers attached in the view value (`ViewReflection`: label, selected trait, no `.disabled` on a not-started tick, focus ring on the circle; what the view attaches, not what SwiftUI resolves; each "not applied" assertion has a positive control, and a mutation run showed `.disabled` on the tick fails the test); contrast of the dimmed ring computed from the tokens (3:1); snapshots at default, AX3 and AX5 on 402 and 375 pt. No layout test: a tick has no text. The catalog audit and the VoiceOver pass are owed (H-37). |
| `ContinueCard` | kicker, Essential tag, title, meta, progress | ✅ 02 | ⬜ | ⬜ | ⬜ | ⬜ | |
| `DimensionCard` | Islam / Iman / Ihsan with gold bar | ✅ 02 | ⬜ | ⬜ | ⬜ | ⬜ | Define what % means (PRD §5.4) |
| `DhikrCounter` | round 56 pt button, n/10, wraps to 0 after 10 | ✅ 02 | ⬜ | ⬜ | ⬜ | ⬜ | `.sensoryFeedback(.increase)`; resets daily; `.accessibilityValue` |
| `StageAccordion` | badge (complete green / partial gold / none), dim label, title, done count, about, lesson rows | ✅ 03 | ⬜ | ⬜ | ⬜ | ⬜ | `DisclosureGroup` styled with tokens |
| `LessonRow` | done tick, now ring, not started; Essential tag | ✅ 03 | ⬜ | ⬜ | ⬜ | ⬜ | |
| `KeyPoints` | bulleted card | ✅ lessons | ✅ | ✅ | ✅ | 🟡 | G1-37 to G1-40: `UsoolUI/Learning/KeyPoints.swift`, `KeyPointsTests.swift`, catalog page. Catalog audit in `make test-ui` (every section, three runs in a row, 10 Dec 2026): no finding. A11y 🟡: the audit passes; the VoiceOver pass and the checklist that §1 asks for are owed (H-37). |
| `WordLinks` | chips linking to Words entries; a word with one label shows it alone (G1-48) | ✅ lessons | ✅ | ✅ | ✅ | 🟡 | Deep link to the card, not the top of Words G1-37 to G1-40: `UsoolUI/Learning/WordLinks.swift`, `WordLinksTests.swift`, catalog page. Catalog audit in `make test-ui` (every section, three runs in a row, 10 Dec 2026): no finding. A11y 🟡: the audit passes; the VoiceOver pass and the checklist that §1 asks for are owed (H-37). |
| `ReflectCard` | prompt; optional private note **NEW**; locked state when the notes lock is on | ✅ lessons | ✅ | ✅ | ✅ | 🟡 | Note stored on device only G1-41/42: `UsoolUI/Learning/ReflectCard.swift`, `ReflectCardTests.swift`, catalog page. Catalog audit in `make test-ui` (every section, three runs in a row, 10 Dec 2026): no finding. A11y 🟡: the audit passes; the VoiceOver pass and the checklist that §1 asks for are owed (H-37). |
| `QuizQuestion` | topic, prompt, options, verdict, why | ✅ 05 | ⬜ | ⬜ | ⬜ | ⬜ | |
| `AnswerOption` | idle, correct, wrong, disabled-after-answer | ✅ 05 | ⬜ | ⬜ | ⬜ | ⬜ | Posts a VoiceOver announcement with the result |
| `ResultCard` | score n of 3, message, next CTA, try again | ✅ 05 | ⬜ | ⬜ | ⬜ | ⬜ | |
| `LessonCompleteToast` | "Lesson complete" + tick | ⬜ **NEW** | ⬜ | ⬜ | ⬜ | ⬜ | Respect Reduce Motion |

### 3.4 Arabic & content blocks

| Component | Variants / states | Proto | Code | Preview | Test | A11y | Notes |
|---|---|---|---|---|---|---|---|
| `PhraseBlock` | Arabic + transliteration + English; source line; hide-Arabic | ✅ 06, 08, 2.1, 7.5 | ✅ | ✅ | ✅ | 🟡 | The most important component in the app. VoiceOver order: Arabic (Arabic voice), transliteration, English, source G1-37 to G1-40: `UsoolUI/Blocks/PhraseBlock.swift`, `PhraseBlockTests.swift`, catalog page. Catalog audit in `make test-ui` (every section, three runs in a row, 10 Dec 2026): sections 1 and 2: no finding; section 3 (the takbir, Quran style): "Text clipped" on the Arabic takbir, with the same frame in all three runs. Josh approved this as an exact exception on 10 Dec 2026 (H-34), as on the ArabicText page (H-28); with it, `make test-ui` passes. A11y 🟡: the audit passes; the VoiceOver pass and the checklist that §1 asks for are owed (H-37). |
| `QuranBlock` | multi-verse with ۝; reference "Quran 62:9" | ✅ 08, 2.2, 5.7, 6.2 | ✅ | ✅ | ✅ | 🟡 | Text from verified source only G1-37 to G1-40: `UsoolUI/Blocks/QuranBlock.swift`, `QuranBlockTests.swift`, catalog page. Catalog audit in `make test-ui` (every section, three runs in a row, 10 Dec 2026): no finding. A11y 🟡: the audit passes; the VoiceOver pass and the checklist that §1 asks for are owed (H-37). |
| `QuoteBlock` | Quran or hadith in English with reference | ✅ 6.2, 4.x | ✅ | ✅ | ✅ | 🟡 | G1-37 to G1-40: `UsoolUI/Blocks/QuoteBlock.swift`, `QuoteBlockTests.swift`, catalog page. Catalog audit in `make test-ui` (every section, three runs in a row, 10 Dec 2026): no finding. A11y 🟡: the audit passes; the VoiceOver pass and the checklist that §1 asks for are owed (H-37). |
| `StepCard` | number badge, title, count ("3 times"), Essential/Recommended tag, body | ✅ 06, 3.4, 6.2 | ✅ | ✅ | ✅ | 🟡 | G1-37 to G1-40: `UsoolUI/Blocks/StepCard.swift`, `StepCardTests.swift`, catalog page. Catalog audit in `make test-ui` (every section, three runs in a row, 10 Dec 2026): no finding. A11y 🟡: the audit passes; the VoiceOver pass and the checklist that §1 asks for are owed (H-37). |
| `ChecklistCard` | "Before you begin", "Make wudu again after any of these" | ✅ 06, 07, 08 | ✅ | ✅ | ✅ | 🟡 | G1-37 to G1-40: `UsoolUI/Blocks/ChecklistCard.swift`, `ChecklistCardTests.swift`, catalog page. Catalog audit in `make test-ui` (every section, three runs in a row, 10 Dec 2026): no finding. A11y 🟡: the audit passes; the VoiceOver pass and the checklist that §1 asks for are owed (H-37). |
| `RichText` | **NEW** G1-48: public prose view, `**bold**` and `*italic*` only, one markup parser for UsoolUI and the lesson renderer | ✅ lessons | ✅ | ✅ | ✅ | 🟡 | `UsoolUI/Support/InlineMarkup.swift`, `InlineMarkupTests.swift`, `RichTextTests.swift`. A11y 🟡: reads as one text element; no catalog page. |
| `Callout` | note, learning-aid disclaimer | ✅ 08, 12 | ✅ | ✅ | ✅ | 🟡 | G1-37 to G1-40: `UsoolUI/Blocks/Callout.swift`, `CalloutTests.swift`, catalog page. Catalog audit in `make test-ui` (every section, three runs in a row, 10 Dec 2026): no finding. A11y 🟡: the audit passes; the VoiceOver pass and the checklist that §1 asks for are owed (H-37). |
| `DataTable` | 2 to 4 columns | ✅ 08b, 7.2 | ✅ | ✅ | ✅ | 🟡 | `ViewThatFits` or `dynamicTypeSize.isAccessibilitySize` switches to stacked rows G1-41/42: `UsoolUI/Content/DataTable.swift`, `DataTableTests.swift`, catalog page. The column names are one header element and every row is a static-text element reading its column names. Catalog audit in `make test-ui` (every section, three runs in a row, 10 Dec 2026): no finding. A11y 🟡: the audit passes; the VoiceOver pass and the checklist that §1 asks for are owed (H-37). |
| `PrayerStep` | "Step n of 12 · Standing", title, instruction, PhraseBlock, school note | ✅ 08 | ✅ | ✅ | ✅ | 🟡 | G1-43: `UsoolUI/Prayer/PrayerStep.swift`, `PrayerStepTests.swift`, catalog page. Label is data; figure is decorative; phrases use the PhraseBlock panel (no card in a card). Catalog audit in `make test-ui` (every section, three runs in a row, 10 Dec 2026): sections 3 and 4 (Arabic hidden; no phrase): no finding; sections 1 and 2: "Text clipped" on the Arabic takbir, with the same frames in all three runs. Josh approved this as an exact exception on 10 Dec 2026 (H-34), as on the ArabicText page (H-28); with it, `make test-ui` passes. A11y 🟡: the audit passes; the VoiceOver pass and the checklist that §1 asks for are owed (H-37). |

### 3.5 Four schools

| Component | Variants / states | Proto | Code | Preview | Test | A11y | Notes |
|---|---|---|---|---|---|---|---|
| `SchoolDiffCard` | optional heading (G1-48: none shows the topic alone), topic + 4 rulings; grouped chips when schools agree ("Shafiʿi Hanbali") | ✅ 3.2, 3.4, 6.2, 12, 08b | ✅ | ✅ | ✅ | 🟡 | User's school row highlighted **NEW** G1-41/42: `UsoolUI/Schools/SchoolDiffCard.swift`, `SchoolDiffCardTests.swift`, catalog page. Catalog audit in `make test-ui` (every section, three runs in a row, 10 Dec 2026): no finding. A11y 🟡: the audit passes; the VoiceOver pass and the checklist that §1 asks for are owed (H-37). |
| `SchoolFooter` | "This page follows the Maliki school… All four are sound…" | ✅ lessons | ✅ | ✅ | ✅ | 🟡 | Text from Content Spec G1-41/42: `UsoolUI/Schools/SchoolFooter.swift`, `SchoolFooterTests.swift`, catalog page. Catalog audit in `make test-ui` (every section, three runs in a row, 10 Dec 2026): no finding. A11y 🟡: the audit passes; the VoiceOver pass and the checklist that §1 asks for are owed (H-37). |
| `ImamCard` | school, Arabic name, full name, dates, city, summary, regions | ✅ 1.4 | ✅ | ✅ | ✅ | 🟡 | G1-43: `UsoolUI/Schools/ImamCard.swift`, `ImamCardTests.swift`, catalog page. Text is one string, one paragraph per line. Catalog audit in `make test-ui` (every section, three runs in a row, 10 Dec 2026): no finding. A11y 🟡: the audit passes; the VoiceOver pass and the checklist that §1 asks for are owed (H-37). |
| `SchoolFilter` | All / Hanafi / Maliki / Shafiʿi / Hanbali | ✅ 13, 13b | ⬜ | ⬜ | ⬜ | ⬜ | Defaults to user's school |

### 3.6 Prayer & tools

| Component | Variants / states | Proto | Code | Preview | Test | A11y | Notes |
|---|---|---|---|---|---|---|---|
| `PrayerTimeCard` | name · English, units · voice, Arabic, time, window text, unit blocks; next (gold outline) | ✅ 07 | ✅ | ✅ | ✅ | 🟡 | G2-09: `UsoolUI/Prayer/PrayerTimeCard.swift`, `PrayerTimeCardTests.swift`, catalog page. Built on `Card(compact: true)`: 12 pt top and bottom, 16 at the sides, 8 between rows, as the prototype; radius 20 per 03 §4.1 (the prototype has 18) and headline 18 (nearest tokens). Title through `TwoStyleTitle`. Arabic name at `ArabicText` `.s` (22; the prototype uses 20). Next card: `outlinedGold` and its label starts "Next prayer:". The unit blocks are hidden from VoiceOver here because the name element says "4 units, all silent". At AX sizes the names sit above, then the time and the Arabic name share a row; a formatted time has a narrow no-break space before AM or PM and keeps its natural width, so when the two do not fit side by side the Arabic name goes under the time (`PrayerTimeHeader`). Fidelity: `docs/fidelity/g2/PrayerTimeCard.png`. A11y 🟡: unit tests read the modifiers attached in the view value (`ViewReflection`: label, hidden; what the view attaches, not what SwiftUI resolves); one layout test: Maghrib's `Date.FormatStyle` time at AX5 on 375 pt keeps its natural width on one line; snapshots at default, AX3 and AX5 on 402 and 375 pt (AX5 of the widest rows too). No layout test at AX3. The catalog audit and the VoiceOver pass are owed (H-37). |
| `UnitBlocks` | n blocks; aloud dark green, silent light green; legend | ✅ 07 | ✅ | ✅ | ✅ | 🟡 | G2-09: `UsoolUI/Prayer/UnitBlocks.swift` (with `UnitBlocksLegend`), `UnitBlocksTests.swift`, catalog page. Caller gives `units` and `firstTwoAloud` (Bool: the sources only ever say "first two aloud" or "all silent"); the text alternative "4 units, first two aloud" and the visible line "4 units · first two aloud" are the prototype's words, from the String Catalog (plural for units). Silent colour is `Brand.green` at 25% (exactly the prototype's #BFE3BF on white; no token). Fidelity: `docs/fidelity/g2/UnitBlocks.png`. A11y 🟡: unit tests cover the block states, the visible and spoken lines per prayer, plurals and the 3:1 contrast; no `ViewReflection` test and no layout test for this view; snapshots at default, AX3 and AX5 on 402 and 375 pt. The catalog audit and the VoiceOver pass are owed (H-37). |
| `QiblahMiniCard` | N marker, bearing, distance, "Open the compass"; pressed, disabled | ✅ 07 | ✅ | ✅ | ✅ | 🟡 | G2-11, fixed in G2-30: `UsoolUI/Tools/QiblahMiniCard.swift` (with `QiblahMiniDial` and `QiblahMiniDialGeometry`), `CompassPoint.swift`, `QiblahMiniCardTests.swift`, catalog page. One button (closure `onOpen`); `ButtonStyle` gives the 0.82 pressed opacity and the focus ring; `.disabled` dims to 0.5. VoiceOver hears one button, "Qiblah, 54.6 degrees from north, north-east. The Kaʿbah is 10,496 km away" (the two parts are joined by the UsoolUI catalog key `QiblahMiniCard.spoken`), hint "Open the compass"; the mini dial is hidden from it; `accessibilityInputLabels` has the visible "Open the compass" for Voice Control. Layout is chosen by text size and by whether the number fits: the dial sits beside the bearing at every size below the accessibility sizes, unless the number does not fit beside it, and stacks above it from AX1, so at 162 pt (375 pt phone) and 176 pt (402 pt phone) the caption wraps under the number ("from north," / "NE") as in the frame; a default snapshot pins the 176 pt width (the 162 pt one is `qiblahmini_half_default`). When the number does not fit in the room the dial leaves, the dial goes above the text too (`QiblahMiniBearingLayout`, with a hidden probe of the number as the stats strip has), so a three-digit bearing such as 295.2° (QA §4.3 QB-10, Jakarta) is never broken in the middle: a test measures it at xxLarge and xxxLarge in a 162 pt card and has a control that it would not fit beside the dial at xxxLarge. The mini dial is 44 pt as in the frame (ring radius 20, needle 16 pt each way, 4 pt either side; numbers in `QiblahMiniDialGeometry`) and the N is 12 pt bold drawn above the needle. A bearing that rounds to 360.0 shows and says 0.0. Differences from the prototype: built on `Card` (16 pt padding, radius 20, not 14 and 18); the N is 12 pt, not the frame's 7 pt (under the 12 pt minimum); value `titleS` (19) for 20 px. Fidelity: `docs/fidelity/g2/QiblahMiniCard.png`. A11y 🟡: unit tests on label, hint, input label, closure and the hidden dial; layout tests on the 44 pt dial and the two widths; default, AX3 and AX5 snapshots on both widths (also pressed and disabled); the catalog audit and the VoiceOver pass are owed (H-37). |
| `QiblahDial` | 300 pt dial (shrinks to fit, never grows), rotating rose, Kaʿbah marker, aligned state (green ring + tint + words), status text; compass off | ✅ Qiblah | ✅ | ✅ | ✅ | 🟡 | G2-10, fixed in G2-30: `UsoolUI/Tools/QiblahDial.swift`, `QiblahDialParts.swift` (geometry and `QiblahAnnouncementThrottle`), `QiblahFormat.swift`, `QiblahDialTests.swift`, catalog page. Drawn with `Canvas` and shapes, no images. `roseDegrees` is the caller's unwrapped, short-way angle (domain: the negative of the heading, accumulated), applied as given and animated by value, so 350 to 10 sweeps 20 degrees. Two rules for the caller, stated in the doc comment: the first heading after the compass was off goes the short way from rest, and going off rests the rose at the nearest multiple of 360 (a domain helper is queued separately). A test renders the dial and checks the rose follows the angle. Reduce Motion: no animation. `.sensoryFeedback(.success)` only on entering aligned. VoiceOver: one element (bearing to one decimal plus the status in words). Announcements go through the throttle: never more than one every 2 s (ARCHITECTURE §5.3, G3-12), only when the turn moved 5 degrees or more, except that a change into or out of aligned skips the 5 degrees but keeps the 2 s. The throttle answers speak, hold(after) or quiet, with `now()` read once per reading: a change that is due but comes too soon (a turn of 5 degrees or more included) is held and the held reading is spoken when the time is up (the view waits it out), so the last state is always said, VoiceOver's last words are never a stale number, and jitter at the edge of aligned cannot cut VoiceOver off. Staying aligned is silent. The one exception to the 2 s: turning the compass off and on again starts fresh (off forgets), so the first reading after it is spoken at once; a brief sensor dropout must therefore never be mapped to off (a note for G3-12). `statusText` is a `LocalizedStringResource`. A bearing that rounds to 360 shows and says 0. Differences from the prototype: status pill is a rounded rectangle of radius 26 (the frame's `border-radius: 26px`; the text wraps inside it at large sizes) in `bodyL` 16 for 17 px, white on `Green.s700` 007A00 for 009000, off pill `track` for #ECECEC; centre value `display` 30 for 34 px; Kaʿbah corner radius token 3 for 2; the centre text and N E S W stop growing at xxxLarge because the dial is a fixed drawing and the pill and the VoiceOver sentence carry the same text. The "at the Kaʿbah" state is the caller's decision. Fidelity: `docs/fidelity/g2/QiblahDial.png`. A11y 🟡: unit tests on label, throttle (a simulation of the view's hold and timer: a turn held and spoken at 2 s, edge jitter gives exactly two announcements 2 s apart), contrast and geometry; AX3 and AX5 snapshots on both widths (AX5 also for off and aligned); the catalog audit and the VoiceOver pass are owed (H-37). |
| `QiblahStats` | bearing, distance, from (place); three cells in a row, stacked at xLarge and above or when a word cannot fit its cell | ✅ Qiblah | ✅ | ✅ | ✅ | 🟡 | G2-11, fixed in G2-30: `UsoolUI/Tools/QiblahStats.swift`, `QiblahStatsLayout.swift`, `CompassPoint.swift`, `QiblahFormat.swift`, `QiblahStatsTests.swift`, catalog page. Numbers come in as values and are formatted with `Measurement` styles in the environment locale (`54.6° NE`, `10,496 km`; kilometres in every region); a bearing that rounds to 360.0 shows 0.0. The place is a display name from the caller and the view has no coordinates; the note under it is a `LocalizedStringResource`. `CompassPoint` is its own public type (same raw values as the domain's); the feature layer maps with an exhaustive `switch`. VoiceOver says "north-east", not "N E", in the same words as the mini card: "Qiblah, 54.6 degrees from north, north-east"; each cell is one element with a full sentence. Layout: three equal cells, the place wrapping inside its cell as in the frame; the strip stacks only when a word that cannot break is wider than its cell (measured with a hidden probe of the cell's words) or from xLarge up. Cells are not `Card`s: the prototype's 12 pt padding and radius 16 (`UsoolRadius.l`) are kept. Values use `bodyL` (16) for 17 px and `body` (15) for the place. Fidelity: `docs/fidelity/g2/QiblahStats.png`. A11y 🟡: unit and layout tests on labels, formatting, wrapping and stacking; default, AX3 and AX5 snapshots on both widths, a long made-up word in the place cell (it stacks the strip) and a 375 pt snapshot of Jakarta with its own numbers from QA §4.3 QB-10 (295.2° NW, 7,920 km): no sample pairs a real place with another place's numbers; the catalog audit and the VoiceOver pass are owed (H-37). |
| `ManualDial` | "No compass here? Turn the dial" slider; 0 to 359, at the ends, disabled | ✅ Qiblah | ✅ | ✅ | ✅ | 🟡 | G2-11, fixed in G2-30: `UsoolUI/Tools/ManualDial.swift`, `ManualDialTests.swift`, catalog page. The heading is an input and changes go out through `onChange`. The control is the system `Slider` (0 to 359, step 1, tinted `Green.s700`), so it takes keyboard focus and arrow keys (Full Keyboard Access, Switch Control), VoiceOver's drag and Voice Control. What VoiceOver reads is expected, to be confirmed on a device (H-37), not a fact: the label then "Facing 55 degrees"; `.accessibilityAdjustableAction` moves 5 degrees a swipe, stops at 0 and 359 (no wrap, no callback at the end) and should replace the slider's own step and percentage value, so nothing is said twice; the visible label is hidden from VoiceOver. The slider's binding reports only real changes. Focus is drawn by the system on the slider; the card has no focus ring of its own (nothing in a ring on the card could ever be focused). Snapshots draw a plain diagram of the system slider (`ImageRenderer` shows a placeholder for a `Slider`): the tint up to the value, the track beyond it and a neutral thumb. It is a diagram, not the system slider's look. It sits behind an internal flag and shares `ManualDialMetrics` with the real control; a hosted-height test holds the two within 1 pt at default and AX3. Not a `ButtonStyle` control: no pressed opacity. Disabled is dimmed once: the real slider shows the system's disabled look and the card adds no opacity (the label turns `Text.muted`); the diagram, which has no system look, dims itself to 0.5. Differences from the prototype: the system slider replaces the browser's range input, and its focus indicator is the system's, not the 3 pt `brand.blue` ring with a 2 pt offset of 03 §6 (the card has no focus ring of its own); label `caption` bold (13). Fidelity: `docs/fidelity/g2/ManualDial.png` (the app side is a diagram of the system slider, not its look). A11y 🟡: unit tests on the adjustable step, bounds, value text, one label and one value, the adjustable action and the 44 pt row; AX3 and AX5 snapshots on both widths; the catalog audit and the VoiceOver pass are owed (H-37). |
| `FastingCard` | suhur ends, iftar, length, note | ✅ 07 | ✅ | ✅ | ✅ | 🟡 | G2-12: `UsoolUI/Prayer/FastingCard.swift` (with `FastingRow`), `FastingCardTests.swift`, catalog page. Every word and time is a required input (`title`, three `Line(label:value:)`, `note`), already formatted; the card computes nothing about fasting. Its words have no approved key (docs/09 §7, app catalog): the previews use the prototype's frame text from the fixture, generated by `UsoolUI/Scripts/generate_prayer_preview_samples.py` (marked "FRAME TEXT, NO KEY"). VoiceOver: five stops, chosen on purpose, one per line of information: the kicker (heading), "Suhur ends, 6:04 AM", "Iftar, 4:43 PM", "Length, 10h 39m" (each row one element, so a label is never apart from its time) and the note. A row keeps label and time on one line each while they fit and stacks them when they do not; a formatted time keeps its natural width. Standard `Card` (radius 20, padding 16: the prototype's 18 and 14 have no token). Kicker `.kicker` (0.06 em; the frame 0.05 em); note `.micro` (line 1.45; the frame 1.4). Fidelity: `docs/fidelity/g2/FastingCard.png`. A11y 🟡: unit tests read the modifiers attached in the view value (`ViewReflection`: label, header trait; what the view attaches, not what SwiftUI resolves; positive controls for the not-applied assertions); one layout test at AX5 on 375 pt (no word wider than the line, rows side by side or stacked, formatted times); snapshots at default, AX3 and AX5 on 402 and 375 pt at full width and at half width (162 pt) at the default size. At AX sizes the card is expected full width: the screen stacks it under the qiblah card (G3). The catalog audit and the VoiceOver pass are owed (H-37). |
| `AvoidTimesList` | sunrise, before noon, sunset spans | ✅ 07 | ✅ | ✅ | ✅ | 🟡 | G2-12: `UsoolUI/Prayer/AvoidTimesList.swift` (with `AvoidTimeRow`, `AvoidColumnsLayout`), `AvoidTimesListTests.swift`, catalog page. `title` and `items: [Item(label:span:)]` are required inputs; it renders exactly the items it is given (tested with 0, 1, 3, 4 and 5) and says nothing about a school. The words have no approved key (docs/09 §7, app catalog): previews use the prototype's frame text from the fixture (generated, marked "FRAME TEXT, NO KEY"). VoiceOver: the title is a heading and each span is one element, "Sunrise, 7:29–7:44". Equal columns while all spans fit side by side, one per line when they do not (large text, narrow phone). `Card(.tintGold, compact: true)`: radius 20 (the prototype's 18), 12 pt top and bottom (the frame 14), 16 at the sides, 8 between rows. Title `.bodyS` extrabold `Gold.s900`, label `.micro` `Gold.s700`, span `.caption` bold `Gold.s900`. Fidelity: `docs/fidelity/g2/AvoidTimesList.png` (bindings filled by hand). A11y 🟡: unit tests read the modifiers attached in the view value (`ViewReflection`: label, header trait; positive controls); layout tests at AX5 on 375 pt (no word wider than the line, rows stacked at their own heights) and at the default size on both phones (one row, not stacked); snapshots at default, AX3 and AX5 on 402 and 375 pt, and one and four spans at the default size. No layout test at AX3. The catalog audit and the VoiceOver pass are owed (H-37). |
| `NisabCard` | black card: updated date, gold 85 g, silver 595 g, per gram | ✅ 12 | ✅ | ✅ | ✅ | 🟡 | G1-44: `UsoolUI/Tools/NisabCard.swift`, `NisabCardTests.swift`, catalog page. Plain values in, `FormatStyle.Currency`, no figures inside. Currency from settings. Inner tiles are `Text.onDark` at 12% (prototype #1F1F1F has no token). The tiles stack from xLarge so the per-gram line never splits. Catalog audit in `make test-ui` (every section, three runs in a row, 10 Dec 2026): no finding. A11y 🟡: the audit passes; the VoiceOver pass and the checklist that §1 asks for are owed (H-37). |
| `ZakatCalculator` | numeric input, three result states | ✅ 12 | ✅ | ✅ | ✅ | 🟡 | G1-44: `UsoolUI/Tools/ZakatCalculator.swift`, `ZakatCalculatorTests.swift`, catalog page. `.keyboardType(.decimalPad)`; result comes from a caller closure; empty field shows an icon and text error. Snapshots draw a static field (ImageRenderer cannot draw a TextField). The amount field wraps (`axis: .vertical`, 1 to 4 lines). Catalog audit in `make test-ui` (every section, three runs in a row, 10 Dec 2026): no finding. A11y 🟡: the audit passes; the VoiceOver pass and the checklist that §1 asks for are owed (H-37). |
| `RecipientGrid` | 8 categories | ✅ 12 | ✅ | ✅ | ✅ | 🟡 | G1-44: `UsoolUI/Tools/RecipientGrid.swift`, `RecipientGridTests.swift`, catalog page. Wrapping chips, as in the prototype. Catalog audit in `make test-ui` (every section, three runs in a row, 10 Dec 2026): no finding. A11y 🟡: the audit passes; the VoiceOver pass and the checklist that §1 asks for are owed (H-37). |
| `PrayerStructureTable` | prayers × units, first two aloud, sittings | ✅ 08b | ✅ | ✅ | ✅ | 🟡 | G1-43: `UsoolUI/Prayer/PrayerStructureTable.swift`, `PrayerStructureTableTests.swift`, catalog page. Stacks from AX1. Catalog audit in `make test-ui` (every section, three runs in a row, 10 Dec 2026): no finding. A11y 🟡: the audit passes; the VoiceOver pass and the checklist that §1 asks for are owed (H-37). |

### 3.7 Words, Names & Heart

| Component | Variants / states | Proto | Code | Preview | Test | A11y | Notes |
|---|---|---|---|---|---|---|---|
| `WordCard` | transliteration · English, Arabic, definition | ✅ 09 | ⬜ | ⬜ | ⬜ | ⬜ | |
| `WordSetHeader` | set name, Arabic dimension, count | ✅ 09 | ⬜ | ⬜ | ⬜ | ⬜ | |
| `NamesEntryCard` | "ٱللَّه · The 99 Names of God" | ✅ 09 | ⬜ | ⬜ | ⬜ | ⬜ | |
| `NameCard` | number, transliteration, Arabic, English, meaning | ✅ 09b, 09c | ⬜ | ⬜ | ⬜ | ⬜ | One lazy list of 99 in the app |
| `HeartStateCard` | when, response, explanation, PhraseBlock | ✅ 10 | ⬜ | ⬜ | ⬜ | ⬜ | Selectable check-in **NEW** (tour shows it) |
| `ViceCard` | name · Arabic, description, Remedy | ✅ 10, 4.3 | ⬜ | ⬜ | ⬜ | ⬜ | |
| `VirtueCard` | name · Arabic, description | ✅ 10, 4.4 | ⬜ | ⬜ | ⬜ | ⬜ | |

### 3.8 Circle & onboarding

| Component | Variants / states | Proto | Code | Preview | Test | A11y | Notes |
|---|---|---|---|---|---|---|---|
| `SplashDedication` | Bismillah, logo, dedication, صَدَقَةٌ جَارِيَةٌ, loading bar, CTAs | ✅ 00 | ⬜ | ⬜ | ⬜ | ⬜ | Auto-advance; loading bar static with Reduce Motion |
| `WelcomeStep` | step n of 3 shell | ✅ 01 | ⬜ | ⬜ | ⬜ | ⬜ | |
| `TourOverlay` | 8 steps, tab highlight, tips, Back/Next, Skip | ✅ Tour component | ⬜ | ⬜ | ⬜ | ⬜ | One component, three profiles via parameters |
| `TourStartList` | "Your first three lessons" links | ✅ Tour component | ⬜ | ⬜ | ⬜ | ⬜ | |
| `MentorCard` | avatar initials, name, matched through, Message / Meet up | ⚠️ 11 | ⬜ | ⬜ | ⬜ | ⬜ | Placeholders in prototype; MVP shows the "Find a mentor" state instead |
| `NearYouList` | Friday prayer, new-Muslim circle rows | ⚠️ 11 | ⬜ | ⬜ | ⬜ | ⬜ | Fed by `/directory`, filtered on the device |
| `PermissionPrompt` | pre-permission explainer for location, compass, notifications, Face ID | ⬜ **NEW** | ⬜ | ⬜ | ⬜ | ⬜ | Shown before the system dialog |
| `PlacePicker` | search a city when location is off | ⬜ (prototype defaults to Toronto) | ⬜ | ⬜ | ⬜ | ⬜ | `MKLocalSearchCompleter` for cities; result coordinates stay on the device |

### 3.9 System (new for the app)

| Component | Variants / states | Proto | Code | Preview | Test | A11y | Notes |
|---|---|---|---|---|---|---|---|
| `EmptyState` | icon, title, body, action | ⬜ NEW | ⬜ | ⬜ | ⬜ | ⬜ | Copy in Content Spec §7 |
| `ErrorInline` | message + retry | ⬜ NEW | ⬜ | ⬜ | ⬜ | ⬜ | |
| `OfflineBanner` | "You're offline. Lessons and guides still work." | ⬜ NEW | ⬜ | ⬜ | ⬜ | ⬜ | Driven by `NWPathMonitor` in `UsoolPlatform` |
| `Skeleton` | line, card | ⬜ NEW | ⬜ | ⬜ | ⬜ | ⬜ | `.redacted(reason: .placeholder)` on real layouts where possible |
| `Toast` | success, info | ⬜ NEW | ⬜ | ⬜ | ⬜ | ⬜ | |
| `ConfirmSheet` | destructive confirm (Reset progress) | ⬜ NEW | ⬜ | ⬜ | ⬜ | ⬜ | `.confirmationDialog` styled with tokens |
| `ReportIssueSheet` | "Report an issue with this lesson" | ⬜ NEW | ⬜ | ⬜ | ⬜ | ⬜ | Sends lesson id + block id + text, no personal data |
| `NotesLockGate` | locked (button "Unlock"), unlocking, unlocked; hidden when no passcode is set | ⬜ NEW | ⬜ | ⬜ | ⬜ | ⬜ | Wraps intention and reflection views; takes an injected authenticator so it's testable. Replaces `ShareCard` from v1.0, which moves to Phase 2 (Growth §3.3) |

---

## 4. Component contract (every component)

```swift
// Every view in UsoolUI follows this shape
public struct ExampleCard: View {
  public enum Variant: CaseIterable { case standard, feature }   // variants are enums, never free strings
  let variant: Variant
  let title: LocalizedStringResource                          // copy comes in from the caller (String Catalog)
  let onTap: () -> Void                                        // events go out as closures
  public var body: some View { … }
}

#Preview("Standard") { ExampleCard(variant: .standard, title: "…", onTap: {}) }
#Preview("Feature, AX3") { ExampleCard(variant: .feature, title: "…", onTap: {}).dynamicTypeSize(.accessibility3) }
```

1. Values only from `UsoolDesign` (colours, fonts, spacing, radii, motion). No colour literals, no magic numbers (SwiftLint enforced).
2. Every interactive component: pressed state (opacity 0.82 via its `ButtonStyle`), disabled state, focus for Full Keyboard Access and Switch Control, 44 pt minimum hit area (`.contentShape` and `.frame(minWidth: 44, minHeight: 44)` if the visual is smaller).
3. Text scales with Dynamic Type; layouts tested at default, AX3 and (screens) AX5.
4. No component fetches data or touches `ModelContext`. Data comes in as values; screens own data.
5. Each component ships with: `ExampleCard.swift` (view + `#Preview` for every variant and state), `ExampleCardTests.swift` (snapshots + interaction + accessibility checks, written first), an entry in the debug component catalog, and its row in this file.
6. Accessibility: `.accessibilityElement(children:)` chosen on purpose, labels from the String Catalog, traits (`.isButton`, `.isHeader`, `.isSelected`), values for counters and progress.

---

## 5. Build order

Built in this order so screens can start as early as possible:

1. **Week 1 (G0):** UsoolText, ArabicText, UsoolButton, IconButton, Card, Tag, ProgressBar, UsoolTabBar, ScreenHeader, LessonHeader
2. **Week 2:** PhraseBlock, QuranBlock, StepCard, ChecklistCard, KeyPoints, WordLinks, ReflectCard, NextLessonButton, SchoolDiffCard, SchoolFooter
3. **Week 3:** NextPrayerCard, PrayerTick, ContinueCard, DimensionCard, DhikrCounter, StageAccordion, LessonRow, PrayerTimeCard, UnitBlocks, QuizQuestion, AnswerOption, ResultCard
4. **Week 4:** QiblahDial set, Nisab and Zakat set, Words and Names set, Heart set, Circle set, Tour, Splash, system components (including NotesLockGate)

Two `swiftui-builder` instances can split weeks 2 to 4 by group (Learning + Arabic + Schools on one; Prayer & tools + Words/Names/Heart + Circle + System on the other).

---

## 6. Known prototype issues to fix while porting

| # | Issue | Where | Fix |
|---|---|---|---|
| 1 | Tour says 52 lessons; Path has 49 | Tour component, step "path" | Derive the count from content data |
| 2 | Lesson 1.3 shows "2 / 4" | 04 Lesson | Derive from data |
| 3 | Two border greys (`#E6E4DD`, `#E7E5DE`) | Various | Use `border.subtle` |
| 4 | Prayer ticks are not tappable | 02 Today | Make them toggles with undo |
| 5 | Circle placeholders | 11 Circle | Real data or empty states |
| 6 | The 99 Names are split over two frames (canvas height limit) | 09b, 09c | One scrolling lazy list in the app. (08 and 08b stay separate: the Path treats them as lessons 3.5 and 3.6) |
| 7 | Today and Prayer show a fixed 29 Nov 2026 Toronto snapshot | 02, 07, Tour | Live data |
