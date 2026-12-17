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
| `Card` | default (white, 1 pt border, r20), feature (black, r22), tint-gold, tint-green, outlined-gold (next prayer) | ✅ everywhere | ✅ | ✅ | ✅ | 🟡 | G0-18 to G0-25: `UsoolUI/Primitives/Card.swift`, `CardTests.swift`, catalog page. A11y 🟡: unit and UI checks pass, but the catalog audit still reports open items (backlog G0-25). |
| `Tag` | essential (green), recommended (gold), school (×5), neutral | ✅ 02, 03, 06 | ✅ | ✅ | ✅ | 🟡 | Text label always present G0-18 to G0-25: `UsoolUI/Primitives/Tag.swift`, `TagTests.swift`, catalog page. A11y 🟡: unit and UI checks pass, but the catalog audit still reports open items (backlog G0-25). |
| `ProgressBar` | green, gold; heights 5 and 6 | ✅ 02, 03 | ✅ | ✅ | ✅ | 🟡 | `.accessibilityValue("27 percent")` G0-18 to G0-25: `UsoolUI/Primitives/ProgressBar.swift`, `ProgressBarTests.swift`, catalog page. A11y 🟡: unit and UI checks pass, but the catalog audit still reports open items (backlog G0-25). |
| `SegmentedProgress` | n segments: done green, current gold, todo grey | ✅ 05 | ✅ | ✅ | ✅ | 🟡 | `.accessibilityValue("Question 2 of 3")`; all done reads "All 3 questions answered" G2-01: `UsoolUI/Primitives/SegmentedProgress.swift`, `SegmentedProgressTests.swift`, catalog page `PrimitiveG2CatalogPages.swift`, fidelity `docs/fidelity/g2/SegmentedProgress.png`. A11y 🟡: unit tests on states and spoken value, AX3 and AX5 snapshots at 402 and 375 pt; the catalog audit and the VoiceOver pass are owed (H-37). |
| `Chip` / `ChipGroup` | single-select; school-coloured selected | ✅ 01, 03, 13 | ✅ | ✅ | ✅ | 🟡 | `.isSelected` trait; group announces "1 of 5" G2-01: `UsoolUI/Primitives/Chip.swift` (`Chip`, `ChipGroup`), `ChipTests.swift`, catalog page `PrimitiveG2CatalogPages.swift`, fidelity `docs/fidelity/g2/Chip.png`. Selected is the school colour with white text, green when no school; pressed 0.82, disabled grey, focus ring. `WordLinks` chips are a different control (links, green tint) and stay as they are. A11y 🟡: unit tests on traits, position text, 44 pt and contrast of every state; AX3 and AX5 snapshots at 402 and 375 pt; the catalog audit and the VoiceOver pass are owed (H-37). |
| `OptionCard` | radio option with label + sub-label; selected (2 pt green) | ✅ 01 | ✅ | ✅ | ✅ | 🟡 | `.isSelected` trait; VoiceOver reads label then sub-label G2-02: `UsoolUI/Primitives/OptionCard.swift`, `OptionCardTests.swift`, catalog page `PrimitiveG2CatalogPages.swift`, fidelity `docs/fidelity/g2/OptionCard.png`. Selected is a 2 pt green border plus a filled radio mark; pressed 0.82, disabled grey, focus ring; 64 pt minimum height. A11y 🟡: unit tests on traits, spoken text, borders and contrast; AX3 and AX5 snapshots at 402 and 375 pt; the catalog audit and the VoiceOver pass are owed (H-37). |
| `TextArea` | intention field, 3 to 5 lines | ✅ 01 | ✅ | ✅ | ✅ | 🟡 | `TextField(axis: .vertical)`; stored on device only G2-02: `UsoolUI/Primitives/TextArea.swift`, `TextAreaTests.swift`, catalog page `PrimitiveG2CatalogPages.swift`, fidelity `docs/fidelity/g2/TextArea.png` (compared with the Circle frame's textarea; the intention field itself is not drawn in the prototype). 3 to 5 lines, 500-character limit enforced through the caller's binding; the view stores nothing. Snapshots draw a plain-text stand-in because `ImageRenderer` cannot draw a UIKit-hosted `TextField`. A11y 🟡: unit tests on the limit, binding, 44 pt and contrast; AX3 and AX5 snapshots at 402 and 375 pt; the catalog audit, typing in the real field and the VoiceOver pass are owed (H-37). |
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
| `NextPrayerCard` | black feature card: kicker, name + time, Arabic name, description, 5 prayer ticks, CTA | ✅ 02 | ⬜ | ⬜ | ⬜ | ⬜ | Hanafi ʿAsr variant text |
| `PrayerTick` | todo (green ring), done (gold fill + check) | ✅ 02 | ⬜ | ⬜ | ⬜ | ⬜ | Tappable to mark prayed **NEW** (static in prototype); `.isSelected` |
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
| `PrayerTimeCard` | name · English, units · voice, Arabic, time, window text, unit blocks; next (gold outline) | ✅ 07 | ⬜ | ⬜ | ⬜ | ⬜ | |
| `UnitBlocks` | n blocks; aloud dark green, silent light green; legend | ✅ 07 | ⬜ | ⬜ | ⬜ | ⬜ | Text alternative required ("4 units, first two aloud") |
| `QiblahMiniCard` | N marker, bearing, distance, "Open the compass" | ✅ 07 | ⬜ | ⬜ | ⬜ | ⬜ | |
| `QiblahDial` | 300 pt dial, rotating rose, Kaʿbah marker, aligned state (green ring + tint), status text | ✅ Qiblah | ⬜ | ⬜ | ⬜ | ⬜ | Drawn with `Canvas` or shapes; rotation via a short-way angle from `UsoolDomain`; VoiceOver announcement throttled; `.sensoryFeedback(.success)` on alignment |
| `QiblahStats` | bearing, distance, from (place) | ✅ Qiblah | ⬜ | ⬜ | ⬜ | ⬜ | |
| `ManualDial` | "No compass here? Turn the dial" slider | ✅ Qiblah | ⬜ | ⬜ | ⬜ | ⬜ | `.accessibilityAdjustableAction` |
| `FastingCard` | suhur ends, iftar, length, note | ✅ 07 | ⬜ | ⬜ | ⬜ | ⬜ | |
| `AvoidTimesList` | sunrise, before noon, sunset spans | ✅ 07 | ⬜ | ⬜ | ⬜ | ⬜ | |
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
| `SplashDedication` | Bismillah, logo, dedication, صَدَقَةٌ جَارِيَةٌ, loading bar, CTAs | ✅ 00 | ✅ | ✅ | ✅ | 🟡 | Auto-advance; loading bar static with Reduce Motion G2-15: `UsoolUI/System/SplashDedication.swift`, `SplashDedicationTests.swift`, catalog page `Catalog/LockOpeningG2CatalogPages.swift`, fidelity image `docs/fidelity/g2/SplashDedication.png` (founder gate: Josh approves it). Every string is an input (`opening.*` keys, Content Spec 7.1), generated into `Previews/OpeningG2PreviewSamples.swift` by `Scripts/generate_opening_preview_samples.py`; a test compares each sample scalar for scalar with the app catalog and 7.1 and fails on one changed scalar. No Arabic is typed outside the generated file (a test scans for it). Bismillah is `arabic.l`, the phrase `arabic.m`, through `ArabicText`. The frame has no "صَدَقَةٌ جَارِيَةٌ"; PRD 6.0 and 03 §3.3 add it under the dedication, so it is built there. No timer: the screen owns auto-advance (PRD 6.0), passes `progress` and two `SplashAction` closures; with Reduce Motion the bar is a fixed 40% fill and `progress` is ignored. VoiceOver order: Bismillah, dedication, Arabic, "Loading Usool", "Bismillah, let's begin", then the Welcome link (first launch only); logo, wordmark and rule are hidden. Snapshots at default, AX3, AX5 on 402 and 375 pt. A11y 🟡: unit tests read the order, labels, contrast and word fit; the catalog audit and the VoiceOver pass are owed (H-37). Differences from the frame are listed in the G2-15 report. |
| `WelcomeStep` | step n of 3 shell | ✅ 01 | ⬜ | ⬜ | ⬜ | ⬜ | |
| `TourOverlay` | 8 steps, tab highlight, tips, Back/Next, Skip | ✅ Tour component | ⬜ | ⬜ | ⬜ | ⬜ | One component, three profiles via parameters |
| `TourStartList` | "Your first three lessons" links | ✅ Tour component | ⬜ | ⬜ | ⬜ | ⬜ | |
| `MentorCard` | avatar initials, name, matched through, Message / Meet up | ⚠️ 11 | ✅ | ✅ | ✅ | 🟡 | G2-17, G2-35: `UsoolUI/Circle/MentorCard.swift`, `MentorCardTests.swift`, catalog page, fidelity image `docs/fidelity/g2/MentorCard.png`. Only the PRD §6.16 states are built: a black feature card with a title, a message and one `StateAction` button. "Ask {partner} for a mentor" (a partner is set) and "See masjids near you" are alternatives, so the card takes one action. The button fills the card's width (the frame's buttons are `flex: 1`) and the message is `captionS` (the frame's in-card secondary text is 12.5 px). Until `UsoolButton` can fill a secondary button, the card has its own small chrome (`MentorCardActionChrome`) with the same variant, height, focus ring and 0.82 pressed opacity. Every word is a required `LocalizedStringResource`, no defaults. The prototype's matched-mentor face (initials avatar, name, "Matched through", Message, Meet up) is not built: the PRD defines no matched mentor for the MVP. A11y 🟡: the header, the single button and its disabled state are read from the view with `ViewProbe`; the 44 pt target (hosted), contrast and the AX5 word-fit check (rendered view, 375 pt) pass in tests; the catalog audit and the VoiceOver pass are owed (H-37). |
| `NearYouList` | Friday prayer, new-Muslim circle rows | ⚠️ 11 | ✅ | ✅ | ✅ | 🟡 | Fed by `/directory`, filtered on the device G2-17, G2-35: `UsoolUI/Circle/NearYouList.swift`, `NearYouListTests.swift`, catalog page, fidelity image `docs/fidelity/g2/NearYouList.png`. Rows arrive as values (kind, title, name, time; no coordinates, no distance: the PRD does not say to show one). Rows have no action: neither PRD §6.16 nor the frame gives them one, so they are static, with no chevron and no pressed or disabled state. The Friday prayer row draws the frame's own masjid glyph (`MasjidGlyph`, a `Shape` scaled from the frame's 24-unit paths, `Circle.dc.html`) and the circle row keeps `person.2`. The two joins ("{name} · {time}" and the spoken "{title}, {name}, {time}") are String Catalog keys. An empty list shows the `EmptyState` the screen passes (Content Spec §7.7). Each row is one accessibility element. The "Don't see your masjid? Tell us" link is left to the screen. A11y 🟡: the one-element rows, the single header and the hidden tile are read from the view with `ViewProbe`; 44 pt rows (hosted), contrast and the AX5 word-fit check (rendered view, 375 pt) pass in tests; the catalog audit and the VoiceOver pass are owed (H-37). |
| `PermissionPrompt` | pre-permission explainer for location and notifications | ⬜ **NEW** | ✅ | ✅ | ✅ | 🟡 | Shown before the system dialog G2-18, G2-38: `UsoolUI/System/PermissionPrompt.swift`, `PermissionPromptTests.swift`, catalog page. Two kinds: `location` and `notifications`. There is no compass kind because the compass needs no permission on iOS (Content Spec §7.5; its tip, "Your phone's compass shows which way to turn", belongs on the Qiblah screen), and no Face ID kind because Face ID is asked only by the system prompt when the Settings toggle is switched on (docs/10 §2.2). Layout is `EmptyState`'s (icon tile, headline, sentence) with a primary continue `StateAction` and a secondary way out ("Not now", or "Choose a city instead" for location). Copy is a required `LocalizedStringResource` from the caller (§7.5). It requests nothing; the screen asks the system when `continueAction` runs. The package-wide `PackageImportsTests` checks that no source imports a framework that could ask. No prototype frame, so no fidelity image. A11y 🟡: header, hidden icon and the buttons' disabled state are read from the view with `ViewProbe`; 44 pt targets, 8 pt gap, contrast and the AX5 word-fit check pass in tests; the catalog audit and the VoiceOver pass are owed (H-37). |
| `PlacePicker` | search a city when location is off | ⬜ (prototype defaults to Toronto) | ✅ | ✅ | ✅ | 🟡 | `MKLocalSearchCompleter` for cities; result coordinates stay on the device G2-18, G2-38: `UsoolUI/System/PlacePicker.swift` (with `PlaceRows.swift`), `PlacePickerTests.swift`, catalog page. The view takes a query binding, a `State` (`idle`, `searching`, `results`, `noResults`, `failed`) and the copy, shows each `PlaceSuggestion` (opaque id, title, subtitle; no coordinate can reach it) as a row button with its own row style (pressed 0.82, focus ring, a muted disabled state), and reports the chosen one through `onSelect`; the error state is `ErrorInline` with a retry. The search model that turns typed text into a `State` is a view model with data access, so it is built in G3 in `UsoolFeatures`, with the live adapter in `UsoolPlatform`; neither is here. The live adapter must: keep one long-lived `MKLocalSearchCompleter`; never bias it with a location fix; return localities only; log and store nothing; round the chosen city to 2 decimal places before any network call; and get its own privacy review, because the typed text goes to Apple. The real `TextField` is kept; a hidden one-line `Text` in the field's font sets the box's height, so the snapshot's static field is the same height as the real one (a test measures both at three text sizes; the test host has no window scene, so they are measured in a hosting controller). The focus ring is drawn outside the box. No prototype frame, so no fidelity image. A11y 🟡: row elements, the hidden searching indicator and the disabled state are read from the view with `ViewProbe`; 44 pt rows and field, 8 pt gap, contrast and the AX5 word-fit check pass in tests. Copy gaps: the "searching" word, the no-results line, the error line and the field label have no approved city-search copy (previews use plainly synthetic text, and "Choose a city" and "Try again" as stand-ins); the catalog audit and the VoiceOver pass are owed (H-37). |

