# 11 · UI Kit / Component Library

**Product:** Usool · **Status:** v1.0 · **Last updated:** 29 Nov 2026
**Built from:** 03 Design System tokens · **Lives in:** `packages/ui` (React Native) with Storybook at `apps/storybook`

---

## 1. How this tracker works (and why it's honest)

Each component has five status columns. A tick only goes in when there is proof, and the proof is linked in the PR that changes the tick.

| Column | Means | Proof required |
|---|---|---|
| **Proto** | Exists in the Claude Design prototype | Frame name where it appears |
| **Code** | Implemented in `packages/ui` | Merged PR |
| **Story** | Has Storybook stories for every variant and state | Story file path |
| **Test** | Unit/interaction tests pass, plus a visual snapshot | Test file path, CI green |
| **A11y** | Checked with VoiceOver **and** TalkBack, at 200% text, with Reduce Motion | Checklist in the PR, signed by the Accessibility agent |

Legend: ✅ done · 🟡 in progress · ⬜ not started · ⚠️ exists but has a known issue (see notes)

**Today's honest state:** the prototype is HTML in a design canvas. **No app code exists yet**, so every Code, Story, Test and A11y cell is ⬜. The Proto column shows what has been designed and where to copy it from. Agents update this file in the same PR as the component.

**Rule:** a screen may only be built from components that are at least Code ✅ + Story ✅. No one-off styled views in screens.

---

## 2. Summary

| Group | Components | Proto | Code | Story | Test | A11y |
|---|---|---|---|---|---|---|
| Foundations & primitives | 12 | 12 | 0 | 0 | 0 | 0 |
| Navigation & structure | 7 | 6 (+1 new) | 0 | 0 | 0 | 0 |
| Learning | 14 | 13 (+1 new) | 0 | 0 | 0 | 0 |
| Arabic & content blocks | 8 | 8 | 0 | 0 | 0 | 0 |
| Four schools | 4 | 4 | 0 | 0 | 0 | 0 |
| Prayer & tools | 12 | 12 | 0 | 0 | 0 | 0 |
| Words, Names & Heart | 7 | 7 | 0 | 0 | 0 | 0 |
| Circle & onboarding | 9 | 7 (+2 new) | 0 | 0 | 0 | 0 |
| System (new for the app) | 8 | 0 | 0 | 0 | 0 | 0 |
| **Total** | **81** | **69 designed, 12 new** | **0** | **0** | **0** | **0** |

---

## 3. Inventory

### 3.1 Foundations & primitives

| Component | Variants / states | Proto | Code | Story | Test | A11y | Notes |
|---|---|---|---|---|---|---|---|
| `Text` | display, title.l/m/s, headline, body.l/body/body.s/body.xs, caption, caption.s, micro, kicker | ✅ all frames | ⬜ | ⬜ | ⬜ | ⬜ | Wraps RN `Text`; enforces token sizes and font scaling; no size below 12 |
| `ArabicText` | quran, l, m, s; `hidden` | ✅ 00, 01, 08, lessons | ⬜ | ⬜ | ⬜ | ⬜ | Amiri; `writingDirection: 'rtl'`; `accessibilityLanguage="ar"` |
| `Button` | primary (green pill 56), secondary (white pill 44 with green text), on-dark (white on black), ghost link | ✅ 04, 05, 00, 02 | ⬜ | ⬜ | ⬜ | ⬜ | Primary is `#007A00`, never `#009000` |
| `IconButton` | 44 round, white with border | ✅ 02 header, lessons back | ⬜ | ⬜ | ⬜ | ⬜ | Requires `accessibilityLabel` (type-enforced) |
| `Card` | default (white, 1 pt border, r20), feature (black, r22), tint-gold, tint-green, outlined-gold (next prayer) | ✅ everywhere | ⬜ | ⬜ | ⬜ | ⬜ | |
| `Tag` | essential (green), recommended (gold), school (×5), neutral | ✅ 02, 03, 06 | ⬜ | ⬜ | ⬜ | ⬜ | Text label always present |
| `ProgressBar` | green, gold; heights 5 and 6 | ✅ 02, 03 | ⬜ | ⬜ | ⬜ | ⬜ | Announces "27 percent" |
| `SegmentedProgress` | n segments: done green, current gold, todo grey | ✅ 05 | ⬜ | ⬜ | ⬜ | ⬜ | |
| `Chip` / `ChipGroup` | single-select; school-coloured selected | ✅ 01, 03, 13 | ⬜ | ⬜ | ⬜ | ⬜ | Radio semantics |
| `OptionCard` | radio option with label + sub-label; selected (2 pt green) | ✅ 01 | ⬜ | ⬜ | ⬜ | ⬜ | |
| `TextArea` | intention field, 3–5 lines | ✅ 01 | ⬜ | ⬜ | ⬜ | ⬜ | Stored on device only |
| `Divider` | subtle | ✅ lessons | ⬜ | ⬜ | ⬜ | ⬜ | Consolidate `#E6E4DD` and `#E7E5DE` |

