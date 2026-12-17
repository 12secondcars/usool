# How the three tour images are made (G2-16, G2-52, G2-60)

Each image is two steps, run from the repository root: `render_frame.py` draws the prototype frame as it is drawn
(its own template and script, the bundled fonts, nothing retyped), then `compose.py` puts it beside the app's
snapshot baselines at one scale with a caption on each picture and the list of differences under them. Both need
Google Chrome (the path is at the top of each script); `compose.py` draws through Chrome too and needs no other
package.

The frame's `step` is zero-based (`step: 2` is stop 3 of 8). The baselines are the ones under
`ios/Packages/UsoolUI/Tests/UsoolUIComponentTests/__Snapshots__/`. Set `OUT` to a scratch directory.

## TourOverlay.png (stop 3, the Path stop, new-Muslim profile)

```
python3 docs/fidelity/g2/render/render_frame.py prototype/TourBody.dc.html $OUT/tour3.png \
    --props '{"start":"new"}' --state '{"step":2}'
python3 docs/fidelity/g2/render/compose.py docs/fidelity/g2/TourOverlay.png \
    "TourOverlay: the frame as drawn (left, 390 pt) and the app snapshot (right, 402 pt), Path stop" \
    --image "Frame TourBody.dc.html, new-Muslim profile, stop 3 of 8, as drawn|$OUT/tour3.png|390" \
    --image "App touroverlay_stop3_default (sample words for header, Skip, Back, Next)|ios/Packages/UsoolUI/Tests/UsoolUIComponentTests/__Snapshots__/TourOverlayTests/touroverlay_stop3_default.png|402" \
    --note "<one line per difference, as listed in the docs/11 TourOverlay row>"
```

## TourStartList.png (finish stop, new-Muslim profile)

```
python3 docs/fidelity/g2/render/render_frame.py prototype/TourBody.dc.html $OUT/tour8.png \
    --props '{"start":"new"}' --state '{"step":7}'
python3 docs/fidelity/g2/render/compose.py docs/fidelity/g2/TourStartList.png \
    "TourStartList: the frame as drawn (left, 390 pt) and the app snapshot (right, 402 pt)" \
    --image "Frame TourBody.dc.html, new-Muslim profile, finish stop; row 2 is the frame's own binding|$OUT/tour8.png|390" \
    --image "App tourstartlist_new_default (lesson titles from the lesson files)|ios/Packages/UsoolUI/Tests/UsoolUIComponentTests/__Snapshots__/TourStartListTests/tourstartlist_new_default.png|402" \
    --note "<one line per difference, as listed in the docs/11 TourStartList row>"
```

## WelcomeStep.png (the frame's one page and the app's three steps)

```
python3 docs/fidelity/g2/render/render_frame.py prototype/Main.dc.html $OUT/welcome.png
python3 docs/fidelity/g2/render/compose.py docs/fidelity/g2/WelcomeStep.png \
    "WelcomeStep: the frame as drawn (left, 390 pt, one page) and the app's three steps (402 pt each)" \
    --image "Frame Main.dc.html as drawn (one scrolling page)|$OUT/welcome.png|390" \
    --image "App welcomestep_one_default (step 1)|<__Snapshots__/WelcomeStepTests/welcomestep_one_default.png>|402" \
    --image "App welcomestep_two_default (step 2, with Back)|<.../welcomestep_two_default.png>|402" \
    --image "App welcomestep_three_default (step 3, with Back)|<.../welcomestep_three_default.png>|402" \
    --note "<one line per difference, as listed in the docs/11 WelcomeStep row>"
```

The notes are the captions printed on the committed images and repeated in the docs/11 rows. These images predate the
line-height merge and are re-shot with the single fidelity renderer (G2-59); this folder goes when that is done.
