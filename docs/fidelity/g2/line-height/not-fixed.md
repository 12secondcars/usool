# What this branch does not fix (G2-42)

A plain list, so nobody reads the evidence as saying more than it does. Each line has one line of evidence.

- Paragraph glyphs sit about 2 pt higher than the same text in the frames. Evidence: `.lineHeight(.exact)` puts the extra space below the baseline, CSS splits it above and below; measured in the G2-37 prototype check.
- The type table differs from the line heights the frames declare in 752 places. Evidence: the G2-37 review counted them; the table (03 §3.2) is the reference, the frames are not.
- Arabic line spacing is unchanged and looser than the frames. Evidence: `UsoolFont.arabicLineSpacing` is untouched and no `ArabicTextTests` baseline differs from `1fccdb4` (0 of 8).
- The imam tag's height and radius still differ from the frame. Evidence: frame `Schools.dc.html:45` is 57.50 x 25.00 pt with radius 9; the app draws 57.67 x 23.33 pt with radius 8 (the scale has no 5 and no 9). Josh decides the tokens.
- Home and Tour tags have radius 10 in the frames; the app draws 8. Evidence: `Home.dc.html:68`, `TourBody.dc.html:99` (`border-radius: 10px`); the StepCard frame, `Wudu.dc.html:43`, has 8.
- "understanding" still breaks on a 320 pt (Display Zoom) screen even with the Next lesson button's text cap, and a 13-letter word such as "consciousness" would fit at AX4 by under 3 pt if it ever became a Next title. Evidence: the word widths measured for the G2-37 cap decision; no Next title uses it today.
- One real step-title word, 12 letters, is wider than the step card's text width at AX5 on a 375 pt screen (309.0 pt against 303.0 pt), so it breaks inside the card however the header is laid out. Evidence: `StepCardTests.theOnlyRealWordWiderThanTheCardHasTwelveLettersAtAX5On375Points` measures it and fails if a second case appears. A design decision (a text cap or a smaller card padding) is needed; none is made here.
- `make test-ui` has not passed on this branch. Evidence: it was not run for G2-42 (the machine was loaded; the orchestrator runs the catalog audit separately), and the last run before the line-height work is the only one on record.