### 3.2 Navigation & structure

| Component | Variants / states | Proto | Code | Story | Test | A11y | Notes |
|---|---|---|---|---|---|---|---|
| `TabBar` | 5 tabs: Today, Path, Prayer, Words, Heart; active green 700, inactive muted 600 | ✅ 02, 03, 07, 09, 10 | ⬜ | ⬜ | ⬜ | ⬜ | 78 pt + safe area; icons + labels always |
| `ScreenHeader` | greeting line + title + right icon buttons | ✅ 02, 03, 07 | ⬜ | ⬜ | ⬜ | ⬜ | Greeting shows Hijri date |
| `LessonTopBar` | back, position ("1 / 8") | ⚠️ 04 | ⬜ | ⬜ | ⬜ | ⬜ | Prototype 04 shows "2 / 4" for lesson 3; must derive from data |
| `LessonHeader` | kicker (Stage · Lesson n of m), title, meta (min read · Essential) | ✅ all lessons | ⬜ | ⬜ | ⬜ | ⬜ | |
| `SectionHeading` | h2, h3 inside lessons | ✅ lessons | ⬜ | ⬜ | ⬜ | ⬜ | Exposed as headings to screen readers |
| `NextLessonButton` | "Next: {title}" / "Check your understanding" / end of path | ✅ lessons, 7.8 | ⬜ | ⬜ | ⬜ | ⬜ | |
| `SettingsList` | grouped rows, toggles, pickers | ⬜ **NEW** | ⬜ | ⬜ | ⬜ | ⬜ | No Settings screen in prototype |

### 3.3 Learning

| Component | Variants / states | Proto | Code | Story | Test | A11y | Notes |
|---|---|---|---|---|---|---|---|
| `NextPrayerCard` | black feature card: kicker, name + time, Arabic name, description, 5 prayer ticks, CTA | ✅ 02 | ⬜ | ⬜ | ⬜ | ⬜ | Hanafi ʿAsr variant text |
| `PrayerTick` | todo (green ring), done (gold fill + check) | ✅ 02 | ⬜ | ⬜ | ⬜ | ⬜ | Tappable to mark prayed **NEW** (static in prototype) |
| `ContinueCard` | kicker, Essential tag, title, meta, progress | ✅ 02 | ⬜ | ⬜ | ⬜ | ⬜ | |
| `DimensionCard` | Islam / Iman / Ihsan with gold bar | ✅ 02 | ⬜ | ⬜ | ⬜ | ⬜ | Define what % means (PRD §6.3) |
| `DhikrCounter` | round 56 pt button, n/10, wraps to 0 after 10 | ✅ 02 | ⬜ | ⬜ | ⬜ | ⬜ | Haptic tick; resets daily |
| `StageAccordion` | badge (complete green / partial gold / none), dim label, title, done count, about, lesson rows | ✅ 03 | ⬜ | ⬜ | ⬜ | ⬜ | |
| `LessonRow` | done tick, now ring, not started; Essential tag | ✅ 03 | ⬜ | ⬜ | ⬜ | ⬜ | |
| `KeyPoints` | bulleted card | ✅ lessons | ⬜ | ⬜ | ⬜ | ⬜ | |
| `WordLinks` | chips linking to Words entries | ✅ lessons | ⬜ | ⬜ | ⬜ | ⬜ | Deep link to the card, not the top of Words |
| `ReflectCard` | prompt; optional private note **NEW** | ✅ lessons | ⬜ | ⬜ | ⬜ | ⬜ | Note stored on device only |
| `QuizQuestion` | topic, prompt, options, verdict, why | ✅ 05 | ⬜ | ⬜ | ⬜ | ⬜ | |
| `AnswerOption` | idle, correct, wrong, disabled-after-answer | ✅ 05 | ⬜ | ⬜ | ⬜ | ⬜ | Announces result |
| `ResultCard` | score n of 3, message, next CTA, try again | ✅ 05 | ⬜ | ⬜ | ⬜ | ⬜ | |
| `LessonCompleteToast` | "Lesson complete" + tick | ⬜ **NEW** | ⬜ | ⬜ | ⬜ | ⬜ | Respect Reduce Motion |

