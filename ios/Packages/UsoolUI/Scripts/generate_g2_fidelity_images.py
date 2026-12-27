"""The fidelity renderer, and the lane A images in docs/fidelity/g2/: the prototype frame drawn by Chrome next to the
app's own default snapshot, 1:1, uncropped.

The prototype half is the FRAME ITSELF. The frame's template (`<x-dc>`), its `<style>` blocks (the helmet's too), its
`data-props` (`$preview` width and height) and its script (`renderVals`) are read from prototype/*.dc.html and run by a
small runtime (the frame's `sc-if`, `sc-for` and `{{ }}` bindings, the same style objects its script builds), so every
word, colour and size on that half comes from the frame file, and no width is ours. The only things this script chooses
are (a) which state to put the frame's own component in (`state`, for example the score or the chosen answer), and
(b) which part of the expanded frame to show (the `select` snippets below, which remove the parts the component does
not draw, such as the top bar, and say so in the image's label). Nothing is retyped.

A binding the runtime cannot resolve, or a template construct it does not support, stops the run with the binding's
name; it never draws an empty string in its place. The helmet's Google Fonts link is dropped: the fonts are the
repo's bundled Plus Jakarta Sans and Amiri, loaded by @font-face.

This is the one fidelity renderer in the repository.

usage (from the repo root):
    python3 ios/Packages/UsoolUI/Scripts/generate_g2_fidelity_images.py [Name ...]
        Names: AnswerOption SchoolFilter SegmentedFilter QuizQuestion ResultCard LessonRow StageAccordion
        HeartStateCard WelcomeStep TourOverlay TourStartList (none = all eleven). The tour images show the whole frame (as
        `--whole` draws it) beside the app snapshots, with one caption line per remaining difference.
    python3 ios/Packages/UsoolUI/Scripts/generate_g2_fidelity_images.py --whole Frame.dc.html OUT.png
        [--state JSON] [--props JSON] [--scale N]
        The whole frame at its own $preview size, nothing trimmed (the frame's name is relative to prototype/).
    Needs Google Chrome (CHROME=... overrides the path). Writes docs/fidelity/g2/<Name>.png; work files go to
    build/fidelity-g2/. The app half is the checked-in snapshot named in each function (record it first if it moved).
    Every image is as large as its page: the page reports its own measured size (the row's bounding box,
    rounded up), not the frame's size plus a constant.
"""
import html
import json
import os
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[4]
PROTOTYPE = ROOT / "prototype"
FONTS = ROOT / "ios/Packages/UsoolDesign/Sources/UsoolDesign/Resources/Fonts"
SNAPS = ROOT / "ios/Packages/UsoolUI/Tests/UsoolUIComponentTests/__Snapshots__"
WORK = ROOT / "build/fidelity-g2"
OUT = ROOT / "docs/fidelity/g2"
CHROME = os.environ.get("CHROME", "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome")
SCALE = 2  # both halves at one device scale; the snapshots are 3x, so each is shown at its point size
e = html.escape

FONT_CSS = f"""
@font-face{{font-family:'Plus Jakarta Sans';src:url('file://{FONTS}/PlusJakartaSans-VariableFont_wght.ttf');font-weight:200 800;font-style:normal}}
@font-face{{font-family:'Plus Jakarta Sans';src:url('file://{FONTS}/PlusJakartaSans-Italic-VariableFont_wght.ttf');font-weight:200 800;font-style:italic}}
@font-face{{font-family:'Amiri';src:url('file://{FONTS}/Amiri-Regular.ttf');font-weight:400}}
@font-face{{font-family:'Amiri';src:url('file://{FONTS}/Amiri-Bold.ttf');font-weight:700}}
"""

