"""Tests for generate_g2_fidelity_images.py, the one fidelity renderer.

    python3 -m unittest ios/Packages/UsoolUI/Scripts/test_generate_g2_fidelity_images.py

Needs Google Chrome, like the script. The tests build small frames of their own in a temporary directory and read the
committed images in docs/fidelity/g2/. FIDELITY_SCRIPT=/path/to/script.py runs the same tests against another copy of
the script (used to watch them fail against the version before G2-59).
"""
import importlib.util
import json
import os
import re
import struct
import tempfile
import unittest
import zlib
from pathlib import Path

HERE = Path(__file__).resolve().parent
SCRIPT = Path(os.environ.get("FIDELITY_SCRIPT", HERE / "generate_g2_fidelity_images.py"))
spec = importlib.util.spec_from_file_location("fidelity", SCRIPT)
fidelity = importlib.util.module_from_spec(spec)
spec.loader.exec_module(fidelity)

IMAGES = ["AnswerOption", "SchoolFilter", "SegmentedFilter", "QuizQuestion", "ResultCard", "LessonRow", "StageAccordion", "HeartStateCard",
          "WelcomeStep", "TourOverlay", "TourStartList"]


def png_rows(path):
    """(width, height, rows) of an 8-bit non-interlaced RGB or RGBA PNG; each row is a bytes of its pixels."""
    data = Path(path).read_bytes()
    assert data[:8] == b"\x89PNG\r\n\x1a\n", path
    position, idat, width, height, channels = 8, b"", 0, 0, 0
    while position < len(data):
        length, kind = struct.unpack(">I4s", data[position:position + 8])
        body = data[position + 8:position + 8 + length]
        if kind == b"IHDR":
            width, height, depth, colour = struct.unpack(">IIBB", body[:10])
            assert depth == 8 and colour in (2, 6), "only 8-bit RGB and RGBA are read"
            channels = 3 if colour == 2 else 4
        elif kind == b"IDAT":
            idat += body
        position += 12 + length
    raw, stride, rows, previous = zlib.decompress(idat), width * channels, [], bytearray(width * channels)
    for row in range(height):
        start = row * (stride + 1)
        kind, line = raw[start], bytearray(raw[start + 1:start + 1 + stride])
        for i in range(stride):
            left = line[i - channels] if i >= channels else 0
            up = previous[i]
            upper_left = previous[i - channels] if i >= channels else 0
            if kind == 1:
                line[i] = (line[i] + left) & 255
            elif kind == 2:
                line[i] = (line[i] + up) & 255
            elif kind == 3:
                line[i] = (line[i] + (left + up) // 2) & 255
            elif kind == 4:
                estimate = left + up - upper_left
                from_left, from_up, from_corner = abs(estimate - left), abs(estimate - up), abs(estimate - upper_left)
                if from_left <= from_up and from_left <= from_corner:  # ties go to left, then up, as the PNG spec says
                    nearest = left
                elif from_up <= from_corner:
                    nearest = up
                else:
                    nearest = upper_left
                line[i] = (line[i] + nearest) & 255
        rows.append(bytes(line))
        previous = line
    return width, height, rows, channels


def write_frame(directory, body, script, preview, helmet=""):
    path = Path(directory) / "Probe.dc.html"
    props = json.dumps({"$preview": preview})
    path.write_text(f"<x-dc>\n<helmet>{helmet}</helmet>\n{body}\n</x-dc>\n"
                    f"<script type=\"text/x-dc\" data-dc-script data-props='{props}'>\n{script}\n</script>\n", encoding="utf-8")
    return path


class FrameRuntimeTests(unittest.TestCase):
    PREVIEW = {"width": 321, "height": 100}

    def region(self, body, values="{}", helmet="", preview=None):
        with tempfile.TemporaryDirectory() as directory:
            frame = write_frame(directory, body, f"class Component extends DCLogic {{ renderVals() {{ return {values}; }} }}",
                                preview or self.PREVIEW, helmet)
            return fidelity.frame_region("probe", str(frame), {})

    def fails(self, body, values="{}"):
        with self.assertRaises(SystemExit) as raised:
            self.region(body, values)
        return str(raised.exception)

    def test_a_binding_with_nothing_behind_it_stops_the_run_and_names_it(self):
        self.assertIn("{{ missing }}", self.fails("<div>{{ missing }}</div>"))
        self.assertIn("{{ a.b }}", self.fails("<div>{{ a.b }}</div>", "{a: {}}"))
        self.assertIn("{{ gone }}", self.fails("<div style=\"{{ gone }}\"></div>"))
        self.assertIn("{{ gone }}", self.fails("<div title=\"x {{ gone }} y\"></div>"))

    def test_syntax_it_does_not_run_stops_the_run(self):
        self.assertIn("unsupported binding syntax", self.fails("<div>{{ a ? 1 : 2 }}</div>", "{a: 1}"))
        self.assertIn("unsupported binding syntax", self.fails("<div>{{ a + 1 }}</div>", "{a: 1}"))
        self.assertIn("<sc-switch>", self.fails("<div><sc-switch value=\"{{ a }}\"></sc-switch></div>", "{a: 1}"))
        self.assertIn("not an array", self.fails("<div><sc-for list=\"{{ a }}\" as=\"x\"><b>{{ x }}</b></sc-for></div>", "{a: 3}"))

    def test_a_value_that_is_there_is_drawn_and_an_empty_string_is_not_a_failure(self):
        markup, _, width, _ = self.region("<div>[{{ a }}][{{ b }}]<sc-if value=\"{{ c }}\"><i>yes</i></sc-if></div>",
                                          "{a: 'hello', b: '', c: true}")
        self.assertIn("[hello][]", markup)
        self.assertIn("<i>yes</i>", markup)
        self.assertEqual(width, 321)

    def test_the_react_unitless_properties_get_no_px(self):
        markup, _, _, _ = self.region("<div style=\"{{ s }}\"></div>",
                                      "{s: {flexGrow: 2, flexShrink: 0, order: 3, opacity: 0.5, fontWeight: 800, "
                                      "lineHeight: 1.55, zIndex: 4, width: 40, marginTop: 6}}")
        for expected in ["flex-grow:2", "flex-shrink:0", "order:3", "opacity:0.5", "font-weight:800", "line-height:1.55",
                         "z-index:4", "width:40px", "margin-top:6px"]:
            self.assertIn(expected, markup)

    def test_the_frames_style_blocks_and_the_helmets_are_kept(self):
        with tempfile.TemporaryDirectory() as directory:
            frame = write_frame(directory, "<style>.inner{height:20px}</style><div id=\"box\" class=\"inner helmet\"></div>",
                                "class Component extends DCLogic { renderVals() { return {}; } }", self.PREVIEW,
                                helmet="<style>.helmet{background:#ff0000}</style>")
            _, styles, _, props = fidelity.frame_parts(str(frame))
        self.assertIn(".inner{height:20px}", styles)
        self.assertIn(".helmet{background:#ff0000}", styles)
        self.assertEqual(props["$preview"], self.PREVIEW)

    def test_the_whole_frame_is_drawn_at_its_own_width_with_its_own_styles(self):
        with tempfile.TemporaryDirectory() as directory:
            frame = write_frame(directory, "<div id=\"box\" class=\"inner helmet\"></div>",
                                "class Component extends DCLogic { renderVals() { return {}; } }", self.PREVIEW,
                                helmet="<style>.inner{height:70px}.helmet{background:#ff0000}</style>")
            out = Path(directory) / "out.png"
            fidelity.whole_frame(str(frame), out, {}, {}, 2)
            width, height, rows, channels = png_rows(out)
        self.assertEqual((width, height), (self.PREVIEW["width"] * 2, 70 * 2))  # no 390, no constant added
        self.assertEqual(tuple(rows[height // 2][:3]), (255, 0, 0))  # the helmet's rule was applied


class LaneAImageTests(unittest.TestCase):
    """The committed images hold their whole page: the page's own padding is the last thing on every side."""

    def test_nothing_is_cut_off_at_the_bottom_or_the_right(self):
        padding = 16 * fidelity.SCALE
        for name in IMAGES:
            with self.subTest(name):
                width, height, rows, channels = png_rows(fidelity.OUT / f"{name}.png")
                white = b"\xff" * channels
                for row in rows[height - padding:]:
                    self.assertEqual(row, white * width, f"{name}: ink in the last {padding} px rows, the page is cut")
                for row in rows:
                    self.assertEqual(row[-padding * channels:], white * padding, f"{name}: ink at the right edge")


if __name__ == "__main__":
    unittest.main()