### 3.4 Arabic & content blocks

| Component | Variants / states | Proto | Code | Story | Test | A11y | Notes |
|---|---|---|---|---|---|---|---|
| `PhraseBlock` | Arabic + transliteration + English; source line; hide-Arabic | ✅ 06, 08, 2.1, 7.5 | ⬜ | ⬜ | ⬜ | ⬜ | The most important component in the app |
| `QuranBlock` | multi-verse with ۝; reference "Quran 62:9" | ✅ 08, 2.2, 5.7, 6.2 | ⬜ | ⬜ | ⬜ | ⬜ | Text from verified source only |
| `QuoteBlock` | Quran or hadith in English with reference | ✅ 6.2, 4.x | ⬜ | ⬜ | ⬜ | ⬜ | |
| `StepCard` | number badge, title, count ("3 times"), Essential/Recommended tag, body | ✅ 06, 3.4, 6.2 | ⬜ | ⬜ | ⬜ | ⬜ | |
| `ChecklistCard` | "Before you begin", "Make wudu again after any of these" | ✅ 06, 07, 08 | ⬜ | ⬜ | ⬜ | ⬜ | |
| `Callout` | note, learning-aid disclaimer | ✅ 08, 12 | ⬜ | ⬜ | ⬜ | ⬜ | |
| `DataTable` | 2–4 columns, wraps at 200% text | ✅ 08b, 7.2 | ⬜ | ⬜ | ⬜ | ⬜ | Becomes stacked rows on narrow width or large text |
| `PrayerStep` | "Step n of 12 · Standing", title, instruction, PhraseBlock, school note | ✅ 08 | ⬜ | ⬜ | ⬜ | ⬜ | |

### 3.5 Four schools

| Component | Variants / states | Proto | Code | Story | Test | A11y | Notes |
|---|---|---|---|---|---|---|---|
| `SchoolDiffCard` | topic + 4 rulings; grouped chips when schools agree ("Shafiʿi Hanbali") | ✅ 3.2, 3.4, 6.2, 12, 08b | ⬜ | ⬜ | ⬜ | ⬜ | User's school row highlighted **NEW** |
| `SchoolFooter` | "This page follows the Maliki school… All four are sound…" | ✅ lessons | ⬜ | ⬜ | ⬜ | ⬜ | Text from Content Spec |
| `ImamCard` | school, Arabic name, full name, dates, city, summary, regions | ✅ 1.4 | ⬜ | ⬜ | ⬜ | ⬜ | |
| `SchoolFilter` | All / Hanafi / Maliki / Shafiʿi / Hanbali | ✅ 13, 13b | ⬜ | ⬜ | ⬜ | ⬜ | Defaults to user's school |

### 3.6 Prayer & tools

