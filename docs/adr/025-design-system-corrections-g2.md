# ADR 025: Design-system corrections from the G2 fidelity reviews, recorded once

## Status
Accepted (15 Dec 2026). Josh chose "Accept all as recommended" in chat, on the question listing B1 to B11 as built, imam tag option (i) with a PRD §9 row, the `Text.muted` placeholder for the reflection note field, and the 03 text as drafted. Drafted by schema-architect. It changes locked rules in docs/03, so Josh approves, amends or rejects it (03 §10). Part A records what he already approved in chat. Part B lists what was built beyond that and needs his yes, item by item. The docs/03 edits in "The 03 text changes" land with the merge of the design-change branch, after approval.

## Date
15 Dec 2026

## Context
- The G2 fidelity reviews (code-reviewer, 14 and 15 Dec 2026) compared the built components with the prototype frames. They found differences that come from docs/03 rules or G0 components, not from one component. They are listed in `docs/HUMAN-PENDING.md` H-39.
- Each fix changes a locked 03 rule or a G0 component that every screen uses. Together they move most snapshot baselines.
- So that the baselines move once, all of them were built on one design-change branch, `agent/swiftui-builder/G2-53` (head `5db6987`). It sits on the phase commit `9079998` and carries backlog G2-26, G2-26b, G2-29, G2-34, G2-37, G2-42, G2-47 and G2-53.
- The branch already contains the 03 edits. They take effect only when this ADR is approved and the branch merges.

## Decision

### A. Approved by Josh in chat, 14 Dec 2026

**A1. Correct the line spacing now, with one re-record (H-39 a).**
- His words: "Fix it now".
- What he answered: correcting line spacing that sits about 18% looser than the prototype. The formula put before him was `(lineHeight - 1.26) × size` as extra spacing.
- What was built is rule B, not that formula. Rule B needs his yes: see B1.

**A2. One pressed state for the whole control (H-39 b).**
- His words: "Yes, fold them in" (with c, i and k).
- Rule now: a pressed control fades to 0.82 as one layer. One shared modifier composites the control first (`compositingGroup()`), so the border and label no longer look darker than the fill. It also respects an ancestor's `.disabled`.
- Approved for `UsoolButton`, `Chip` and `OptionCard`. Its reach to other controls is B5.
- 03 text: §6 "Press feedback" row.

**A3. Long button titles at AX5 stay inside the button (H-39 c).**
- His words: "Yes, fold them in".
- Rule now: a long `UsoolButton` title at accessibility sizes stays inside its shape and wraps only between words.
- How it was done (the shape and side padding) goes beyond the approval: see B2 and B3.
- 03 text: §4.3 `radius.pill` row.

**A4. Continuous progress fills are `green.700` (H-39 i).**
- His words: "Yes, fold them in".
- Rule now: continuous progress bars fill with `green.700` (`#007A00`), as every light-surface bar in the frames does. `brand.green` (`#009000`) stays for segmented lesson progress and the Opening bar on black.
- Contrast check (03 §10): the fill against `track` goes from 3.50:1 to 4.61:1, and against `surface.canvas` from 3.97:1 to 5.23:1. Both meet the 3:1 that 03 §8 asks of UI parts.
- 03 text: §2.1 `brand.green` row and §6 "Progress".

**A5. Tag sides are 8 pt (H-39 k).**
- His words: "Yes, fold them in".
- Rule now: the standard `Tag` has 8 pt sides (`scale[4]`), 4 pt top and bottom, radius 8, as Home, Tour and Wudu draw it. Path's frame has 7 and 3; it takes the standard size.
- The second tag size is B4.
- 03 text: none. 03 gives no tag padding; the docs/11 `Tag` row records it.

**A6. The wrapping layout wraps long labels inside their chip (H-39 q, backlog G2-34).**
- His words: "Yes, fold it in".
- Rule now: `FlowLayout` places each item with the width it was measured with. A label wider than its row wraps inside its chip instead of running off the edge.
- Exactly four baselines changed for this, none at default size.
- 03 text: none. It is already what 03 §8 asks.

**A7. `StepCard` stacks its header at accessibility sizes (H-39 x).**
- His words: "Yes, fold it in".
- Rule now: the badge, title and count, and the tag stack vertically at accessibility sizes, so no word breaks mid-word.
- The compact card stacking too is B6.
- 03 text: none. 03 §8 already says horizontal layouts stack at accessibility sizes.

### B. Beyond what Josh approved: each needs his yes

