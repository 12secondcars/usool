"""Composes the before and after evidence images in this folder from the baselines in git.

Run from the repository root (see README.md for the exact command):

    cd tools && uv run --quiet --with pillow python ../docs/fidelity/g2/line-height/compose.py

Every panel is a baseline PNG read from git (`git show <rev>:<path>`) or from the working tree, so an image can be
rebuilt at any time and always shows the baselines as they are. Every panel of one image is drawn at the same scale
(`scale` below, in the spec), so the sizes of two baselines can be compared by eye. Captions are wrapped to the
width of their panel. Nothing is re-rendered: no pixel of a baseline is changed, only scaled down for the page.

Covers the images listed in IMAGES: StepCardTests.png, ImamCardTests.png, ReflectCardTests.png and
../tracking/ContinueCardTitle.png (G2-50). The other images in the folder were composed by hand in earlier rounds.

With no argument every image is written. Pass one or more image names, as they appear in `Spec.name` (for example
`../tracking/ContinueCardTitle.png`), to write only those.

One panel of ContinueCardTitle.png is not a baseline: it is rendered from `tracking/frame-continue-card.html` (the
frame's own CSS) by headless Google Chrome at 3x, so that image needs Chrome at `CHROME` below.
"""

from __future__ import annotations

import io
import subprocess
import sys
import tempfile
from dataclasses import dataclass
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[4]
OUT = Path(__file__).resolve().parent
SNAPSHOTS = "ios/Packages/UsoolUI/Tests/UsoolUIComponentTests/__Snapshots__"
FONT = "/System/Library/Fonts/Supplemental/Arial.ttf"
FONT_BOLD = "/System/Library/Fonts/Supplemental/Arial Bold.ttf"

# Revisions the images compare. 1fccdb4 is before any line-height work; 639df52 is the G2-37 head; 4d3d67d is the
# G2-47 head (before G2-53). "now" is the working tree.
NOW = "now"
# A panel drawn from an HTML file (the frame's own CSS) by headless Chrome at 3x, the scale of the baselines.
HTML = "html"
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
HTML_SIZE = (402, 175)


def render_html(path: Path) -> Image.Image:
    """Screenshot of `path` at 402 x 175 pt and 3x (needs Google Chrome; the page must size itself to HTML_SIZE)."""
    with tempfile.TemporaryDirectory() as tmp:
        shot = Path(tmp) / "shot.png"
        subprocess.run(
            [CHROME, "--headless", "--disable-gpu", "--hide-scrollbars", f"--screenshot={shot}",
             f"--window-size={HTML_SIZE[0]},{HTML_SIZE[1]}", "--force-device-scale-factor=3",
             "--virtual-time-budget=2000", path.as_uri()],
            check=True, capture_output=True,
        )
        return Image.open(shot).convert("RGB")


@dataclass(frozen=True)
class Panel:
    caption: str
    rev: str
    path: str

    def load(self) -> Image.Image:
        if self.rev == HTML:
            return render_html(ROOT / self.path)
        if self.rev == NOW:
            return Image.open(ROOT / self.path).convert("RGB")
        data = subprocess.run(
            ["git", "show", f"{self.rev}:{self.path}"], cwd=ROOT, check=True, capture_output=True
        ).stdout
        return Image.open(io.BytesIO(data)).convert("RGB")


@dataclass(frozen=True)
class Spec:
    name: str
    title: str
    scale: float
    rows: list[list[Panel]]
    footer: str


def snap(suite: str, file: str) -> str:
    return f"{SNAPSHOTS}/{suite}/{file}.png"


def wrap(text: str, font: ImageFont.FreeTypeFont, width: int) -> list[str]:
    lines: list[str] = []
    line = ""
    for word in text.split():
        candidate = f"{line} {word}".strip()
        if font.getlength(candidate) <= width or not line:
            line = candidate
        else:
            lines.append(line)
            line = word
    if line:
        lines.append(line)
    return lines