| Component | Variants / states | Proto | Code | Story | Test | A11y | Notes |
|---|---|---|---|---|---|---|---|
| `PrayerTimeCard` | name · English, units · voice, Arabic, time, window text, unit blocks; next (gold outline) | ✅ 07 | ⬜ | ⬜ | ⬜ | ⬜ | |
| `UnitBlocks` | n blocks; aloud dark green, silent light green; legend | ✅ 07 | ⬜ | ⬜ | ⬜ | ⬜ | Text alternative required |
| `QiblahMiniCard` | N marker, bearing, distance, "Open the compass" | ✅ 07 | ⬜ | ⬜ | ⬜ | ⬜ | |
| `QiblahDial` | 300 pt dial, rotating rose, Kaʿbah marker, aligned state (green ring + tint), status text | ✅ Qiblah | ⬜ | ⬜ | ⬜ | ⬜ | Live region for "Turn right 12°" (throttled) |
| `QiblahStats` | bearing, distance, from (place) | ✅ Qiblah | ⬜ | ⬜ | ⬜ | ⬜ | |
| `ManualDial` | "No compass here? Turn the dial" slider | ✅ Qiblah | ⬜ | ⬜ | ⬜ | ⬜ | Adjustable role |
| `FastingCard` | suhur ends, iftar, length, note | ✅ 07 | ⬜ | ⬜ | ⬜ | ⬜ | |
| `AvoidTimesList` | sunrise, before noon, sunset spans | ✅ 07 | ⬜ | ⬜ | ⬜ | ⬜ | |
| `NisabCard` | black card: updated date, gold 85 g, silver 595 g, per gram | ✅ 12 | ⬜ | ⬜ | ⬜ | ⬜ | Currency from settings |
| `ZakatCalculator` | numeric input, three result states | ✅ 12 | ⬜ | ⬜ | ⬜ | ⬜ | |
| `RecipientGrid` | 8 categories | ✅ 12 | ⬜ | ⬜ | ⬜ | ⬜ | |
| `PrayerStructureTable` | prayers × units, first two aloud, sittings | ✅ 08b | ⬜ | ⬜ | ⬜ | ⬜ | |

### 3.7 Words, Names & Heart

| Component | Variants / states | Proto | Code | Story | Test | A11y | Notes |
|---|---|---|---|---|---|---|---|
| `WordCard` | transliteration · English, Arabic, definition | ✅ 09 | ⬜ | ⬜ | ⬜ | ⬜ | |
| `WordSetHeader` | set name, Arabic dimension, count | ✅ 09 | ⬜ | ⬜ | ⬜ | ⬜ | |
| `NamesEntryCard` | "ٱللَّه · The 99 Names of God" | ✅ 09 | ⬜ | ⬜ | ⬜ | ⬜ | |
| `NameCard` | number, transliteration, Arabic, English, meaning | ✅ 09b, 09c | ⬜ | ⬜ | ⬜ | ⬜ | One list of 99 in the app (virtualised) |
| `HeartStateCard` | when, response, explanation, PhraseBlock | ✅ 10 | ⬜ | ⬜ | ⬜ | ⬜ | Selectable check-in **NEW** (tour shows it) |
| `ViceCard` | name · Arabic, description, Remedy | ✅ 10, 4.3 | ⬜ | ⬜ | ⬜ | ⬜ | |
| `VirtueCard` | name · Arabic, description | ✅ 10, 4.4 | ⬜ | ⬜ | ⬜ | ⬜ | |

### 3.8 Circle & onboarding

| Component | Variants / states | Proto | Code | Story | Test | A11y | Notes |
|---|---|---|---|---|---|---|---|
| `SplashDedication` | Bismillah, logo, dedication, صَدَقَةٌ جَارِيَةٌ, loading bar, CTAs | ✅ 00 | ⬜ | ⬜ | ⬜ | ⬜ | Auto-advance; loading bar stops with Reduce Motion |
| `WelcomeStep` | step n of 3 shell | ✅ 01 | ⬜ | ⬜ | ⬜ | ⬜ | |
| `TourOverlay` | 8 steps, tab highlight, tips, Back/Next, Skip | ✅ Tour component | ⬜ | ⬜ | ⬜ | ⬜ | One component, three profiles via props |
| `TourStartList` | "Your first three lessons" links | ✅ Tour component | ⬜ | ⬜ | ⬜ | ⬜ | |
| `MentorCard` | avatar initials, name, matched through, Message / Meet up | ⚠️ 11 | ⬜ | ⬜ | ⬜ | ⬜ | Placeholders in prototype; MVP shows "Find a mentor" state instead |
| `AskTeacherCard` | explanation + "Send to a teacher" | ✅ 11 | ⬜ | ⬜ | ⬜ | ⬜ | MVP: opens partner service filtered by school |
| `NearYouList` | Friday prayer, new-Muslim circle rows | ⚠️ 11 | ⬜ | ⬜ | ⬜ | ⬜ | Placeholders; needs real data source |
| `PermissionPrompt` | pre-permission explainer for location, compass/motion, notifications | ⬜ **NEW** | ⬜ | ⬜ | ⬜ | ⬜ | Shown before the system dialog |
| `PlacePicker` | search a city when location is off | ⬜ (prototype defaults to Toronto) | ⬜ | ⬜ | ⬜ | ⬜ | |

