# G3 fidelity side-by-sides (G3-26)

For Josh's approval. One row per PRD §4.2 screen: the prototype frame's first screenful (`frames/<Frame>_top.png`, cut from the whole frame that `generate_g2_fidelity_images.py --whole` draws from `prototype/<Frame>.dc.html`; the script leaves the whole frames in `build/fidelity-g3/frames/`), then the app on the same screen in the prototype's state (Toronto, Sun 29 Nov 2026, 1:30 PM, a returning user), on the iPhone 17 and the iPhone SE (3rd generation), at the default text size and AX3.

Made by `ios/Scripts/fidelity-g3.sh`, which runs `FidelityCaptureTests` on temporary simulators. The screenshots were taken on 1 Jan 2027 (iPhone 17 and iPhone SE (3rd generation), iOS 26.5 simulator, Xcode 27.3).

Differences listed in PRD §9 are intended. The ones marked **Not in §9** are yours to decide: fix, or add to §9. Settings and Large steps have no frame (§9 #10, #19).

When you approve, the approval goes in `docs/fidelity/approved.md` (the G3 gate's check looks for that file). It has not been written for you.

## Opening (§6.1, frame `Splash`)

Matches. The line صَدَقَةٌ جَارِيَةٌ under the dedication is in PRD §6.1's layout though the frame has none; the bar fills as the Opening advances (§9 #1). At AX3 the dedication wraps to nine lines and scrolls.

| Frame | iPhone 17 | iPhone 17, AX3 | iPhone SE | iPhone SE, AX3 |
|---|---|---|---|---|
| <img src="frames/Splash_top.png" width="180"> | <img src="app/Splash_17_default.png" width="180"> | <img src="app/Splash_17_ax3.png" width="180"> | <img src="app/Splash_se_default.png" width="180"> | <img src="app/Splash_se_ax3.png" width="180"> |

## Welcome, step 1 (§6.2, frame `Main`)

One step per screen (§9 #2), so the school chips and the intention card are on steps 2 and 3. "Step 1 of 3" sits above the title, not beside the wordmark.

| Frame | iPhone 17 | iPhone 17, AX3 | iPhone SE | iPhone SE, AX3 |
|---|---|---|---|---|
| <img src="frames/Main_top.png" width="180"> | <img src="app/Main_17_default.png" width="180"> | <img src="app/Main_17_ax3.png" width="180"> | <img src="app/Main_se_default.png" width="180"> | <img src="app/Main_se_ax3.png" width="180"> |

## Quick tour, first stop (§6.3, frame `Tour`)

The frame is `TourBody` (Tour.dc.html imports it). **Fixed this round:** the tour did not fill the screen at the default size (white bands above and below), and the intro card had no gold rule under "Usool". **Not fixed, yours to decide:** the wordmark sits on its own line above "Quick tour · 1 of 8" and Skip; the frame puts all three on one row.

| Frame | iPhone 17 | iPhone 17, AX3 | iPhone SE | iPhone SE, AX3 |
|---|---|---|---|---|
| <img src="frames/Tour_top.png" width="180"> | <img src="app/Tour_17_default.png" width="180"> | <img src="app/Tour_17_ax3.png" width="180"> | <img src="app/Tour_se_default.png" width="180"> | <img src="app/Tour_se_ax3.png" width="180"> |

## Today (§6.4, frame `Home`)

The gear is §9 #26. No Arabic prayer name on the next-prayer card (no reviewed source yet, owed content). No Hijri date after the greeting: the UI runs use the times calculated on the phone, which have no Hijri month (§9 #4). The ticks, the Continue bar, the dimension bars and the dhikr count start empty in the test seed; the frame shows a day in progress.

| Frame | iPhone 17 | iPhone 17, AX3 | iPhone SE | iPhone SE, AX3 |
|---|---|---|---|---|
| <img src="frames/Home_top.png" width="180"> | <img src="app/Home_17_default.png" width="180"> | <img src="app/Home_17_ax3.png" width="180"> | <img src="app/Home_se_default.png" width="180"> | <img src="app/Home_se_ax3.png" width="180"> |

## The Path (§6.5, frame `Path`)

Matches. The frame shows the whole accordion open; the screenshot is its first screenful with Essentials first on (the seed's profile).

| Frame | iPhone 17 | iPhone 17, AX3 | iPhone SE | iPhone SE, AX3 |
|---|---|---|---|---|
| <img src="frames/Path_top.png" width="180"> | <img src="app/Path_17_default.png" width="180"> | <img src="app/Path_17_ax3.png" width="180"> | <img src="app/Path_se_default.png" width="180"> | <img src="app/Path_se_ax3.png" width="180"> |

## Lesson 1.3 (generic renderer) (§6.5, frame `Lesson`)

"3 / 4" (§9 #6). **Not in §9:** "The story" is a heading above the beige box, where the frame puts a green "THE STORY" kicker inside it; the three dimension cards put the Arabic large at the top right, where the frame has it small in a green tile at the left.

| Frame | iPhone 17 | iPhone 17, AX3 | iPhone SE | iPhone SE, AX3 |
|---|---|---|---|---|
| <img src="frames/Lesson_top.png" width="180"> | <img src="app/Lesson_17_default.png" width="180"> | <img src="app/Lesson_17_ax3.png" width="180"> | <img src="app/Lesson_se_default.png" width="180"> | <img src="app/Lesson_se_ax3.png" width="180"> |

## Check-in (§6.6, frame `Quiz`)

**Not in §9:** "Choose an answer. There's no penalty for getting it wrong." sits under the answers; the frame puts it at the foot of the screen.

| Frame | iPhone 17 | iPhone 17, AX3 | iPhone SE | iPhone SE, AX3 |
|---|---|---|---|---|
| <img src="frames/Quiz_top.png" width="180"> | <img src="app/Quiz_17_default.png" width="180"> | <img src="app/Quiz_17_ax3.png" width="180"> | <img src="app/Quiz_se_default.png" width="180"> | <img src="app/Quiz_se_ax3.png" width="180"> |

## Wudu guide (3.3) (§6.7, frame `Wudu`)

"Step through it" is guide mode (§9 #18). Otherwise matches the frame's order.

| Frame | iPhone 17 | iPhone 17, AX3 | iPhone SE | iPhone SE, AX3 |
|---|---|---|---|---|
| <img src="frames/Wudu_top.png" width="180"> | <img src="app/Wudu_17_default.png" width="180"> | <img src="app/Wudu_17_ax3.png" width="180"> | <img src="app/Wudu_se_default.png" width="180"> | <img src="app/Wudu_se_ax3.png" width="180"> |

## How to pray (3.5) (§6.8, frame `Prayer`)

"Large steps" is §9 #19. Otherwise matches.

| Frame | iPhone 17 | iPhone 17, AX3 | iPhone SE | iPhone SE, AX3 |
|---|---|---|---|---|
| <img src="frames/Prayer_top.png" width="180"> | <img src="app/Prayer_17_default.png" width="180"> | <img src="app/Prayer_17_ax3.png" width="180"> | <img src="app/Prayer_se_default.png" width="180"> | <img src="app/Prayer_se_ax3.png" width="180"> |

## Prayer reference (3.6) (§6.9, frame `PrayerMore`)

Drawn by the new prayerReference template (H-61 (a)): the structure table matches the frame's four columns.

| Frame | iPhone 17 | iPhone 17, AX3 | iPhone SE | iPhone SE, AX3 |
|---|---|---|---|---|
| <img src="frames/PrayerMore_top.png" width="180"> | <img src="app/PrayerMore_17_default.png" width="180"> | <img src="app/PrayerMore_17_ax3.png" width="180"> | <img src="app/PrayerMore_se_default.png" width="180"> | <img src="app/PrayerMore_se_ax3.png" width="180"> |

## Prayer tab (3.7) (§6.10, frame `Times`)

No Arabic prayer names (owed content, as on Today) and no Hijri line under the title (calculated times, §9 #4). Zuhr 12:07 and Hanafi ʿAsr 3:00 are the phone's calculation; the frame's 12:06 and 3:01 are the API's.

| Frame | iPhone 17 | iPhone 17, AX3 | iPhone SE | iPhone SE, AX3 |
|---|---|---|---|---|
| <img src="frames/Times_top.png" width="180"> | <img src="app/Times_17_default.png" width="180"> | <img src="app/Times_17_ax3.png" width="180"> | <img src="app/Times_se_default.png" width="180"> | <img src="app/Times_se_ax3.png" width="180"> |

## Qiblah compass (§6.11, frame `Qibla`)

The buttons are plain `UsoolButton`s (§9 #21). Matches otherwise.

| Frame | iPhone 17 | iPhone 17, AX3 | iPhone SE | iPhone SE, AX3 |
|---|---|---|---|---|
| <img src="frames/Qibla_top.png" width="180"> | <img src="app/Qibla_17_default.png" width="180"> | <img src="app/Qibla_17_ax3.png" width="180"> | <img src="app/Qibla_se_default.png" width="180"> | <img src="app/Qibla_se_ax3.png" width="180"> |

## Zakah (3.9) (§6.12, frame `Zakat`)

With the frame's nisab (CAD 14,223 gold, 1,192 silver); the card and the calculator match. **Not in §9:** the app gives the lesson the same header as every other (progress segments, kicker, large title, "6 min read"), where frame Zakat has the compact back-and-title bar. The "Updated" date follows the phone's region (the simulator's is the US, so "Nov 29, 2026").

| Frame | iPhone 17 | iPhone 17, AX3 | iPhone SE | iPhone SE, AX3 |
|---|---|---|---|---|
| <img src="frames/Zakat_top.png" width="180"> | <img src="app/Zakat_17_default.png" width="180"> | <img src="app/Zakat_17_ax3.png" width="180"> | <img src="app/Zakat_se_default.png" width="180"> | <img src="app/Zakat_se_ax3.png" width="180"> |

## Four schools (1.4) (§6.13, frame `Schools`)

**Fixed this round:** the opening paragraph ("You don't have to work out Islamic law on your own…") was missing. The lesson's `intro` was never drawn, in 36 lessons; it is now, under "8 min read".

| Frame | iPhone 17 | iPhone 17, AX3 | iPhone SE | iPhone SE, AX3 |
|---|---|---|---|---|
| <img src="frames/Schools_top.png" width="180"> | <img src="app/Schools_17_default.png" width="180"> | <img src="app/Schools_17_ax3.png" width="180"> | <img src="app/Schools_se_default.png" width="180"> | <img src="app/Schools_se_ax3.png" width="180"> |

## Schools compared, part 1 (§6.13, frame `SchoolsCompare`)

Matches.

| Frame | iPhone 17 | iPhone 17, AX3 | iPhone SE | iPhone SE, AX3 |
|---|---|---|---|---|
| <img src="frames/SchoolsCompare_top.png" width="180"> | <img src="app/SchoolsCompare_17_default.png" width="180"> | <img src="app/SchoolsCompare_17_ax3.png" width="180"> | <img src="app/SchoolsCompare_se_default.png" width="180"> | <img src="app/SchoolsCompare_se_ax3.png" width="180"> |

## Schools compared, part 2 (§6.13, frame `SchoolsCompare2`)

Matches.

| Frame | iPhone 17 | iPhone 17, AX3 | iPhone SE | iPhone SE, AX3 |
|---|---|---|---|---|
| <img src="frames/SchoolsCompare2_top.png" width="180"> | <img src="app/SchoolsCompare2_17_default.png" width="180"> | <img src="app/SchoolsCompare2_17_ax3.png" width="180"> | <img src="app/SchoolsCompare2_se_default.png" width="180"> | <img src="app/SchoolsCompare2_se_ax3.png" width="180"> |

## Words (§6.14, frame `Words`)

Matches.

| Frame | iPhone 17 | iPhone 17, AX3 | iPhone SE | iPhone SE, AX3 |
|---|---|---|---|---|
| <img src="frames/Words_top.png" width="180"> | <img src="app/Words_17_default.png" width="180"> | <img src="app/Words_17_ax3.png" width="180"> | <img src="app/Words_se_default.png" width="180"> | <img src="app/Words_se_ax3.png" width="180"> |

## The 99 Names (§6.14, frame `Names`)

One list of 99 with "Go to a Name" (§9 #7, #23), so frame NamesMore has no screen of its own. The Arabic heading over the title is left out (not in the pack yet, H-52).

| Frame | iPhone 17 | iPhone 17, AX3 | iPhone SE | iPhone SE, AX3 |
|---|---|---|---|---|
| <img src="frames/Names_top.png" width="180"> | <img src="app/Names_17_default.png" width="180"> | <img src="app/Names_17_ax3.png" width="180"> | <img src="app/Names_se_default.png" width="180"> | <img src="app/Names_se_ax3.png" width="180"> |

## Heart (§6.15, frame `Heart`)

The state cards open closed, with no state chosen (§9 #9, #24); the frame shows them open.

| Frame | iPhone 17 | iPhone 17, AX3 | iPhone SE | iPhone SE, AX3 |
|---|---|---|---|---|
| <img src="frames/Heart_top.png" width="180"> | <img src="app/Heart_17_default.png" width="180"> | <img src="app/Heart_17_ax3.png" width="180"> | <img src="app/Heart_se_default.png" width="180"> | <img src="app/Heart_se_ax3.png" width="180"> |

## Your circle (§6.16, frame `Circle`)

"Find a mentor" instead of the mentor placeholders, no Ask a teacher, Near you asks for a city (§9 #8, #25).

| Frame | iPhone 17 | iPhone 17, AX3 | iPhone SE | iPhone SE, AX3 |
|---|---|---|---|---|
| <img src="frames/Circle_top.png" width="180"> | <img src="app/Circle_17_default.png" width="180"> | <img src="app/Circle_17_ax3.png" width="180"> | <img src="app/Circle_se_default.png" width="180"> | <img src="app/Circle_se_ax3.png" width="180"> |
