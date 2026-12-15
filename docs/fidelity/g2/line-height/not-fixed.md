# What this branch does not fix (G2-42)

A plain list, so nobody reads the evidence as saying more than it does. Each line has one line of evidence.

- Paragraph glyphs sit about 2 pt higher than the same text in the frames. Evidence: `.lineHeight(.exact)` puts the extra space below the baseline, CSS splits it above and below; measured in the G2-37 prototype check.
- The type table differs from the line heights the frames declare in 752 places. Evidence: the G2-37 review counted them; the table (03 §3.2) is the reference, the frames are not.
- Arabic line spacing is unchanged and looser than the frames. Evidence: `UsoolFont.arabicLineSpacing` is untouched and no `ArabicTextTests` baseline differs from `1fccdb4` (0 of 8).
- The imam tag's height and radius still differ from the frame. Evidence: frame `Schools.dc.html:45` is 57.50 x 25.00 pt with radius 9; the app draws 57.67 x 23.33 pt with radius 8 (the scale has no 5 and no 9). Josh decides the tokens.
- Home and Tour tags have radius 10 in the frames; the app draws 8. Evidence: `Home.dc.html:68`, `TourBody.dc.html:99` (`border-radius: 10px`); the StepCard frame, `Wudu.dc.html:43`, has 8.
- "understanding" still breaks on a 320 pt (Display Zoom) screen even with the Next lesson button's text cap, and a 13-letter word such as "consciousness" would fit at AX4 by under 3 pt if it ever became a Next title. Evidence: the word widths measured for the G2-37 cap decision; no Next title uses it today.
- The compact step card's widest real word fits by a thin margin. Evidence: "congregation" (lesson 6.2) is 300.0 pt against 303.0 pt of text width at AX5 on 375 pt (3.0 pt to spare); at AX5 on 402 pt it is 300.0 of 330.0. `StepCardTests` measures every word of every title a `StepCard` really draws, with no exception. A change to the card padding or the title style would need the test to be run again.
- The `PrayerStep` title fits at AX3 and AX5 on 375 and 402 pt. Evidence: the widest word is "prostrations" (lesson 3.5), 296.7 pt against 303.0 pt at AX5 on 375 pt (6.3 pt to spare), 330.0 pt on 402 pt. `PrayerStepTests` measures every word of every title lesson 3.5 draws as a `PrayerStep`. No word fails.
- Rule B gives declared text the type table's line height, not the frame's. Evidence: the remembrance line is 1.4 in `Home.dc.html:91` and 1.5 in the table (03 §3.2); the app draws the table's.
- `make test-ui` has not passed on this branch. Evidence: it was not run for G2-42 (the machine was loaded; the orchestrator runs the catalog audit separately), and the last run before the line-height work is the only one on record.