### 3.9 System (new for the app)

| Component | Variants / states | Proto | Code | Story | Test | A11y | Notes |
|---|---|---|---|---|---|---|---|
| `EmptyState` | icon, title, body, action | ⬜ NEW | ⬜ | ⬜ | ⬜ | ⬜ | Copy in Content Spec §7 |
| `ErrorInline` | message + retry | ⬜ NEW | ⬜ | ⬜ | ⬜ | ⬜ | |
| `OfflineBanner` | "You're offline. Lessons and guides still work." | ⬜ NEW | ⬜ | ⬜ | ⬜ | ⬜ | |
| `Skeleton` | line, card | ⬜ NEW | ⬜ | ⬜ | ⬜ | ⬜ | |
| `Toast` | success, info | ⬜ NEW | ⬜ | ⬜ | ⬜ | ⬜ | |
| `ConfirmSheet` | destructive confirm (Reset progress) | ⬜ NEW | ⬜ | ⬜ | ⬜ | ⬜ | |
| `ReportIssueSheet` | "Report an issue with this lesson" | ⬜ NEW | ⬜ | ⬜ | ⬜ | ⬜ | Sends lesson id + block id + text, no personal data |
| `ShareCard` | guide step image generator | ⬜ NEW | ⬜ | ⬜ | ⬜ | ⬜ | Growth §3.3 |

---

## 4. Component contract (every component)

```ts
// Every component in packages/ui follows this shape
export type UsoolComponentProps = {
  testID?: string;                 // required in screens (lint)
  accessibilityLabel?: string;     // required when there is no visible text
} & VariantProps;                  // variants typed as string unions, never free strings
```

1. Styles only from `@usool/design-tokens`. No raw hex, no magic numbers (lint enforced).
2. Every interactive component: pressed state (opacity 0.82), disabled state, focus ring for keyboard and switch control, 44 pt minimum hit area (use `hitSlop` if the visual is smaller).
3. Text scales; layouts tested at 100%, 135% and 200%.
4. No component fetches data. Data comes in via props; screens own data.
5. Each component ships with: `Component.tsx`, `Component.stories.tsx` (every variant and state), `Component.test.tsx` (render, interaction, accessibility props), and an entry in this file.

---

## 5. Build order

Built in this order so screens can start as early as possible:

1. **Week 1:** Text, ArabicText, Button, IconButton, Card, Tag, ProgressBar, TabBar, ScreenHeader, LessonHeader
2. **Week 2:** PhraseBlock, QuranBlock, StepCard, ChecklistCard, KeyPoints, WordLinks, ReflectCard, NextLessonButton, SchoolDiffCard, SchoolFooter
3. **Week 3:** NextPrayerCard, PrayerTick, ContinueCard, DimensionCard, DhikrCounter, StageAccordion, LessonRow, PrayerTimeCard, UnitBlocks, QuizQuestion, AnswerOption, ResultCard
4. **Week 4:** QiblahDial set, Nisab and Zakat set, Words and Names set, Heart set, Circle set, Tour, Splash, system components

---

## 6. Known prototype issues to fix while porting

| # | Issue | Where | Fix |
|---|---|---|---|
| 1 | Tour says 52 lessons; Path has 49 | Tour component, step "path" | Derive the count from content data |
| 2 | Lesson 1.3 shows "2 / 4" | 04 Lesson | Derive from data |
| 3 | Two border greys (`#E6E4DD`, `#E7E5DE`) | Various | Use `border.subtle` |
| 4 | Prayer ticks are not tappable | 02 Today | Make them toggles with undo |
| 5 | Circle placeholders | 11 Circle | Real data or empty states |
| 6 | The 99 Names are split over two frames (canvas height limit) | 09b, 09c | One scrolling, virtualised list in the app. (08 and 08b stay separate: the Path treats them as lessons 3.5 and 3.6) |
| 7 | Today and Prayer show a fixed 29 Nov 2026 Toronto snapshot | 02, 07, Tour | Live data |