# The frame runtime: the parts of the design tool's runtime the frames use. `sc-if value`, `sc-for list as`,
# `{{ path }}` in text and attributes, style objects (React style: camelCase, numbers are px except the unitless ones).
# Anything else stops the run: a path with nothing at the end of it, an expression that is not a path, an sc- tag that
# is not sc-if or sc-for, an sc-for whose list is not an array.
RUNTIME_JS = r"""
class DCLogic { constructor(props) { this.props = props; this.state = {}; } setState() {} }
// React's unitless properties: a number is px for every other property.
const UNITLESS = new Set(['animationIterationCount', 'aspectRatio', 'borderImageOutset', 'borderImageSlice',
  'borderImageWidth', 'boxFlex', 'boxFlexGroup', 'boxOrdinalGroup', 'columnCount', 'columns', 'flex', 'flexGrow',
  'flexPositive', 'flexShrink', 'flexNegative', 'flexOrder', 'gridArea', 'gridRow', 'gridRowEnd', 'gridRowSpan',
  'gridRowStart', 'gridColumn', 'gridColumnEnd', 'gridColumnSpan', 'gridColumnStart', 'fontWeight', 'lineClamp',
  'lineHeight', 'opacity', 'order', 'orphans', 'scale', 'tabSize', 'widows', 'zIndex', 'zoom', 'fillOpacity',
  'floodOpacity', 'stopOpacity', 'strokeDasharray', 'strokeDashoffset', 'strokeMiterlimit', 'strokeOpacity',
  'strokeWidth']);
const PATH = /^[A-Za-z_$][\w$]*(\.[A-Za-z_$][\w$]*)*$/;
const fail = (message) => { throw new Error(message); };
const lookup = (path, scope) => {
  const text = path.trim();
  if (text === 'true') return true;
  if (text === 'false') return false;
  if (!PATH.test(text)) fail('unsupported binding syntax: {{ ' + text + ' }}');
  let found = scope;
  for (const key of text.split('.')) {
    if (found === null || found === undefined || (typeof found !== 'object' && typeof found !== 'function') || !(key in found))
      fail('unresolved binding: {{ ' + text + ' }} (nothing named ' + key + ')');
    found = found[key];
  }
  return found;
};
const css = (o) => Object.entries(o).map(([k, v]) => k.replace(/[A-Z]/g, (m) => '-' + m.toLowerCase()) + ':' +
  (typeof v === 'number' && !UNITLESS.has(k) ? v + 'px' : v)).join(';');
const whole = (s) => { const m = /^\{\{\s*([^}]*?)\s*\}\}$/.exec(s.trim()); return m ? m[1] : null; };
const value = (s, scope) => { const p = whole(s); return p === null ? s : lookup(p, scope); };
const BIND = /\{\{([^}]*)\}\}/g;
function fill(text, scope) {
  const out = text.replace(BIND, (_, p) => { const v = lookup(p, scope); return v == null ? '' : String(v); });
  if (out.includes('{{') || out.includes('}}')) fail('unsupported binding syntax in: ' + text);
  return out;
}
function expand(node, scope) {
  for (const child of Array.from(node.childNodes)) {
    if (child.nodeType === 3) {
      if (child.textContent.includes('{{') || child.textContent.includes('}}')) child.textContent = fill(child.textContent, scope);
      continue;
    }
    if (child.nodeType !== 1) continue;
    const tag = child.tagName.toLowerCase();
    if (tag.startsWith('sc-') && tag !== 'sc-if' && tag !== 'sc-for') fail('unsupported template construct: <' + tag + '>');
    if (tag === 'sc-if') {
      if (value(child.getAttribute('value'), scope)) { expand(child, scope); while (child.firstChild) node.insertBefore(child.firstChild, child); }
      child.remove(); continue;
    }
    if (tag === 'sc-for') {
      const list = value(child.getAttribute('list'), scope);
      if (!Array.isArray(list)) fail('sc-for list is not an array: ' + child.getAttribute('list'));
      for (const item of list) {
        const inner = Object.create(scope); inner[child.getAttribute('as')] = item;
        const copy = child.cloneNode(true); expand(copy, inner);
        while (copy.firstChild) node.insertBefore(copy.firstChild, child);
      }
      child.remove(); continue;
    }
    for (const a of Array.from(child.attributes)) {
      if (a.name.startsWith('hint-')) { child.removeAttribute(a.name); continue; }
      if (!a.value.includes('{{') && !a.value.includes('}}')) continue;
      const v = whole(a.value) !== null ? value(a.value, scope) : fill(a.value, scope);
      if (typeof v === 'function') { child.removeAttribute(a.name); continue; }  // a handler: nothing to run in a still
      if (v && typeof v === 'object') child.setAttribute(a.name, css(v)); else child.setAttribute(a.name, v == null ? '' : String(v));
    }
    expand(child, scope);
  }
}
function render(templateHtml, scriptText, props, state) {
  const holder = document.createElement('div'); holder.innerHTML = templateHtml;
  const Component = new Function('DCLogic', scriptText + '; return Component;')(DCLogic);
  const c = new Component(props); Object.assign(c.state, state);
  expand(holder, c.renderVals());
  return holder.firstElementChild;
}
"""