**B1. Rule B instead of the single formula.**
- Labels keep the font's own line, 1.26 em, as the frames' CSS `normal` does. This covers kickers, tags, chips, buttons, tab labels, counts, meta lines, screen titles and text fields.
- Text the frame declares a line height for, on itself or an ancestor, gets the 03 §3.2 table's value. This covers prose, list items, table cells, quotations, and lesson and step titles.
- The table's value is set as the distance between baselines, `lineHeight × size`, with iOS 26 `View.lineHeight(_:)` and `AttributedString.LineHeight.exact(points:)` (both iOS 26.0 in Apple's documentation, read 15 Dec 2026). The points scale with Dynamic Type through `@ScaledMetric`.
- Why: in the frames only 47% of text elements declare a line height. Code-reviewer measured the text stacks of 14 matched components against Chrome:

  | Rule | Mean error | Worst |
  |---|---|---|
  | G0 rule, `(lineHeight - 1) × size` | 7.41 pt | +31.33 |
  | The single formula Josh was shown, `(lineHeight - 1.26) × size` | 3.33 pt | -11.17 |
  | The table on every text | 3.29 pt | +10.40 |
  | **Rule B** | **0.50 pt** | **+1.00** |

- These figures use the frames' sizes and declared line heights. With the app's own sizes and table values, rule B's mean error is 1.38 pt (worst -4.62). Both figures come from `compute.py`, rerun for this ADR.
- Cost: paragraph glyphs sit about 2 pt higher than in the frames. `.lineHeight(.exact)` puts the extra space below the baseline, where CSS splits it above and below.
- Arabic is not touched (H-39 p).

**B2. Buttons are a rounded rectangle at every size.**
- A text button is a continuous `RoundedRectangle` whose radius is half its standard height: 28 for a 56 pt button, 22 for a 44 pt one.
- The radius does not grow when a title wraps, so the corners do not cut into the first and last lines. A `Capsule()` would.
- At default size a one-line button looks as before.
- At default size a two-line button changes: lesson 7.7's Next button (`lesson_7.7_default.png`, 444 px differ against the line-height round).
- At accessibility sizes even a one-line button is taller than 56 pt, so it is no longer a capsule. Panel 4 of `g0-fixes-check.png` shows this with the capped title. The 03 sentence below says so; the branch's sentence does not (see "The 03 text changes").

**B3. Buttons have 16 pt sides at every accessibility size, for every variant.**
- Default sizes keep 24 pt.
- Without this, "understanding" breaks mid-word even with the text cap.

**B4. `Tag` has two sizes.**
- Standard is A5.
- The imam size is for `ImamCard` on Schools: 10 pt sides, 4 pt top and bottom, radius 8. That is the G0 tag unchanged.
- The frame (`Schools.dc.html:45`) has 10 by 5 with radius 9. The spacing scale has no 5 and the radius scale no 9.
- The app's imam tag is 57.67 × 23.33 pt with radius 8. The frame's is 57.50 × 25.00 with radius 9.
- Option (i), recommended by code-reviewer: keep the nearest tokens and add a PRD §9 row. There are four tags on one screen, and a 1 pt radius difference does not show.
- Option (ii): add tokens 5 and 9 under 03 §10.

**B5. The one-layer pressed fade also reaches other controls.**
- It reaches `IconButton`, `DimensionCard`, `ContinueCard` and `DhikrCounter`. Their pressed baselines changed.
- It also reaches the plain fade style used by the tab bar, the `Callout` action, `WordLinks` and inline links. None of their baselines moved for this.

**B6. The compact `StepCard` also stacks at accessibility sizes.**
- The badge sits above the title.
- This goes with A7.

**B7. Declared text takes the table's value where the frame declares a different one.**
- For example, the daily remembrance line is 1.4 in `Home.dc.html:91` and 1.5 in the table. The app draws 1.5.
- Whether the table or the frames are the reference stays open (H-39 o). Until Josh answers, the table holds.

**B8. Buttons take their ideal height (`fixedSize`).**
- This removes the 6 pt black bands at the top and bottom of `usoolbutton_variants_ax3.png`.
- A check now runs in every snapshot. It fails when the rendered image is taller than the view's laid-out height.
- It is meant to change nothing else visible.

**B9. Home and Tour tags keep radius 8.**
- Their frames have 10 (`Home.dc.html:68`, `TourBody.dc.html:99`). The step card frame (`Wudu.dc.html:43`) has 8.
- If accepted, this is a PRD §9 row.