### 3.9 System (new for the app)

| Component | Variants / states | Proto | Code | Preview | Test | A11y | Notes |
|---|---|---|---|---|---|---|---|
| `EmptyState` | icon, title, body, action | ⬜ NEW | ✅ | ✅ | ✅ | 🟡 | Copy in Content Spec §7. G2-19, G2-35: `UsoolUI/System/EmptyState.swift` (with the shared `StateAction` in `System/StateAction.swift`), `EmptyStateTests.swift`, catalog page. Copy is a required `LocalizedStringResource` from the caller. Actions are `StateAction`s (title, closure, enabled flag): a primary green pill and an optional secondary button 8 pt below it, because 09 §7.7 gives `empty.noLocation` two actions ("Use my location", "Choose a city"). Decorative icon; the title has the header trait; the pill becomes a rounded rectangle from AX sizes so a wrapped title never turns it into a blob. No prototype frame, so no fidelity image. A11y 🟡: header, hidden icon, buttons and their disabled state are read from the view with `ViewProbe`; 44 pt targets (hosted), contrast and the AX5 word-fit check (the rendered view on 375 pt) pass in tests; the catalog audit and the VoiceOver pass are owed (H-37). Three variants one above the other are taller than the renderer's PNG limit at AX5 on 375 pt, so the AX5 baseline shows two actions and none. |
| `ErrorInline` | message + retry | ⬜ NEW | ✅ | ✅ | ✅ | 🟡 | G2-19, G2-35: `UsoolUI/System/ErrorInline.swift`, `ErrorInlineTests.swift`, catalog page. Optional title, required message and an optional `StateAction`, all copy from the caller. The action is optional because 09 §7.7 gives none for `error.timesOffline`, `compassNone` and `compassUnavailable`; the others are "Try again" and, for the magnetic-north compass message, "Open Settings". Icon `exclamationmark.circle.fill` (the kit's inline-error glyph, as in `ZakatCalculator`) plus words on the `Feedback.wrongFill` tint, so colour is never the only signal; the icon is hidden and the title and message are one element. The view does not announce itself. A screen that shows it because a retry just failed announces the failure itself. No prototype frame, so no fidelity image. A11y 🟡: hidden icon, one text element and the button state are read from the view with `ViewProbe`; the 44 pt retry (hosted), contrast and the AX5 word-fit check (rendered view, 375 pt) pass in tests; the catalog audit and the VoiceOver pass are owed (H-37). |
| `OfflineBanner` | "You're offline. Lessons and guides still work." | ⬜ NEW | ✅ | ✅ | ✅ | 🟡 | Driven by `NWPathMonitor` in `UsoolPlatform` G2-19, G2-35: `UsoolUI/System/OfflineBanner.swift`, `OfflineBannerTests.swift`, catalog page. Takes only the copy (`banner.offline`, Content Spec §7.7) as a `LocalizedStringResource`; the screen decides when to show it, so the view has no network state. Decorative icon plus text, one combined static-text element, not a button and not a header. The view does not announce itself: a screen that loses its connection mid-session announces that itself. No prototype frame, so no fidelity image. A11y 🟡: the combined element, hidden icon and absence of a button or header are read from the view with `ViewProbe` (with a positive control); contrast and the AX5 word-fit check (rendered view, 375 pt) pass in tests; the catalog audit and the VoiceOver pass are owed (H-37). |
| `Skeleton` | line, card | ⬜ NEW | ✅ | ✅ | ✅ | 🟡 | `.redacted(reason: .placeholder)` on real layouts where possible G2-19, G2-35: `UsoolUI/System/Skeleton.swift`, `SkeletonTests.swift`, catalog page. `Skeleton(.line)` and `Skeleton(.card)` are real `UsoolText` and `Card` layouts redacted; `.skeleton(isLoading)` redacts a screen's own layout. Hidden from VoiceOver rather than labelled, because the only fitting word ("Loading") has no approved key; ignores taps; no shimmer (03 defines none), so Reduce Motion has nothing to stop. No prototype frame, so no fidelity image. A11y 🟡: the hidden attachment, the placeholder redaction and the hit-testing setting are read from the view with `ViewProbe`, with the loaded state as the control; the VoiceOver pass and the catalog audit are owed (H-37). |
| `Toast` | success, info | ⬜ NEW | ✅ | ✅ | ✅ | 🟡 | G2-20, G2-38: `UsoolUI/System/Toast.swift`, `ToastTests.swift`, catalog page. White card with a border (the look of `ErrorInline`'s layout and `Card`'s fill), an icon, one message and at most one `StateAction` (the Undo case, a ghost button). Copy is a required `LocalizedStringResource` from the caller (Content Spec §7.4). The five-second Undo lifetime is PRD §6.3 ("Undo snackbar for 5 s") and the screen's: `Toast.undoLifetime` names it, `Toast.animation(reduceMotion:)` is what the screen animates with, and the view holds no timer; it reports the action then the dismissal through closures. With Reduce Motion it appears and leaves with no movement and no fade; otherwise it rises and fades. Announced to VoiceOver when it appears and again when its message changes (both actions are read off the view and run). Decorative icon, a different shape per variant, so colour is never the only signal. No prototype frame, so no fidelity image. A11y 🟡: the announcements, hidden icon and disabled action are read from the view with `ViewProbe` (`ViewProbeTests` are its positive controls); 44 pt action, 8 pt gap, contrast and the AX5 word-fit check on 375 pt pass in tests; the catalog audit and the VoiceOver pass are owed (H-37). |
| `ConfirmSheet` | destructive confirm (Reset progress) | ⬜ NEW | ✅ | ✅ | ✅ | 🟡 | `.confirmationDialog` G2-20, G2-38: `UsoolUI/System/ConfirmSheet.swift`, `ConfirmSheetTests.swift`, catalog page. Built on the system `.confirmationDialog` (`View.confirmSheet(isPresented:_:)`), not a sheet drawn with tokens: the system gives the destructive role to VoiceOver and the person, handles AX5, Reduce Motion and keyboard focus; 03 §4.4 lets system sheets keep their own presentation; and a drawn sheet would need a destructive button style the kit does not have. The system dialog cannot be styled with tokens or drawn by the snapshot renderer, so it has no snapshot; a G3 UI test screenshots and audits the real dialog. Cancel is the default action (`.keyboardShortcut(.defaultAction)`; Apple's `confirmationDialog` documentation: "The default button will be shown with greater prominence. You can influence the default button by assigning it the defaultAction keyboard shortcut"). Title, message, destructive title, cancel title and both closures are required inputs (Content Spec §7.9, `privacy.reset.confirm`; the screen does the reset). The tests read the dialog's buttons off `actions()` (destructive role on the first, cancel role and the default shortcut on the second) and that the modifier is a confirmation dialog. No prototype frame, so no fidelity image. A11y 🟡: roles and the default action pass in tests; the catalog audit and the VoiceOver pass on the real dialog are owed (H-37). |
| `ReportIssueSheet` | "Report an issue with this lesson" | ⬜ NEW | ✅ | ✅ | ✅ | 🟡 | Sends lesson id + block id + text, no personal data G2-20: `UsoolUI/System/ReportIssueSheet.swift`, `ReportIssueSheetTests.swift`, catalog page. The content of a sheet the screen presents: title (header), the lesson title it is given, the approved explanation, one shared `TextArea` (500 characters) with its stand-in for snapshots (a hosted-height test holds them to the same height), the approved "what we receive" line, Send (primary) and Cancel (secondary) as `StateAction` buttons. Out through `onSend` goes the trimmed text only; the lesson id, block id and versions are the screen's, and the view has no name, email or identifier and no second field. Send is disabled while the text is empty or only spaces. Copy from Content Spec §7.10 as required `LocalizedStringResource`s (Cancel has no `report.*` key: open question). No prototype frame, so no fidelity image. The screen must prevent a double send: the view calls `onSend` each time Send is tapped and keeps no state, so the screen closes or disables the sheet when it runs. A11y 🟡: header trait, disabled Send, 44 pt targets, 8 pt gap, contrast and the AX5 word-fit check on 375 pt pass in tests; the catalog audit and the VoiceOver pass are owed (H-37). |
| `NotesLockGate` | locked (button "Unlock"), unlocking, unlocked; hidden when the notes lock is off (never while it is on; the feature layer maps device availability to a state, G3) | ⬜ NEW | ✅ | ✅ | ✅ | 🟡 | Wraps intention and reflection views; the unlock request goes out through a closure, so it is testable without LocalAuthentication. Replaces `ShareCard` from v1.0, which moves to Phase 2 (Growth §3.3) G2-21: `UsoolUI/System/NotesLockGate.swift`, `NotesLockGateTests.swift`, catalog page `Catalog/LockOpeningG2CatalogPages.swift`. The state (`NotesLockState`: locked, unlocking, unlocked, hidden) is an input; the wrapped view is a closure the gate calls only in `unlocked` and `hidden`, so while locked or unlocking it is never built, drawn or read (tests: build counter, accessibility-tree read, and two different notes render byte-identical pictures). Copy is `permissions.notes.locked` and `permissions.notes.unlock` (Content Spec 7.5), passed in; the locked card says only "Locked" and offers "Unlock". Unlocking disables the button and shows a spinner, or a still ellipsis with Reduce Motion. **Re-locking is immediate (G2-49):** only a change toward showing the content animates (a fade in); the change to locked has no animation and the wrapped view carries no removal transition, so the note is gone in the same frame the app goes to the background (tests: the rule for every pair of states, and the transition read off the view). Imports only SwiftUI and UsoolDesign. **Feature's, not the gate's (G3):** the `Biometrics` protocol and live `.deviceOwnerAuthentication` check in `UsoolPlatform` (ADR 026 §6), "unlock lasts until background" (no timer here), blanking the app-switcher picture, store file protection, and the on-device half of SP-9. A11y 🟡: unit tests read the tree, buttons, 44 pt, contrast and word fit; AX3 and AX5 snapshots on both widths; the catalog audit and the VoiceOver pass are owed (H-37). |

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
