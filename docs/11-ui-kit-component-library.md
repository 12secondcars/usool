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
| `UsoolText` | display, title.l/m/s, headline, body.l/body/body.s/body.xs, caption, caption.s, micro, kicker | ✅ all frames | ✅ | ✅ | ✅ | 🟡 | Wraps `Text`; token fonts with `relativeTo:` so Dynamic Type scales; tracking is the table's own (G2-50: -0.01em on titleM, titleS and headline, -0.02em on display and titleL, scaled exactly; a hairline +0.01 pt only where the table has none, because any non-zero tracking already turns the fi/fl ligatures off, PRD §9 #14); no size below 12 G0-18 to G0-25: `UsoolUI/Primitives/UsoolText.swift`, `UsoolTextTests.swift`, catalog page. A11y 🟡: unit and UI checks pass, but the catalog audit still reports open items (backlog G0-25). |
| `ArabicText` | quran, l, m, s; `hidden` | ✅ 00, 01, 08, lessons | ✅ | ✅ | ✅ | 🟡 | Amiri; `.environment(\.layoutDirection, .rightToLeft)` on this view only; `AttributedString` with `accessibilitySpeechLanguage = "ar"`; extra line spacing token G0-18 to G0-25: `UsoolUI/Primitives/ArabicText.swift`, `ArabicTextTests.swift`, catalog page. A11y 🟡: unit and UI checks pass, but the catalog audit still reports open items (backlog G0-25). |
| `UsoolButton` | primary (green pill 56), secondary (white pill 44 with green text), on-dark (white on black), ghost link | ✅ 04, 05, 00, 02 | ✅ | ✅ | ✅ | 🟡 | `ButtonStyle`s. Primary is `#007A00`, never `#009000` G0-18 to G0-25: `UsoolUI/Primitives/UsoolButton.swift`, `UsoolButtonTests.swift`, catalog page. A11y 🟡: unit and UI checks pass, but the catalog audit still reports open items (backlog G0-25). ADR 025: text buttons are a continuous `RoundedRectangle` with radius half the standard height (28 for 56, 22 for 44) at every text size, so a wrapped title is not cut by the corners; 24 pt sides, 16 pt at accessibility sizes, for every variant; the button takes its ideal height (`fixedSize`); pressed, the whole control fades to 0.82 as one layer and does not fade when disabled by itself or an ancestor. Icon buttons are `Circle()`. |
| `IconButton` | 44 round, white with border | ✅ 02 header, lessons back | ✅ | ✅ | ✅ | 🟡 | Initializer requires an accessibility label (no label-less init) G0-18 to G0-25: `UsoolUI/Primitives/IconButton.swift`, `IconButtonTests.swift`, catalog page. A11y 🟡: unit and UI checks pass, but the catalog audit still reports open items (backlog G0-25). |
| `Card` | default (white, 1 pt border, r20), feature (black, r22), tint-gold, tint-green, outlined-gold (next prayer) | ✅ everywhere | ✅ | ✅ | ✅ | 🟡 | G0-18 to G0-25: `UsoolUI/Primitives/Card.swift`, `CardTests.swift`, catalog page. A11y 🟡: unit and UI checks pass, but the catalog audit still reports open items (backlog G0-25). |
| `Tag` | essential (green), recommended (gold), school (×5), neutral | ✅ 02, 03, 06 | ✅ | ✅ | ✅ | 🟡 | Text label always present G0-18 to G0-25: `UsoolUI/Primitives/Tag.swift`, `TagTests.swift`, catalog page. A11y 🟡: unit and UI checks pass, but the catalog audit still reports open items (backlog G0-25). ADR 025: the standard tag has 8 pt sides, 4 pt top and bottom, radius 8 (`scale[4]`, `radius.s`), as Home, Tour and Wudu draw it. A second size, for `ImamCard` on Schools only, has 10 pt sides, 4 pt top and bottom, radius 8: the frame has 10 by 5 with radius 9, but the scales have no 5 and no 9, so it is 23.33 pt high against 25 (PRD §9). Home and Tour tags are radius 8 where their frames have 10 (PRD §9). |
| `ProgressBar` | green, gold; heights 5 and 6 | ✅ 02, 03 | ✅ | ✅ | ✅ | 🟡 | `.accessibilityValue("27 percent")` G0-18 to G0-25: `UsoolUI/Primitives/ProgressBar.swift`, `ProgressBarTests.swift`, catalog page. A11y 🟡: unit and UI checks pass, but the catalog audit still reports open items (backlog G0-25). |
| `SegmentedProgress` | n segments: done green, current gold, todo grey | ✅ 05 | ✅ | ✅ | ✅ | 🟡 | `.accessibilityValue("Question 2 of 3")`; all done reads "All 3 questions answered" (plural variation in the String Catalog: one question reads "1 question answered"; a bar with no segments speaks no value) G2-01 and G2-25: the label is a `LocalizedStringResource`; a test measures the hosted bar at 5 pt at every text size; G2-27: hidden from VoiceOver when `count == 0` (`isHiddenFromVoiceOver`, tested; a bar with no segments also takes no height) and the spoken value reads the locale from `@Environment(\.locale)`, not `.current`. Neither wiring can be read back in a test: the unit-test host has no window scene, so VoiceOver's tree is not available there (H-37 covers it by hand); `UsoolUI/Primitives/SegmentedProgress.swift`, `SegmentedProgressTests.swift`, catalog page `PrimitiveG2CatalogPages.swift`, fidelity `docs/fidelity/g2/SegmentedProgress.png`. A11y 🟡: unit tests on states and spoken value, AX3 and AX5 snapshots at 402 and 375 pt; the catalog audit and the VoiceOver pass are owed (H-37). |
| `Chip` / `ChipGroup` | single-select; school-coloured selected | ✅ 01, 03, 13 | ✅ | ✅ | ✅ | 🟡 | `.isSelected` trait; group announces "1 of 5" G2-01: `UsoolUI/Primitives/Chip.swift` (`Chip`, `ChipGroup`), `ChipTests.swift`, catalog page `PrimitiveG2CatalogPages.swift`, fidelity `docs/fidelity/g2/Chip.png`. Selected is the school colour with white text, green when no school; pressed 0.82, disabled grey, focus ring. `WordLinks` chips are a different control (links, green tint) and stay as they are. G2-25: `ChipGroup<ID: Hashable & Sendable>` is generic over the id, so a screen passes its own enum (selection is `ID?`, `onSelect` gets an `ID`); chips are at least 44 pt wide as well as tall (a one-letter label still has a 44 pt target); `ChipStyle` follows an ancestor's `.disabled` as well as its own flag (snapshot); G2-27: the live rule is in `trigger(environmentEnabled:)`, the action the button calls, and a test asserts the action does not run when the environment is disabled (with a positive control that it does run otherwise); `ChipStyle` no longer takes an `isEnabled` of its own because `.disabled(!isEnabled)` wraps it (verified: a real chip disabled by flag or by an ancestor draws pixel for pixel like the disabled face); `Chip` and `OptionCard` share `ChoiceControl` (selected trait, live rule). Known issue, waiting for a decision: `FlowLayout` (shared with `WordLinks` and `RecipientGrid`) places subviews with an unspecified proposal after measuring them at the row width, so a label wider than the row is drawn on one line past the edge at AX sizes. The fix changes four existing baselines (see the G2-25 report), so it is not applied yet. A11y 🟡: unit tests on traits, position text, hosted 44 pt width and height and contrast of every state; AX3 and AX5 snapshots at 402 and 375 pt; the catalog audit and the VoiceOver pass are owed (H-37). |
| `OptionCard` | radio option with label + sub-label; selected (2 pt green) | ✅ 01 | ✅ | ✅ | ✅ | 🟡 | `.isSelected` trait; VoiceOver reads label then sub-label G2-02: `UsoolUI/Primitives/OptionCard.swift`, `OptionCardTests.swift`, catalog page `PrimitiveG2CatalogPages.swift`, fidelity `docs/fidelity/g2/OptionCard.png`. Selected is a 2 pt green border plus a filled radio mark; pressed 0.82, disabled grey, focus ring; 64 pt minimum height (measured on the hosted card). G2-25: follows an ancestor's `.disabled` (snapshot) as well as its own flag; G2-27: the live rule is in `trigger(environmentEnabled:)`, the action the button calls, with a test that the action does not run when the environment is disabled (and does otherwise); `OptionCardStyle` lost its redundant `isEnabled` (`.disabled(!isEnabled)` wraps it; a real card disabled by flag or ancestor draws pixel for pixel like the disabled face); the unused `isEnabled` parameters of the border width and sub-label colour are gone. A11y 🟡: unit tests on traits, spoken text, borders and contrast; AX3 and AX5 snapshots at 402 and 375 pt; the catalog audit and the VoiceOver pass are owed (H-37). |
| `TextArea` | intention field, 3 to 5 lines | ✅ 01 | ✅ | ✅ | ✅ | 🟡 | `TextField(axis: .vertical)`; stored on device only G2-02: `UsoolUI/Primitives/TextArea.swift`, `TextAreaTests.swift`, catalog page `PrimitiveG2CatalogPages.swift`, fidelity `docs/fidelity/g2/TextArea.png` (compared with the Circle frame's textarea; the intention field itself is not drawn in the prototype). 3 to 5 lines, 500-character limit enforced through the caller's binding; the view stores nothing. Snapshots draw a plain-text stand-in because `ImageRenderer` cannot draw a UIKit-hosted `TextField`; font, padding and line limits live in one `TextAreaMetrics` used by both, and a test compares the real field's hosted height with the stand-in's within 1 pt (empty, short, 6 lines, a 4-line wrapped paragraph, a long wrapped text; default and AX3). G2-25: the box is flush with its label and with full-width siblings (the focus ring is `FocusRing` with an explicit `isFocused` input, drawn outside the bounds like every other component; a pixel scan of the rendered field checks the label's first ink column equals the box's border column, within one device pixel for the glyph's own side bearing, with a control that sees a label pushed in 8 pt; G2-27: the test-only frame reporting that this used to need is gone from the view). The fill is `Surface.card`: on the Welcome canvas the prototype's #FBFBF8 reads as a shade off its surface, and white gives the same effect there; radius 16 (`UsoolRadius.l`) matches the option cards beside it. G2-27 (WCAG 2.5.3, Label in Name): a visible label and the spoken name cannot differ, so there are two initializers: `TextArea(label:placeholder:text:isEnabled:)`, where the visible label is also the accessibility label (the label itself is hidden from VoiceOver so the question is read once, by the field), and `TextArea(accessibilityLabel:placeholder:text:isEnabled:)` for a screen that shows the question elsewhere. Label is `bodyS` bold (Welcome's question labels are 14/700). A visible character counter is not built (H-39 e, undecided). A11y 🟡: unit tests on the limit, binding, hosted height and contrast; AX3 and AX5 snapshots at 402 and 375 pt; the catalog audit, typing in the real field and the VoiceOver pass are owed (H-37). |
| `UsoolDivider` | subtle | ✅ lessons | ✅ | ✅ | ✅ | 🟡 | Consolidate `#E6E4DD` and `#E7E5DE` G1-41/42: `UsoolUI/Primitives/UsoolDivider.swift`, `UsoolDividerTests.swift`, catalog page. Catalog audit in `make test-ui` (every section, three runs in a row, 10 Dec 2026): no finding. A11y 🟡: the audit passes; the VoiceOver pass and the checklist that §1 asks for are owed (H-37). |

### 3.2 Navigation & structure

| Component | Variants / states | Proto | Code | Preview | Test | A11y | Notes |
|---|---|---|---|---|---|---|---|
| `UsoolTabBar` | 5 tabs: Today, Path, Prayer, Words, Heart; active green 700, inactive muted 600 | ✅ 02, 03, 07, 09, 10 | ✅ | ✅ | ✅ | 🟡 | Custom bar over a `TabView` with the system bar hidden; 78 pt + safe area; icons + labels always; `.isSelected` and "Tab, 2 of 5" G0-18 to G0-25: `UsoolUI/Navigation/UsoolTabBar.swift`, `UsoolTabBarTests.swift`, catalog page. A11y 🟡: unit and UI checks pass, but the catalog audit still reports open items (backlog G0-25). |
| `ScreenHeader` | greeting line + title + right icon buttons | ✅ 02, 03, 07 | ✅ | ✅ | ✅ | 🟡 | Greeting shows Hijri date; title has `.isHeader` G0-18 to G0-25: `UsoolUI/Navigation/ScreenHeader.swift`, `ScreenHeaderTests.swift`, catalog page. A11y 🟡: unit and UI checks pass, but the catalog audit still reports open items (backlog G0-25). |
| `LessonTopBar` | back, position ("1 / 8") | ⚠️ 04 | ✅ | ✅ | ✅ | 🟡 | Prototype 04 shows "2 / 4" for lesson 3; must derive from data G1-41/42: `UsoolUI/Navigation/LessonTopBar.swift`, `LessonTopBarTests.swift`, catalog page. Catalog audit in `make test-ui` (every section, three runs in a row, 10 Dec 2026): no finding. A11y 🟡: the audit passes; the VoiceOver pass and the checklist that §1 asks for are owed (H-37). |
| `LessonHeader` | kicker (Stage · Lesson n of m), title, meta (min read · Essential) | ✅ all lessons | ✅ | ✅ | ✅ | 🟡 | G0-18 to G0-25: `UsoolUI/Navigation/LessonHeader.swift`, `LessonHeaderTests.swift`, catalog page. A11y 🟡: unit and UI checks pass, but the catalog audit still reports open items (backlog G0-25). |
| `SectionHeading` | h2, h3 inside lessons | ✅ lessons | ✅ | ✅ | ✅ | 🟡 | `.accessibilityAddTraits(.isHeader)` and heading level for the rotor G1-37 to G1-40: `UsoolUI/Navigation/SectionHeading.swift`, `SectionHeadingTests.swift`, catalog page. Catalog audit in `make test-ui` (every section, three runs in a row, 10 Dec 2026): no finding. A11y 🟡: the audit passes; the VoiceOver pass and the checklist that §1 asks for are owed (H-37). |
| `NextLessonButton` | "Next: {title}" / "Check your understanding" / end of path | ✅ lessons, 7.8 | ✅ | ✅ | ✅ | 🟡 | G1-37 to G1-40: `UsoolUI/Navigation/NextLessonButton.swift`, `NextLessonButtonTests.swift`, catalog page. Catalog audit in `make test-ui` (every section, three runs in a row, 10 Dec 2026): no finding. A11y 🟡: the audit passes; the VoiceOver pass and the checklist that §1 asks for are owed (H-37). ADR 025: the title caps its Dynamic Type at AX4 (`.dynamicTypeSize(...accessibility4)`) and shows the large content viewer, because "understanding" in "Check your understanding" is about 320 pt wide at AX5 against 303 pt of label on a 375 pt screen; it uses the button shape above, so a two-line title (lesson 7.7) is a rounded rectangle, not a capsule. |
| `SettingsList` | grouped rows, toggles, pickers | ⬜ **NEW** | ⬜ | ⬜ | ⬜ | ⬜ | No Settings screen in prototype; styled `Form` sections in tokens |
| `SegmentedFilter` | two or more equal segments; selected (white, green text) / unselected | ✅ 03 (`Path.dc.html:30-38`) | ⬜ | ⬜ | ⬜ | ⬜ | Added 14 Dec 2026 (G2-46): the Path's "All lessons / Essentials first" control. The frame draws a segmented control, not chips (`role="group"`, `aria-pressed`); PRD §6.4 says "filter chips" and the orchestrator ruled for the frame. Not `Picker(.segmented)`: it cannot take the tokens or wrap at AX5. `.isSelected` and "n of m" |

### 3.3 Learning

| Component | Variants / states | Proto | Code | Preview | Test | A11y | Notes |
|---|---|---|---|---|---|---|---|
| `NextPrayerCard` | black feature card: kicker, name + time, Arabic name, description, 5 prayer ticks, CTA | ✅ 02 | ⬜ | ⬜ | ⬜ | ⬜ | Hanafi ʿAsr variant text |
| `PrayerTick` | todo (green ring), done (gold fill + check) | ✅ 02 | ⬜ | ⬜ | ⬜ | ⬜ | Tappable to mark prayed **NEW** (static in prototype); `.isSelected` |
| `ContinueCard` | kicker, Essential tag, title, meta, progress | ✅ 02 | ✅ | ✅ | ✅ | 🟡 | G2-04: `UsoolUI/Learning/ContinueCard.swift`, `ContinueCardTests.swift`, catalog page `Catalog/LearningG2CatalogPages.swift`, fidelity `docs/fidelity/g2/ContinueCard.png`. Whole card is one button (closure); tag optional; progress is an input, read as "27 percent" through the button's `accessibilityValue`. Shared press (0.82, faded as one layer: border and fill are each the unpressed colour at 0.82, measured on rendered pixels), focus ring and Reduce Motion in `Support/PressableSurfaceStyle.swift`. At AX sizes the tag drops under the kicker. G2-27: the corner radius comes from `Card`'s standard variant, so the press and focus shape cannot drift from the drawn card (a test compares the drawn corners with the press shape and with `Card`); an empty Essential label draws no tag and adds nothing to the spoken label; `progress` is how far the reader has scrolled (100 percent is the end of the lesson, not completion); the 44 pt test measures the hosted card. No disabled state: no product state disables the Continue card (there is always a lesson to continue or begin), so it has none. A11y 🟡: unit tests on spoken label, value, trait and 44 pt; AX3 and AX5 snapshots at 402 and 375 pt; the catalog audit and the VoiceOver pass are owed (H-37). |
| `DimensionCard` | Islam / Iman / Ihsan with gold bar | ✅ 02 | ✅ | ✅ | ✅ | 🟡 | Define what % means (PRD §5.4) G2-04: `UsoolUI/Learning/DimensionCard.swift`, `DimensionCardTests.swift`, catalog page `Catalog/LearningG2CatalogPages.swift`, fidelity `docs/fidelity/g2/DimensionCard.png` (loop filled by hand). The share (PRD §5.4: Islam = Stages 3+6+7 ÷ 25, Iman = 1+2+5 ÷ 19, Ihsan = Stage 4 ÷ 5) is computed by the caller and passed in as 0 to 1; the card shows it on a gold bar and reads it as "30 percent" through its `accessibilityValue`; label is "Islam, Practice". One button, closure out. One card only: the row is the screen's layout. G2-27 measured it: three across breaks a word mid-word from the xxLarge text size on a 375 pt phone and from xxxLarge on 402 pt, both before the accessibility sizes, so the row must stack as soon as a word would not fit, not at `isAccessibilitySize` (G3: build Today with this rule). `ViewThatFits` is not enough (columns are equal, so the widest card decides); the catalog page uses `DimensionCardRowSample`, a small `Layout` that is three equal columns while the widest word fits and a stack otherwise; a test checks no word breaks from xSmall to AX5 on both widths, and a snapshot shows xxxLarge on 375 pt. Correction: the G2-04 view was written before its tests, not test first; the G2-27 tests read the hosted and drawn card (44 pt, gold bar, colours, 16 pt corners against the press shape). No disabled state: no product state disables a dimension card (it always opens its stages), so it has none. A11y 🟡: unit tests on label, value, trait, 44 pt; AX3 and AX5 snapshots at 402 and 375 pt; the catalog audit and the VoiceOver pass are owed (H-37). |
| `DhikrCounter` | round 56 pt button, shows n/10 (the wrap after 10 is a domain function, not the view) | ✅ 02 | ✅ | ✅ | ✅ | 🟡 | `.sensoryFeedback(.increase)` on taps only; resets daily; `.accessibilityValue` G2-05: `UsoolUI/Learning/DhikrCounter.swift`, `DhikrCounterTests.swift`, catalog page `Catalog/LearningG2CatalogPages.swift`, fidelity `docs/fidelity/g2/DhikrCounter.png` (count set to 3 in the frame's own card markup). G2-27: `DhikrCounter(count:accessibilityLabel:action:)`. The view holds no count and no counting rule: it shows the count it is given as "n/10" (clamped to 0 to 10 for display, so a bad input cannot draw "13/10"; tested on the drawn disc) and calls `action()` on a tap. The repository keeps a running total and a domain function (a separate task) maps it to the number shown; the wrap after 10 is not here. The daily reset at local midnight is the screen's job. The `.increase` haptic (03 §6, QA §4.4) follows a private tap token that is bumped only in the tap path (`press(taps:action:)`; `feedbackTrigger(taps:count:)` is what the view hands to `sensoryFeedback`, tested: a tap changes it, a change of count alone does not), so a saved count loading, the midnight reset and Reset progress make no vibration. VoiceOver says the caller's label, then the counter's own value: for the previews "Count one blessing" (the label part of `today.dhikrA11y`, generated by `Scripts/generate-dhikr-samples.py` from the app catalog and checked scalar for scalar), then "3 of 10" (its own UsoolUI catalog key, "Blessings counted: %lld of %lld", same words as before, not `ChipGroup`'s position key). The screen must not also apply `today.dhikrA11y` to the counter: that would read the count twice. The disc scales with the same text style as its digits (`bodyL`) and never drops below 56 pt (`max(scaled, 56)`; fitted size tested at the smallest and largest text sizes). The card around it (kicker, line, tint, 12 pt gap per `Home.dc.html:88`) is the screen's composition from `Card(.tintGold)`; the Daily remembrance row must stack at accessibility sizes (03 §8: the counter drops under the text; the sample `DailyRemembranceCardSample` does it; AX3 and AX5 snapshots of the card on both widths). No disabled state: no product state disables the counter, so it has none. A11y 🟡: unit tests on value, label, trait, 44 pt and contrast; AX3 and AX5 snapshots at 402 and 375 pt; the catalog audit and the VoiceOver pass are owed (H-37). |
| `StageAccordion` | badge (complete green / partial gold / none), dim label, title, done count, about, lesson rows | ✅ 03 | ⬜ | ⬜ | ⬜ | ⬜ | `DisclosureGroup` styled with tokens |
| `LessonRow` | done tick, now ring, not started; Essential tag | ✅ 03 | ⬜ | ⬜ | ⬜ | ⬜ | |
| `KeyPoints` | bulleted card | ✅ lessons | ✅ | ✅ | ✅ | 🟡 | G1-37 to G1-40: `UsoolUI/Learning/KeyPoints.swift`, `KeyPointsTests.swift`, catalog page. Catalog audit in `make test-ui` (every section, three runs in a row, 10 Dec 2026): no finding. A11y 🟡: the audit passes; the VoiceOver pass and the checklist that §1 asks for are owed (H-37). |
| `WordLinks` | chips linking to Words entries; a word with one label shows it alone (G1-48) | ✅ lessons | ✅ | ✅ | ✅ | 🟡 | Deep link to the card, not the top of Words G1-37 to G1-40: `UsoolUI/Learning/WordLinks.swift`, `WordLinksTests.swift`, catalog page. Catalog audit in `make test-ui` (every section, three runs in a row, 10 Dec 2026): no finding. A11y 🟡: the audit passes; the VoiceOver pass and the checklist that §1 asks for are owed (H-37). |
| `ReflectCard` | prompt; optional private note **NEW**; locked state when the notes lock is on | ✅ lessons | ✅ | ✅ | ✅ | 🟡 | Note stored on device only G1-41/42: `UsoolUI/Learning/ReflectCard.swift`, `ReflectCardTests.swift`, catalog page. Catalog audit in `make test-ui` (every section, three runs in a row, 10 Dec 2026): no finding. A11y 🟡: the audit passes; the VoiceOver pass and the checklist that §1 asks for are owed (H-37). G2-53: the snapshots draw the note field with a static stand-in sharing the real field's metrics and placeholder colour (`ReflectNoteMetrics`, placeholder `Text.muted` in both, as `TextArea`), because `ImageRenderer` cannot draw a hosted `TextField`; empty and filled now differ; evidence in `docs/fidelity/g2/line-height/`. |
| `QuizQuestion` | topic, prompt, options, verdict, why | ✅ 05 | ⬜ | ⬜ | ⬜ | ⬜ | |
| `AnswerOption` | idle, correct, wrong, disabled-after-answer | ✅ 05 | ⬜ | ⬜ | ⬜ | ⬜ | Posts a VoiceOver announcement with the result |
| `ResultCard` | score n of 3, message, next CTA, try again | ✅ 05 | ⬜ | ⬜ | ⬜ | ⬜ | |
| `LessonCompleteToast` | "Lesson complete" + tick | ⬜ **NEW** | ✅ | ✅ | ✅ | 🟡 | Respect Reduce Motion G2-05: `UsoolUI/Learning/LessonCompleteToast.swift`, `LessonCompleteToastTests.swift`, catalog page `Catalog/LearningG2CatalogPages.swift`. No prototype frame, so no fidelity image; styled from tokens (black pill like the feature card, gold tick disc as on the prayer tick, white bold text). The screen shows and hides it; the toast owns how it arrives: slide up and fade normally, identity (no movement) with Reduce Motion on (`appearance(reduceMotion:)`, tested for both; `animation(reduceMotion:)` is nil when on, for the screen's `withAnimation`). Posts an `AccessibilityNotification.Announcement` with its copy on appear, as an `AttributedString` with `accessibilitySpeechAnnouncementPriority = .high` (Accessibility framework, iOS 17: `AttributeScopes.Accessibility.AccessibilityAttributes.accessibilitySpeechAnnouncementPriority`, values `.low`, `.default`, `.high`; a test reads the attribute); the tick is hidden from VoiceOver and, at accessibility sizes, sits above the text (03 §8, measured on rendered pixels). G2-27: the text comes from the caller with no default, because "Lesson complete" has no approved key yet (previews use those two words and nothing more; the invented longer sample line is gone). The toast is not interactive and no product state disables it, so it has no disabled state. A11y 🟡: unit tests on the transition choice, spoken text, contrast of text and tick; AX3 and AX5 snapshots at 402 and 375 pt; the announcement itself, the catalog audit and the VoiceOver pass are owed (H-37). |

### 3.4 Arabic & content blocks

| Component | Variants / states | Proto | Code | Preview | Test | A11y | Notes |
|---|---|---|---|---|---|---|---|
| `PhraseBlock` | Arabic + transliteration + English; source line; hide-Arabic | ✅ 06, 08, 2.1, 7.5 | ✅ | ✅ | ✅ | 🟡 | The most important component in the app. VoiceOver order: Arabic (Arabic voice), transliteration, English, source G1-37 to G1-40: `UsoolUI/Blocks/PhraseBlock.swift`, `PhraseBlockTests.swift`, catalog page. Catalog audit in `make test-ui` (every section, three runs in a row, 10 Dec 2026): sections 1 and 2: no finding; section 3 (the takbir, Quran style): "Text clipped" on the Arabic takbir, with the same frame in all three runs. Josh approved this as an exact exception on 10 Dec 2026 (H-34), as on the ArabicText page (H-28); with it, `make test-ui` passes. A11y 🟡: the audit passes; the VoiceOver pass and the checklist that §1 asks for are owed (H-37). |
| `QuranBlock` | multi-verse with ۝; reference "Quran 62:9" | ✅ 08, 2.2, 5.7, 6.2 | ✅ | ✅ | ✅ | 🟡 | Text from verified source only G1-37 to G1-40: `UsoolUI/Blocks/QuranBlock.swift`, `QuranBlockTests.swift`, catalog page. Catalog audit in `make test-ui` (every section, three runs in a row, 10 Dec 2026): no finding. A11y 🟡: the audit passes; the VoiceOver pass and the checklist that §1 asks for are owed (H-37). |
| `QuoteBlock` | Quran or hadith in English with reference | ✅ 6.2, 4.x | ✅ | ✅ | ✅ | 🟡 | G1-37 to G1-40: `UsoolUI/Blocks/QuoteBlock.swift`, `QuoteBlockTests.swift`, catalog page. Catalog audit in `make test-ui` (every section, three runs in a row, 10 Dec 2026): no finding. A11y 🟡: the audit passes; the VoiceOver pass and the checklist that §1 asks for are owed (H-37). |
| `StepCard` | number badge, title, count ("3 times"), Essential/Recommended tag, body | ✅ 06, 3.4, 6.2 | ✅ | ✅ | ✅ | 🟡 | G1-37 to G1-40: `UsoolUI/Blocks/StepCard.swift`, `StepCardTests.swift`, catalog page. Catalog audit in `make test-ui` (every section, three runs in a row, 10 Dec 2026): no finding. A11y 🟡: the audit passes; the VoiceOver pass and the checklist that §1 asks for are owed (H-37). ADR 025: at accessibility sizes the header stacks (badge, then title and count, then the level tag), for the full and the compact card, so no word breaks mid-word; the level tag is the standard `Tag`; the title is declared text (line height from 03 §3.2). `StepCardTests` measure every word of every title the cards draw and both level tags at AX3 and AX5 on 375 and 402 pt: "Recommended" fits 375 pt by 1.3 pt, "congregation" by 3.0 pt. |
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