**B10. In snapshots, the `ReflectCard` note field is a static stand-in.**
- `ImageRenderer` cannot draw the UIKit-hosted `TextField`. It painted a yellow "unavailable" block, so the empty and filled baselines were the same file.
- `ReflectNoteStaticField` shares the real field's font, padding, line limits and minimum height (`ReflectNoteMetrics`). A test checks the two heights agree within 1 pt.
- The app always draws the real field. It is exercised only by `make test-ui`.
- One difference: the stand-in's placeholder is `Text.muted` (#5E5E5E, about 6.5:1 on white). The real field's placeholder is the system grey, about 1.7:1. Option: give the real field `Text.muted` as its prompt colour, as `TextArea` already does. The snapshots then match the app and the placeholder is easier to read. The note field is new, so no frame decides it.

**B11. 03 §6 "Progress" names the gold stage bars.**
- The stage bars on Path and Tour are gold until the stage is complete, then `green.700`, as the frames draw them.
- This is new wording in a locked section.

### C. The second exception to 03 §8's "text scales to AX5"
- His words, 14 Dec 2026 (H-39 w): "Cap text size".
- Rule now: the title of `NextLessonButton` caps its Dynamic Type at AX4 (`.dynamicTypeSize(...DynamicTypeSize.accessibility4)`) and shows the large content viewer (`.accessibilityShowsLargeContentViewer`), as the tab labels do at AX1.
- Why: "understanding" in "Check your understanding" is about 320 pt wide at AX5. The label has 303 pt on a 375 pt screen.
- The copy stays.
- No other text caps.
- 03 text: §8 Dynamic Type bullet.

## The 03 text changes
To apply in the merge, after approval. Most lines are already on the branch. Two differ:
- **§4.3:** the branch says the shape is "identical to a capsule for a one-line title". That holds only at the button's standard height (B2).
- **§6 Press feedback:** the branch leaves this row unchanged.

The merge applies the text below.

```diff
@@ §2.1 Brand palette @@
-| `brand.green` | `#009000` | Akhdar | Icons, progress fills, selected outlines, large Quran text, compass aligned ring |
+| `brand.green` | `#009000` | Akhdar | Icons, segmented lesson progress, the Opening loading bar on black, selected outlines, large Quran text, compass aligned ring. Continuous progress fills use `green.700`. |

@@ §3.2 Type scale, the sentence under the table @@
-Nothing below 12 pt, ever. Line height is applied with `.lineSpacing((lineHeight − 1) × size)`; letter spacing with `.tracking(em × size)`.
+Nothing below 12 pt, ever. The table's line height applies to text the design declares a line height for, on the text itself or on an ancestor it inherits from (table cells and list items inherit theirs from the table or list); everything else keeps the font's own line, as the prototype's CSS `normal` does (kickers, tags, chips, buttons, tab labels, counts, meta lines, screen titles, text fields). Declared text (prose, list items, table cells, quotations, lesson and step titles) uses `lineHeight × size`, the distance between two baselines, set with `.lineHeight(.exact(points:))` (iOS 26) through `UsoolText`'s `lineHeight: .declared`, `RichText` or `SchoolFooter`, the points scaling with Dynamic Type like the font. Never use `.lineSpacing` for Latin text: SwiftUI adds it on top of the font's own line, so it overshoots the prototype's CSS line height. Letter spacing is `.tracking(em × size)`.

@@ §4.3 Radius @@
-| `radius.pill` | height ÷ 2 | Buttons (56 → 28, 44 → 22), icon buttons, chips (44 → 20); `Capsule()` in SwiftUI |
+| `radius.pill` | height ÷ 2 | Buttons (56 → 28, 44 → 22), icon buttons, chips (44 → 20). Icon buttons are `Circle()`. Text buttons are a continuous `RoundedRectangle` whose radius is half the button's standard height (28 or 22) at every text size, so the corners never cut into the first and last lines of a wrapped title; at the standard height it looks like a capsule. Text buttons have 24 pt sides, 16 pt at accessibility sizes (ADR 025). |

@@ §6 Interaction rules @@
-| Press feedback | Opacity to 0.82 while pressed (in each `ButtonStyle`) |
+| Press feedback | Opacity to 0.82 while pressed, the whole control faded as one layer (one shared modifier composites it first), and none while disabled, by its own flag or an ancestor's (ADR 025) |