def compose(spec: Spec) -> Image.Image:
    margin, gap = 16, 18
    caption_font = ImageFont.truetype(FONT, 14)
    title_font = ImageFont.truetype(FONT_BOLD, 17)
    footer_font = ImageFont.truetype(FONT, 13)
    laid_rows: list[list[tuple[Panel, Image.Image]]] = []
    for spec_row in spec.rows:
        panels: list[tuple[Panel, Image.Image]] = []
        for panel in spec_row:
            image = panel.load()
            size = (round(image.width * spec.scale), round(image.height * spec.scale))
            panels.append((panel, image.resize(size, Image.Resampling.LANCZOS)))
        laid_rows.append(panels)
    width = max(
        2 * margin + sum(p[1].width for p in row) + gap * (len(row) - 1) for row in laid_rows
    )
    probe = Image.new("RGB", (10, 10))
    draw = ImageDraw.Draw(probe)
    footer_lines = wrap(spec.footer, footer_font, width - 2 * margin)
    y = margin + 24
    placements: list[tuple[int, int, list[str], Image.Image]] = []
    for row in laid_rows:
        captions = [wrap(p.caption, caption_font, scaled.width) for p, scaled in row]
        caption_height = max(len(c) for c in captions) * 18 + 8
        x = margin
        for (_, scaled), lines in zip(row, captions, strict=True):
            placements.append((x, y, lines, scaled))
            x += scaled.width + gap
        y += caption_height + max(scaled.height for _, scaled in row) + gap
    height = y + len(footer_lines) * 17 + margin
    canvas = Image.new("RGB", (width, height), "white")
    draw = ImageDraw.Draw(canvas)
    draw.text((margin, margin), spec.title, fill="black", font=title_font)
    for x, top, lines, scaled in placements:
        for index, line in enumerate(lines):
            draw.text((x, top + index * 18), line, fill="black", font=caption_font)
        picture_top = top + len(lines) * 18 + 8
        # Rows share a caption block height, so pictures in one row line up.
        canvas.paste(scaled, (x, picture_top))
        draw.rectangle(
            [x - 1, picture_top - 1, x + scaled.width, picture_top + scaled.height], outline=(190, 190, 190)
        )
    footer_top = height - margin - len(footer_lines) * 17
    for index, line in enumerate(footer_lines):
        draw.text((margin, footer_top + index * 17), line, fill="black", font=footer_font)
    return canvas