def frame_parts(frame):
    """The frame's template (helmet removed), its style blocks (the helmet's included), its script text and its
    data-props, exactly as the file has them. A frame this reader cannot read stops the run."""
    text = (PROTOTYPE / frame).read_text(encoding="utf-8")
    inner = re.search(r"<x-dc>(.*?)</x-dc>", text, re.S)
    script = re.search(r"<script type=\"text/x-dc\" data-dc-script([^>]*)>(.*?)</script>", text, re.S)
    if not inner or not script:
        sys.exit(f"{frame}: no <x-dc> template or no frame script")
    template = inner.group(1)
    styles = "\n".join(re.findall(r"<style[^>]*>(.*?)</style>", template, re.S))
    template = re.sub(r"<helmet>.*?</helmet>", "", template, flags=re.S)
    attrs = re.search(r"data-props='([^']*)'", script.group(1))
    props = json.loads(html.unescape(attrs.group(1))) if attrs else {}
    if "width" not in (props.get("$preview") or {}):
        sys.exit(f"{frame}: data-props has no $preview width")
    return template, styles, script.group(2), props


def run_chrome(args, attempts=3):
    """Chrome's stdout. Headless Chrome now and then exits non-zero when the machine is busy: it is run again."""
    for attempt in range(attempts):
        result = subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars",
                                 "--allow-file-access-from-files", *args], capture_output=True, text=True)
        if result.returncode == 0:
            return result.stdout
    sys.exit(f"Chrome failed {attempts} times (exit {result.returncode}): {result.stderr[-300:]}")


def frame_region(name, frame, state, select_js=None, props=None):
    """Runs the frame's own component in `state`, then `select_js` (a function body of `root` that trims the expanded
    frame and returns a note or ""); with no `select_js` the whole frame stays as the frame has it. Returns
    (html of the root, the note, the frame's $preview width, its styles). Any unresolved binding stops the run."""
    template, styles, script, frame_props = frame_parts(frame)
    frame_props = {**frame_props, **(props or {})}
    trim = ("const note = (function(root){" + select_js + "})(root) || '';"
            "root.style.height = 'auto'; root.style.overflow = 'visible';") if select_js else "const note = '';"
    page = ("<!doctype html><meta charset='utf-8'><body><pre id='out'></pre><script>" + RUNTIME_JS
            + "let result; try { const root = render(" + json.dumps(template) + ", " + json.dumps(script) + ", "
            + json.dumps(frame_props) + ", " + json.dumps(state) + ");"
            + "document.body.appendChild(root);" + trim
            + "result = {html: root.outerHTML, note: note}; } catch (error) { result = {error: String(error)}; }"
            + "document.getElementById('out').textContent = JSON.stringify(result);</script>")
    WORK.mkdir(parents=True, exist_ok=True)
    path = WORK / f"{name}.region.html"
    path.write_text(page, encoding="utf-8")
    dom = run_chrome(["--virtual-time-budget=3000", "--dump-dom", f"file://{path}"])
    raw = re.search(r"<pre id=\"out\">(.*?)</pre>", dom, re.S)
    if not raw:
        sys.exit(f"{frame}: the page did not run")
    data = json.loads(html.unescape(raw.group(1)))
    if "error" in data:
        sys.exit(f"{frame}: {data['error']}")
    return data["html"], data["note"], frame_props["$preview"]["width"], styles