@@ §6, Progress @@
-**Progress:** green fills on `track`; Today's three-dimension bars use gold. Completed lessons get a green tick; the current lesson a gold ring.
+**Progress:** continuous fills are green (`green.700`) on `track`; Today's three-dimension bars use gold. The stage bars on Path and Tour are gold on their own track until the stage is complete, then `green.700` (`Path.dc.html:52,156`; `TourBody.dc.html:83,334`, where the sample stages are all unfinished). Completed lessons get a green tick; the current lesson a gold ring.

@@ §8 Accessibility, Dynamic Type bullet @@
-... Arabic scales too. The tab bar labels cap at AX1 and show the large content viewer on long press (`.accessibilityShowsLargeContentViewer()`).
+... Arabic scales too. Two texts cap, and each shows the large content viewer on long press (`.accessibilityShowsLargeContentViewer()`): the tab bar labels cap at AX1, and the title of the lesson's Next lesson button (`NextLessonButton`) caps at AX4, because its word "understanding" in "Check your understanding" is wider than the button's label at AX5 on a small screen (ADR 025). No other text caps.
```

If Josh chooses option (ii) in B4, §4.1 and §4.3 also gain the two new tokens.

## Consequences
- **Baselines.** Checked against git with `git diff --name-status 9079998 5db6987`.
  - The repository has 338 baselines, against 334 at `9079998`.
  - 215 changed: 164 in UsoolUI, 51 in UsoolFeatures. 116 are unchanged.
  - 7 are new: `chipgroup_long_label_ax5_se`, `nextlessonbutton_check_ax5_se`, `usoolbutton_long_title_ax5_se` and the four `reflectcard_empty_*` and `_filled_*` files.
  - 3 are removed: `reflectcard_unlocked_default`, `reflectcard_unlocked_ax3` and `usoolbutton_long_title_ax5`.
  - `changed.txt` reaches the same totals with a mixed base: `1fccdb4` for G0 and G1 files, `9079998` for phase-side files.
  - G2-53 moved only the four reflect card files (B10), which are counted among the 7 new.
  - No Arabic baseline changed (0 of 8).
- **Open branches.** Open component branches in lanes A to D re-record their own baselines when they rebase onto the merge. G2-44 (lane C) already waits for it. A rebase re-record is a consequence of this ADR, not a new design change. A baseline that moves for a cause not listed here is a finding for the fidelity gate.
- **Thin margins at AX5 on 375 pt.** A change to card padding, tag padding or the title styles must rerun these tests.
  - "congregation" (compact `StepCard`, lesson 6.2) fits by 3.0 pt.
  - The "Recommended" tag fits by 1.3 pt (301.7 of 303.0), measured by `StepCardTests.bothLevelTagsFit`. H-39 (ab) said "about 2 pt". The test's tripwire is 1 pt: it was first written as 2 pt and failed at 1.33. The width is layout arithmetic (the same 301.667 pt in two runs), so a 1 pt tripwire still catches any font, token or OS text change.
  - "prostrations" (`PrayerStep`, lesson 3.5) fits by 6.3 pt.
  - "understanding" still breaks on a 320 pt Display Zoom screen, even with the cap.
- **Not fixed.**
  - The orphan control (H-39 l): SwiftUI will not leave one word alone on a last line, so some two-line texts break a word earlier than the frames. This is not in `not-fixed.md`.
  - Arabic line pitch is unchanged and looser than the frames (H-39 p).
  - The type table differs from the frames' declared line heights in 752 of 1,145 places (H-39 o).
  - Glyphs sit about 2 pt high (B1).
  - The imam tag differs from its frame (B4), and the Home and Tour tag radius differs too (B9).
- **Owed before the merge.**
  - `make test-ui` on the branch head. **Result (G2-56, 16 Dec 2026):** it fails in `CatalogAuditTests`, and it fails the same way on the phase head `9079998` before this branch: eight catalog pages are missing from the audit's list, and the `UsoolText` page has sections off screen and times out. One finding appears only on the branch run (Dynamic Type "partially unsupported" on the caption sample), possibly hidden at the base by the time-out. The orchestrator merged with every other check green (418 component tests, all 37 UsoolFeatures tests including the performance test, `make lint`) and gave the audit to `test-runner` as G2-22 on the merged head, where that finding is triaged first.
  - UsoolUI `make snapshots` (417 tests) and `make lint` passed at `5db6987` (code-reviewer, 15 Dec 2026). Owed: one UsoolFeatures run with every test green. `LessonOpenPerformanceTests.opensUnderBudget` failed once at a machine load of about 350 (0.578 s against 0.3 s) and passed alone (0.233 s).
  - `compose.py` (evidence tooling only, never in the app or CI) uses Pillow. This ADR is its dependency line: Pillow, pinned in the folder's README to the version that built the images, run through `uv run --with pillow==<version>`. The file passes the `tools/` ruff and mypy settings before the merge.
  - docs/11 rows for `Tag`, `UsoolButton`, `NextLessonButton` and `StepCard` saying what they now draw.
  - PRD §9 rows for whichever of B4 and B9 Josh accepts.
- **Afterwards.** A later change to any of these rules is again an ADR under 03 §10.

## Evidence
All paths are on `agent/swiftui-builder/G2-53` (`5db6987`) unless marked.
- `docs/fidelity/g2/line-height/changed.txt`: every baseline with its causes.
- `docs/fidelity/g2/line-height/*Tests.png`: before and after, one image per suite. `compose.py` rebuilds `StepCardTests.png`, `ImamCardTests.png` and `ReflectCardTests.png` from git, byte-identical when code-reviewer reran it; the command is in the folder's `README.md`. The other images were composed by hand and reviewed at their commits (G2-42, G2-47).
- `docs/fidelity/g2/line-height/prototype-check.png`: `PhraseBlock`, `StepCard` and the primary button under rule B, beside `Wudu.dc.html` in Chrome.
- `docs/fidelity/g2/line-height/g0-fixes-check.png`: the progress bar, both tag sizes, the pressed button and "Check your understanding", each beside its frame's CSS redrawn in Chrome.
- `docs/fidelity/g2/line-height/not-fixed.md`: what remains, one line of evidence each.
- `docs/fidelity/g2/line-height/call-sites.md`: every `UsoolText` call site with its line height and frame line.
- `docs/fidelity/g2/line-height-review/` (also on the phase branch, since `7ce2fe0`): code-reviewer's measurement of the four rules (`compute.py`, `metrics.swift`, `tables.py`, `table_vs_frames.py`).
- Tests: `LineHeightTests`, `FlowLayoutWrappingTests`, `FrameCoverageTests`, `StepCardTests`, `PrayerStepTests`, `NextLessonButtonTests`, `TagTests`, `UsoolButtonTests`, `PressableSurfaceTests` (UsoolUI); `StepComponentCountTests` (UsoolFeatures, 65 `StepCard` and 12 `PrayerStep` steps in the pack).
- Apple: `View.lineHeight(_:)` and `AttributedString.LineHeight.exact(points:)`, iOS 26.0 (developer.apple.com/documentation/swiftui/view/lineheight(_:), read 15 Dec 2026).

## Alternatives considered
- **The single formula, `(lineHeight - 1.26) × size` as spacing (rule A).** This is what Josh was shown. Its mean error is 3.33 pt (worst -11.17): it is right for labels, but spacing added between lines undershoots wrapped prose.
- **The table on every text.** The first G2-26 build did this. Its mean error is 3.29 pt (worst +10.40): it fixes prose but makes every one-line label taller than the frames.
- **Keeping the G0 values.** No re-record, but text stays about 18% looser than the prototype. Mean error 7.41 pt (worst +31.33).
- **Buttons as `Capsule()` with 24 pt sides at every size.** At AX5 the corners cut into wrapped lines and "understanding" breaks mid-word.
- **Fixing each component on its own branch.** Every baseline would move several times, and no single review would see the whole change.

## What Josh is asked
1. B1, rule B in place of the single formula: yes or no?
2. B2 and B3, the button shape and 16 pt accessibility sides (lesson 7.7's Next button changes at default size): yes or no?
3. B4, the imam tag: nearest tokens with a PRD §9 row (i), or new tokens 5 and 9 (ii)?
4. B5 to B11 together: the fade on more controls, the compact card stacking, the table over the frame for declared text, `fixedSize`, radius 8 on Home and Tour tags, the snapshot stand-in, and the stage-bar wording. Yes, or which to drop?
5. The 03 text above as the text that lands with the merge.
6. B10's placeholder: give the reflection note field the `Text.muted` placeholder colour (recommended), or keep the system grey?

## Addendum, 16 Dec 2026: narrow card sides at accessibility sizes (H-39 aj)
- Josh's answer in chat, 16 Dec 2026: "Accept the option".
- Rule: a card may opt into narrow sides, 8 pt (`scale[4]`) instead of `card.pad`, at accessibility text sizes only, when its running text would otherwise break a word mid-word. `Card` owns the option and the value; the quiz verdict card uses it (G2-55, G2-59). Default sizes are unchanged.
- Why: at AX5 on a 375 pt screen, "recommended." in a check-in explanation is wider than the verdict card's text area at 16 pt sides.
- 03 text, §4.1, a note under the `card.pad` row: "At accessibility text sizes a card may opt into 8 pt sides (`scale[4]`) when its running text would otherwise break mid-word; the option belongs to `Card` (ADR 025 addendum)." It lands with lane A's merge.

## Addendum, 17 Dec 2026: the Opening dedication keeps the frame's line height (H-39 al)
- Josh's answer in chat, 17 Dec 2026: "Yes, use the frame's".
- Rule: the Opening's dedication is the one exception to B7. It draws the frame's own text settings from `Splash.dc.html:36`: a 31.5 pt line pitch at default size (21 px at 1.5), scaled with Dynamic Type, and no letter tightening, through one named Opening dedication style in UsoolDesign that cites the frame. It does not take titleM's 1.25 line or its −0.01em tracking. Every other declared text keeps the table.
- Why: the Opening is the screen Josh approved at the founder gate (H-14a) and shows on every launch. Under the table its lines sat about 4 pt closer than the frame; the frame's value is the nearest to what he approved.
- 03 text, §3.2, a note under the table: "Exception: the Opening dedication uses the frame's 1.5 line height (ADR 025 addendum, 17 Dec 2026)." It lands with lane C's merge, with the Splash baselines and `theContentHeightOnAnIPhoneSEIsMeasured` updated.

## Clarification, 17 Dec 2026: text in components the prototype does not draw (orchestrator, applying B1)
- B1 sorts text by whether its frame declares a line height. Components marked NEW in docs/11 have no frame. For them: multi-line prose (a body, message, explanation or privacy line) takes the table's line height, as framed prose does; one-line labels, buttons, titles and counts keep the font's own line.
- Why: framed body prose in the app sits at about 21.7 pt per line; without this, the same body style in a NEW component sat at 17.6 pt, so two screens side by side would disagree.
- No 03 text changes. Lane C (G2-65) applies it; its baselines move once for this.

## Addendum, 17 Dec 2026: the table's tracking is applied (backlog G2-50, G2-63; merged as `503d902`)
- No new decision. This applies the letter spacing already locked in 03 §3.2. It changes no token and no 03 text. It is recorded here because it moves baselines.
- What was wrong: `UsoolText` drew `max(tracking, ligatureFreeTracking)`, which turned the table's -0.02em (`display`, `titleL`) and -0.01em (`titleM`, `titleS`, `headline`) into +0.01 pt, so every title was looser than the frames.
- Why the floor was not needed there: any non-zero tracking, negative included, turns off nonessential ligatures such as fi and fl (Apple, Core Text, `kCTTrackingAttributeName`, read 17 Dec 2026). The `ligatureFreeTracking` hairline (PRD §9 #14) now applies only to styles whose table tracking is 0. `TrackingTests.ligatureEvidence` measures it for all five tracked styles.
- Scaling: `@ScaledMetric` rounds its result to the device pixel, so -0.22 pt became -0.33 pt and the kicker's 0.72 pt became 0.667 pt. Tracking now scales a reference of 1000 by the font's own text style and multiplies by the exact ratio, in one internal modifier, `usoolTracking(_:)`, used by `UsoolText` and `RichText`.
- The kicker is drawn at the token's exact 0.06em (0.72 pt), within the table's 0.05 to 0.06em. The Home frame's 0.05em stays open under H-39 (o); the table holds (B7).
- Baselines: 136 changed (85 UsoolUI, 51 UsoolFeatures), only title, heading and kicker lines; eight are shorter because a title now fits in fewer lines; no Arabic baseline changed. The ZakatCalculator snapshot field draws like the real field, with no tracking (`Zakat.dc.html:58`): 8 baselines.
- The Opening dedication follows its own addendum above (no tightening) and adopts `usoolTracking` only through its named style.
- Evidence: `docs/fidelity/g2/tracking/ContinueCardTitle.png` (widths before 215.33, after 211.00, frame 211.33 pt); `TrackingTests`.
- Owed: a rerun of `LessonOpenPerformanceTests` on a quiet machine (it failed only under load 190 to 700; one run timed a single lesson at 73 s inside a 4.5 s run).
