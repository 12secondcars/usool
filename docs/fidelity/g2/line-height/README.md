# Line-height and design-change evidence (G2-37, G2-42, G2-47, G2-53)

- `changed.txt`: every snapshot baseline in the repo against the comparison base, with every cause.
- `call-sites.md`: the `UsoolText` call sites and their line height.
- `not-fixed.md`: what the branch does not fix, one line of evidence each.
- `*Tests.png`: before and after pictures, one per suite.
- `compose.py`: builds `StepCardTests.png`, `ImamCardTests.png`, `ReflectCardTests.png` and
  `../tracking/ContinueCardTitle.png` from the baselines in git (`git show <rev>:<path>`) or the working tree. Every
  panel of an image is at one scale. One panel of `ContinueCardTitle.png` is rendered from
  `../tracking/frame-continue-card.html` by headless Google Chrome (needed for that image only). The other pictures
  were composed by hand in earlier rounds.

To rebuild the images, from the repository root:

```
cd tools && uv run --quiet --with pillow==13.0.0 python ../docs/fidelity/g2/line-height/compose.py
```

Pass an image name to build only that one, for example `... compose.py ../tracking/ContinueCardTitle.png`
(the name is the one in `Spec.name`, relative to this folder). With no name it builds all four.

It needs `uv` and network or a cached `pillow==13.0.0` (the version the images were built with; the three PNGs
rebuild byte-identical with it), and the revisions it names (`1fccdb4`, `639df52`, `4d3d67d`) in the
local git history. It writes only the four PNGs above.

It passes the `tools/` ruff and mypy settings. From `tools/`:

```
uv run ruff check ../docs/fidelity/g2/line-height/compose.py
uv run --with pillow==13.0.0 python -m mypy --strict ../docs/fidelity/g2/line-height/compose.py
```

(Pillow is not a dependency of `tools/`, so mypy needs it added with `--with`.)