STEP = "StepCardTests"
IMAGES = [
    Spec(
        name="StepCardTests.png",
        title=(
            "StepCardTests: G2-37 branch (639df52) and after (G2-42, unchanged by G2-47 and G2-53). All six at one "
            "scale"
        ),
        scale=0.3,
        rows=[
            [
                Panel(
                    "Before (639df52) stepcard_variants_default.png",
                    "639df52", snap(STEP, "stepcard_variants_default"),
                ),
                Panel(
                    "After: identical, pixel for pixel. Default size is unchanged by G2-42",
                    NOW, snap(STEP, "stepcard_variants_default"),
                ),
                Panel(
                    "Before (639df52) stepcard_variants_ax3.png: badge, title and tag in one row",
                    "639df52", snap(STEP, "stepcard_variants_ax3"),
                ),
                Panel(
                    "After: step card stacking. Badge, then title and count, then the tag",
                    NOW, snap(STEP, "stepcard_variants_ax3"),
                ),
                Panel(
                    "Before (639df52) stepcard_long_ax5_se.png: words break mid-word (ste/p, wit/h, lon/ger)",
                    "639df52", snap(STEP, "stepcard_long_ax5_se"),
                ),
                Panel(
                    "After: stacked; every word whole, and the card is shorter",
                    NOW, snap(STEP, "stepcard_long_ax5_se"),
                ),
            ]
        ],
        footer=(
            "Against 1fccdb4 the default image also differs by line height and tag padding (G2-26b and the G0 fixes, "
            "see the "
            "G2-37 evidence); G2-42 adds only the stacking at accessibility sizes. The widest real step title word, "
            "\"congregation\" (lesson 6.2, compact card), fits at AX5 on 375 pt with 3.0 pt to spare (not-fixed.md); "
            "no real "
            "word is wider than the card. StepCardTests measures every word of every title the cards draw."
        ),
    ),
    Spec(
        name="ImamCardTests.png",
        title="ImamCardTests: before (1fccdb4) and after (G2-42)",
        scale=0.45,
        rows=[
            [
                Panel(
                    "Before (1fccdb4) imam_hanafi_default.png",
                    "1fccdb4", snap("ImamCardTests", "imam_hanafi_default"),
                ),
                Panel(
                    "After: line height, tag padding and the imam tag size",
                    NOW, snap("ImamCardTests", "imam_hanafi_default"),
                ),
            ]
        ],
        footer=(
            "The imam tag's side padding is 10 before and after (the tag padding change, sides 10 to 8, and the imam "
            "size, "
            "sides back to 10, cancel), so its width is unchanged. Only its height (23.33 pt against 25.00 pt in the "
            "frame, "
            "Schools.dc.html:45) and its radius (8 against 9) differ from the frame; those stay open (Josh decides the "
            "tokens)."
        ),
    ),
    Spec(
        name="ReflectCardTests.png",
        title="ReflectCardTests: before (1fccdb4) and after (G2-37), and the note field (G2-47, G2-53)",
        scale=0.45,
        rows=[
            [
                Panel(
                    "Before (1fccdb4) reflectcard_locked_ax3.png",
                    "1fccdb4", snap("ReflectCardTests", "reflectcard_locked_ax3"),
                ),
                Panel(
                    "After: reflectcard_locked_ax3.png. Causes visible: line height, button shape and padding at "
                    "accessibility sizes",
                    NOW, snap("ReflectCardTests", "reflectcard_locked_ax3"),
                ),
            ],
            [
                Panel(
                    "Before (4d3d67d) reflectcard_filled_default.png: ImageRenderer cannot draw the hosted TextField, "
                    "so the field is its yellow 'unavailable' block (the empty baseline was byte-identical)",
                    "4d3d67d", snap("ReflectCardTests", "reflectcard_filled_default"),
                ),
                Panel(
                    "After (G2-53) reflectcard_empty_default.png: the field's static face shows the placeholder",
                    NOW, snap("ReflectCardTests", "reflectcard_empty_default"),
                ),
                Panel(
                    "After (G2-53) reflectcard_filled_default.png: the same face shows the note",
                    NOW, snap("ReflectCardTests", "reflectcard_filled_default"),
                ),
            ],
        ],
        footer=(
            "The static face shares the real field's font, padding, line limits and minimum height "
            "(ReflectNoteMetrics), and "
            "ReflectCardTests compares its height with the real field's. Both draw the placeholder in "
            "Text.muted (ReflectNoteMetrics.placeholder)."
        ),
    ),
]

IMAGES.append(
    Spec(
        name="../tracking/ContinueCardTitle.png",
        title="G2-50: the Continue card title, before (37d80a4), after (this branch) and the frame (Home.dc.html:70)",
        scale=0.4,
        rows=[
            [
                Panel(
                    "Before (37d80a4) continuecard_essential_default.png: headline at +0.01 pt",
                    "37d80a4", snap("ContinueCardTests", "continuecard_essential_default"),
                ),
                Panel(
                    "After: headline at -0.18 pt (-0.01em)",
                    NOW, snap("ContinueCardTests", "continuecard_essential_default"),
                ),
                Panel(
                    "Frame CSS (Home.dc.html:65-73, copied inline styles), Chrome at 3x",
                    HTML, "docs/fidelity/g2/tracking/frame-continue-card.html",
                ),
            ]
        ],
        footer=(
            "Title letter spacing now matches the frame. The kicker is 0.05em in the frame and 0.06em in the table "
            "(03 section 3.2); the app draws the table's value, and ScaledMetric no longer rounds it to a third of a "
            "point. All three pictures are drawn at one scale (0.4 of the 3x pixels)."
        ),
    )
)


def main() -> int:
    only = sys.argv[1:]
    for spec in IMAGES:
        if only and spec.name not in only:
            continue
        target = OUT / spec.name
        compose(spec).save(target)
        print(f"wrote {target.relative_to(ROOT)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
