#!/usr/bin/env python3
"""Puts the frame as drawn and the app's snapshot(s) side by side, at the same scale, with a caption on each image
and a list of every intentional difference under them. Nothing is cropped except where a --crop says so, and a crop
is named in the caption.

    compose.py OUT.png TITLE --note "..." --note "..." \
        --image "caption|path|width_pt" --image "caption|path|width_pt" [--scale 2]

Each image is shown at its own point width (the frame is 390 pt, a snapshot 402 pt): 1 pt is the same number of
output pixels in every column, so sizes can be compared by eye.
"""
import argparse
import html
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
GAP = 16
MARGIN = 16
CAPTION_LINES = 3
LINE_HEIGHT = 15


def png_size(path: Path) -> tuple[int, int]:
    data = path.read_bytes()[:24]
    return struct.unpack(">II", data[16:24])


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("out")
    parser.add_argument("title")
    parser.add_argument("--note", action="append", default=[])
    parser.add_argument("--image", action="append", required=True)
    parser.add_argument("--scale", type=float, default=2)
    args = parser.parse_args()

    columns = []
    for spec in args.image:
        caption, path, width = spec.split("|")
        pixels = png_size(Path(path))
        columns.append((caption, Path(path), float(width), float(width) * pixels[1] / pixels[0]))
    total_width = MARGIN * 2 + sum(c[2] for c in columns) + GAP * (len(columns) - 1)
    caption_height = CAPTION_LINES * LINE_HEIGHT + 8
    notes_height = (len(args.note) * 2 + 1) * LINE_HEIGHT + 24
    title_height = 28
    height = int(title_height + caption_height + max(c[3] for c in columns) + notes_height + MARGIN * 2)

    cells = "".join(
        f'<div class="col" style="width:{width}px"><div class="cap">{html.escape(caption)}</div>'
        f'<img src="{path.as_uri()}" style="width:{width}px;display:block;outline:1px solid #bbb"></div>'
        for caption, path, width, _ in columns
    )
    notes = "".join(f"<li>{html.escape(note)}</li>" for note in args.note)
    page = f"""<!doctype html><meta charset="utf-8"><style>
body{{margin:0;padding:{MARGIN}px;background:#fff;font:12px/{LINE_HEIGHT}px -apple-system,Helvetica,sans-serif;color:#222}}
h1{{margin:0 0 8px;font-size:15px;line-height:20px}}
.row{{display:flex;gap:{GAP}px;align-items:flex-start}}
.cap{{font-weight:600;height:{caption_height - 8}px;margin-bottom:8px;overflow:hidden}}
ul{{margin:12px 0 0;padding-left:18px}} li{{margin-bottom:2px}}
</style><h1>{html.escape(args.title)}</h1><div class="row">{cells}</div><ul>{notes}</ul>"""
    with tempfile.TemporaryDirectory() as tmp:
        target = Path(tmp) / "compose.html"
        target.write_text(page, encoding="utf-8")
        result = subprocess.run(
            [CHROME, "--headless=new", "--hide-scrollbars", "--allow-file-access-from-files",
             f"--force-device-scale-factor={args.scale}", f"--window-size={int(total_width)},{height}",
             f"--screenshot={args.out}", target.as_uri()],
            capture_output=True, text=True,
        )
    if result.returncode != 0 or not Path(args.out).exists():
        sys.exit(result.stderr)


if __name__ == "__main__":
    main()
