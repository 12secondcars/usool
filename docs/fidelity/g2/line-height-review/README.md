# Line-height review scripts (G2-26, 14 Dec 2026)

Written by code-reviewer to compare four line-height rules against the prototype frames in headless Chrome.

- `metrics.swift`, `tables.py`: the fonts' own line metrics (CoreText on the bundled TTFs).
- `compute.py`: the text-stack height of each matched component under each rule.
- `table_vs_frames.py`: how often a frame's declared line height differs from the 03 §3.2 table.

The Chrome probe page (`facts.html`, 1.6 MB with the fonts embedded) is not kept; `compute.py` holds the measured values.