def png_points(path):
    out = subprocess.run(["sips", "-g", "pixelWidth", "-g", "pixelHeight", str(path)], capture_output=True, text=True).stdout
    return (int(re.search(r"pixelWidth: (\d+)", out).group(1)) // 3, int(re.search(r"pixelHeight: (\d+)", out).group(1)) // 3)


def screenshot(path, png, scale):
    """Screenshot of the page at `path`, the picture as large as the page measured itself (its title is "WxH")."""
    scale = int(scale)
    dom = run_chrome([f"--force-device-scale-factor={scale}", "--virtual-time-budget=3000", "--dump-dom",
                      f"file://{path}"])  # measured at the scale it is drawn at: text metrics differ by scale
    size = re.search(r"<title>(\d+)x(\d+)</title>", dom)
    if not size:
        sys.exit(f"{path}: the page did not report its size")
    png.parent.mkdir(parents=True, exist_ok=True)
    run_chrome([f"--force-device-scale-factor={scale}", f"--window-size={size.group(1)},{size.group(2)}",
                "--virtual-time-budget=4000", f"--screenshot={png}", f"file://{path}"])
    return png


def build(name, region, frame_label, snap_path, app_label, more=(), notes=(), heading=None):
    """The frame half and the app half(s) side by side. The image is as large as the page, as the page measures itself.
    `more` is further (snapshot path, label) pairs beside the first; `notes` are the differences, one line each, under
    the pictures; `heading` is a line above them (the width of each half belongs in its label)."""
    frame_html, _, left_w, styles = region
    apps = [(snap_path, app_label), *more]
    halves = ""
    for path_, label in apps:
        sw, sh = png_points(path_)
        halves += (f"<div><p class='lab'>{e(label)}</p>"
                   f"<img src='file://{path_}' width='{sw}' height='{sh}' style='display:block'></div>")
    head = f"<p class='head'>{e(heading)}</p>" if heading else ""
    list_ = "<ul class='notes'>" + "".join(f"<li>{e(n)}</li>" for n in notes) + "</ul>" if notes else ""
    page = ("<!doctype html><meta charset='utf-8'><style>" + FONT_CSS + styles
            + "html,body{margin:0;background:#fff}"
            ".lab{font:600 12px 'Plus Jakarta Sans',sans-serif;margin:0 0 8px 0;color:#000}"
            ".head{font:700 14px 'Plus Jakarta Sans',sans-serif;margin:0 0 10px 0;color:#000}"
            ".notes{font:500 12px/1.5 'Plus Jakarta Sans',sans-serif;margin:16px 0 0 0;padding:0 0 0 18px;color:#000;max-width:1500px}"
            ".row{display:flex;gap:28px;align-items:flex-start}"
            ".page{padding:16px;background:#fff;width:max-content}</style>"
            f"<div class='page'>{head}<div class='row'><div style='width:{left_w}px'><p class='lab'>{e(frame_label)}</p>"
            f"<div id='frame' style='width:{left_w}px'>{frame_html}</div></div>{halves}</div>{list_}</div>"
            "<script>const page = document.querySelector('.page'); document.fonts.ready.then(() => { const box = page.getBoundingClientRect(); document.title = Math.ceil(box.width) + 'x' + Math.ceil(box.height); });</script>")
    path = WORK / f"{name}.html"
    path.write_text(page, encoding="utf-8")
    return screenshot(path, OUT / f"{name}.png", SCALE)


def whole_frame(frame, out, state, props, scale):
    """The whole frame as the frame draws it, at its own $preview width, nothing trimmed."""
    markup, _, width, styles = frame_region(Path(frame).stem, frame, state, None, props)
    page = ("<!doctype html><meta charset='utf-8'><style>" + FONT_CSS + styles + "html,body{margin:0}</style>"
            f"<div id='frame' style='width:{width}px'>{markup}</div>"
            "<script>const f = document.getElementById('frame'); document.fonts.ready.then(() => { const box = f.getBoundingClientRect(); document.title = Math.ceil(box.width) + 'x' + Math.ceil(box.height); });</script>")
    path = WORK / f"{Path(frame).stem}.whole.html"
    path.write_text(page, encoding="utf-8")
    return screenshot(path, Path(out), scale)


def snap(test, file):
    return SNAPS / test / f"{file}.png"


# Each `select` trims the expanded frame to what the component draws. `keep(root, node)` empties the frame root and puts
# `node` in it, so the frame's own page background, font and colour still apply; the root's padding becomes `pad`.
KEEP = ("const keep = (root, node, pad) => { root.replaceChildren(node); root.style.padding = pad; root.style.minHeight = '0'; };")

APP_NOTE = "App (default snapshot, 402 pt)"


def answer_option():
    # Frame: Quiz.dc.html, first question answered with its second option. The frame has no separate disabled look:
    # the other options keep the base style, so the fourth row is the first option again.
    select = KEEP + """
      const group = root.querySelector('button').parentElement;
      group.appendChild(group.querySelector('button').cloneNode(true));
      keep(root, group, '22px'); return '';"""
    region = frame_region("AnswerOption", "Quiz.dc.html", {"i": 0, "picked": 1}, select)
    return build("AnswerOption", region,
                 "Prototype (Quiz.dc.html, run by the frame's own script: options as drawn after choosing the second answer, "
                 "then the unchosen base style again as the disabled look; bundled fonts)",
                 snap("AnswerOptionTests", "answeroption_states_default"), APP_NOTE)


def quiz_question():
    select = KEEP + """
      const block = root.querySelector('h1').parentElement.parentElement;
      block.lastElementChild.remove();
      keep(root, block, '22px'); return '';"""
    region = frame_region("QuizQuestion", "Quiz.dc.html", {"i": 0, "picked": 1}, select)
    return build("QuizQuestion", region,
                 "Prototype (Quiz.dc.html, run by the frame's own script: question 1 answered wrong; the screen's own "
                 "Next button removed; bundled fonts)",
                 snap("QuizQuestionTests", "quizquestion_wrong_default"), APP_NOTE)


def result_card():
    # Only the score is set (state.score); the frame's message and button are literal text in its template.
    select = KEEP + """
      const seal = root.querySelector('svg[width="72"]');
      const block = seal.parentElement; block.style.flex = 'none';
      keep(root, block, '22px'); return '';"""
    region = frame_region("ResultCard", "Quiz.dc.html", {"i": 99, "score": 1}, select)
    return build("ResultCard", region,
                 "Prototype (Quiz.dc.html result block, score set to 1; the message and the button are the frame's own words; "
                 "bundled fonts)",
                 snap("ResultCardTests", "resultcard_one_right_default"), APP_NOTE)


def school_filter():
    select = KEEP + """
      keep(root, root.querySelector('[role="group"]'), '20px'); return '';"""
    region = frame_region("SchoolFilter", "SchoolsCompare.dc.html", {"pick": "Shafiʿi"}, select)
    return build("SchoolFilter", region,
                 "Prototype (SchoolsCompare.dc.html, run by the frame's own script; Shafiʿi chosen; bundled fonts)",
                 snap("SchoolFilterTests", "schoolfilter_shafii_default"), APP_NOTE)


SEGMENTED_FILTER_NOTES = [
    "Track radius: the frame draws 14 pt; the app uses UsoolRadius.l (16 pt), the nearest token.",
    "Segment radius: the frame draws 11 pt; the app uses UsoolRadius.m (12 pt), the nearest token, so the two curves "
    "stay concentric (the 16 pt track less the 4 pt padding).",
    "Everything else is the frame's value: track #ECEAE3 and 52 pt tall, 4 pt padding and gap (UsoolSpace.scale[2]), "
    "44 pt segments, 13.5 pt text, white and green 700 bold when chosen, #4A4A4A semibold when not.",
    "The app adds what a still frame cannot show: the 0.82 pressed fade, the focus ring, the selected trait with "
    "\"n of m\" for VoiceOver, and the stacked layout at accessibility text sizes.",
]


def segmented_filter():
    # Path.dc.html, the lesson filter with "Essentials first" chosen (state.filter 'ess'): the frame's own group.
    select = KEEP + """
      keep(root, root.querySelector('[role="group"]'), '0 20px'); return '';"""
    region = frame_region("SegmentedFilter", "Path.dc.html", {"filter": "ess"}, select)
    return build("SegmentedFilter", region,
                 "Prototype (Path.dc.html at its own 390 pt width, run by the frame's own script; Essentials first "
                 "chosen; bundled fonts)",
                 snap("SegmentedFilterTests", "segmentedfilter_two_essentials_default"), APP_NOTE,
                 notes=SEGMENTED_FILTER_NOTES)


def lesson_row():
    # Stage 3 of Path.dc.html. Its rows: done, done + Essential, now + Essential, next + Essential, and a next row with no
    # tag further down. The frame has no "now" row without the tag, so two rows are the frame's own row with its
    # Essential tag removed (the row's last span).
    select = KEEP + """
      const list = root.querySelectorAll('section')[2].querySelector('ol');
      const rows = Array.from(list.children);
      const bare = (li) => { const c = li.cloneNode(true); const a = c.firstElementChild; a.lastElementChild.remove(); return c; };
      const six = [rows[0], rows[1], bare(rows[2]), rows[2], bare(rows[3]), rows[3]];
      list.replaceChildren(...six);
      keep(root, list, '8px'); return '';"""
    region = frame_region("LessonRow", "Path.dc.html", {}, select)
    return build("LessonRow", region,
                 "Prototype (Path.dc.html stage 3 rows, run by the frame's own script: done, done + Essential, now, now + "
                 "Essential, next, next + Essential; the third and fifth rows are the frame's own rows with the Essential tag removed; "
                 "bundled fonts)",
                 snap("LessonRowTests", "lessonrow_states_default"), APP_NOTE)


def stage_accordion():
    select = KEEP + """
      const section = root.querySelectorAll('section')[2];
      const rows = Array.from(section.querySelector('ol').children);
      rows.slice(4).forEach((li) => li.remove());
      keep(root, section, '20px'); return rows.length;"""
    region = frame_region("StageAccordion", "Path.dc.html", {}, select)
    total = region[1]
    return build("StageAccordion", region,
                 f"Prototype (Path.dc.html stage 3 card, run by the frame's own script; 4 of {total} rows; bundled fonts)",
                 snap("StageAccordionTests", "stageaccordion_partial_default"), f"App (default snapshot, 402 pt; 4 of {total} rows)")


def heart_state_card():
    # Heart.dc.html, the second "four moments" card ("When you slip", Repentance): the frame's own section, with its
    # kicker, title, explanation and duaa panel. The app half is the second state, selected and expanded.
    select = KEEP + """
      keep(root, root.querySelectorAll('section')[1], '20px'); return '';"""
    region = frame_region("HeartStateCard", "Heart.dc.html", {}, select)
    return build("HeartStateCard", region,
                 "Prototype (Heart.dc.html, run by the frame's own script: the second state card, 350 pt wide; bundled fonts)",
                 snap("HeartStateCardTests", "heartstate_second_expanded_default"),
                 "App (default snapshot, 402 pt, selected and expanded)")

# The tour images (G2-16, G2-52, G2-60, G2-64): the frame is shown WHOLE (what `--whole` draws: no select, nothing
# trimmed, at its own $preview width) beside the app's default snapshots, and every difference is a line under them.


# One line per difference left after the match, as the docs/11 rows list them. Words come from the frame and the
# generated samples; nothing here is lesson text.
WELCOME_NOTES = [
    "Not in the shell: the frame's wordmark row (logo and Usool) and the Bismillah block with its gloss. The Welcome "
    "screen draws them (owner G3-03).",
    "The frame is one scrolling page with every question; the app shows one step per screen with a Back button under "
    "Continue (PRD 9 #2), so steps 2 and 3 are the frame's lower sections. The frame's last button is step 3's "
    "Continue; Continue and Back words on steps 1 and 2 are samples (no approved key).",
    "Intention callout (step 3): the frame draws a green callout with a sun icon and a bold lead sentence; the app "
    "snapshot's callout is the screen's content stand-in, plain text without the icon (owner G3-03).",
    "\"What's this?\" (step 2): the frame sets it to the right of the school question; the app snapshot stacks it "
    "under the question, as the screen composes it (owner G3-03).",
    "Back keeps UsoolButton's secondary look (green 14/700 on white, 44 pt; the frame has no Back): H-39 (ai), open. "
    "Title and paragraph gaps are scale 5 and 10 (frame 10 and 22).",
    "Step 3's text area and its privacy line come from PRD 6.1 step 3, not from the frame (the frame has neither).",
    "Widths: frame half 390 pt, each app half 402 pt, both drawn at 2x.",
]
OVERLAY_NOTES = [
    "Back and Next position: the frame pins them to the bottom of the screen, above the tab bar; the app puts them "
    "under the tips, and the whole stop grows downward and scrolls.",
    "Header: the frame's logo and Usool wordmark before \"Quick tour\" are not drawn (owner G3-04, the tour screen); "
    "header, Skip, Back and Next words are samples (no approved key).",
    "\"52\" against 49: the frame's text says 52 lessons, the app shows the real count from the content pack "
    "(PRD 9 #5).",
    "Buttons: Back and Next keep UsoolButton's variants (Back green 14/700 outlined, 44 pt, as wide as its words; "
    "Next 16/700, 56 pt) where the frame has black 15/700 Back at 104 pt and 52 pt Next: H-39 (ai), open.",
    "The frame's tab preview card (a Path sample) is a slot the caller fills; it is empty in this snapshot. Title 24 "
    "is titleL 26; tips #3A3A3A are Text.secondary #4A4A4A.",
    "The tour strip uses SF Symbol tab icons, as UsoolTabBar does (the frame draws its own SVG icons).",
    "Widths: frame half 390 pt, app half 402 pt, both drawn at 2x.",
]
START_LIST_NOTES = [
    "Row 2: the frame binds \"How to pray, step by step\", the app shows the lesson's own title \"How to pray\"; "
    "which one the tour shows is Josh's to choose (H-40 (q)).",
    "The app half is the component alone: the frame's header (wordmark, owner G3-04), segments, white card around "
    "the list, \"All set\" title, tips, Back and Go to Today buttons (H-39 (ai)) and tab bar belong to TourOverlay.",
    "Badge 28 pt (frame 26; 24 and 28 are equally near on the scale), row at least 44 pt (frame 48 as drawn), the "
    "chevron is the frame's path.",
    "Widths: frame half 390 pt, app half 402 pt, both drawn at 2x.",
]


def welcome_step():
    region = frame_region("WelcomeStep", "Main.dc.html", {}, None)
    tests = "WelcomeStepTests"
    return build(
        "WelcomeStep", region, "Frame Main.dc.html (390 pt, one scrolling page, as drawn)",
        snap(tests, "welcomestep_one_default"), "App welcomestep_one_default (402 pt, step 1)",
        more=[(snap(tests, "welcomestep_two_default"), "App welcomestep_two_default (402 pt, step 2, with Back)"),
              (snap(tests, "welcomestep_three_default"), "App welcomestep_three_default (402 pt, step 3, with Back)")],
        heading="WelcomeStep: the frame whole (left, 390 pt) and the app's three steps (402 pt each)",
        notes=WELCOME_NOTES)


def tour_overlay():
    region = frame_region("TourOverlay", "TourBody.dc.html", {"step": 2}, None, {"start": "new"})
    return build(
        "TourOverlay", region, "Frame TourBody.dc.html (390 pt, new-Muslim profile, stop 3 of 8, as drawn)",
        snap("TourOverlayTests", "touroverlay_stop3_default"), "App touroverlay_stop3_default (402 pt, Path stop)",
        heading="TourOverlay: the frame whole (left, 390 pt) and the app snapshot (right, 402 pt)",
        notes=OVERLAY_NOTES)


def tour_start_list():
    region = frame_region("TourStartList", "TourBody.dc.html", {"step": 7}, None, {"start": "new"})
    return build(
        "TourStartList", region, "Frame TourBody.dc.html (390 pt, new-Muslim profile, finish stop, as drawn)",
        snap("TourStartListTests", "tourstartlist_new_default"),
        "App tourstartlist_new_default (402 pt, the list alone)",
        heading="TourStartList: the frame whole (left, 390 pt) and the app snapshot (right, 402 pt)",
        notes=START_LIST_NOTES)


FUNCS = {"AnswerOption": answer_option, "SchoolFilter": school_filter, "SegmentedFilter": segmented_filter,
         "QuizQuestion": quiz_question,
         "ResultCard": result_card, "LessonRow": lesson_row, "StageAccordion": stage_accordion,
         "HeartStateCard": heart_state_card, "WelcomeStep": welcome_step, "TourOverlay": tour_overlay,
         "TourStartList": tour_start_list}


def main(args):
    if args[:1] == ["--whole"]:
        options = {"--state": "{}", "--props": "{}", "--scale": "2"}
        rest, positional = args[1:], []
        while rest:
            if rest[0] in options:
                options[rest[0]] = rest[1]
                rest = rest[2:]
            else:
                positional.append(rest.pop(0))
        if len(positional) != 2:
            sys.exit("usage: --whole Frame.dc.html OUT.png [--state JSON] [--props JSON] [--scale N]")
        print(whole_frame(positional[0], positional[1], json.loads(options["--state"]), json.loads(options["--props"]),
                          options["--scale"]))
        return
    for n in args or list(FUNCS):
        print(FUNCS[n]())


if __name__ == "__main__":
    main(sys.argv[1:])
