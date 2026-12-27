#!/usr/bin/env python3
"""Renders a prototype frame (prototype/*.dc.html) as it is drawn, with the frame's own bindings.

The frames are templates (`{{ value }}`, <sc-for>, <sc-if>) driven by a script in the same file whose `renderVals()`
returns every bound value. The canvas runtime (support.js) is not in the repository, so this stands in for it with a
page of its own: a stub `DCLogic`, the frame's script run unchanged, and a small expander for the three template
constructs. Nothing in the frame is retyped: every word, colour and number on the page comes from the frame's own
template and script. The bundled fonts replace the Google Fonts link through @font-face.

    render_frame.py FRAME.dc.html OUT.png --props '{"start":"new"}' --state '{"step":2}' [--scale 2] [--height N]

The frame's own width and height (its `$preview` size) are used unless --height is given.
"""
import argparse
import json
import re
import subprocess
import sys
import tempfile
from pathlib import Path

CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
ROOT = next(p for p in Path(__file__).resolve().parents if (p / "CLAUDE.md").exists())
FONTS = ROOT / "ios/Packages/UsoolDesign/Sources/UsoolDesign/Resources/Fonts"

SHIM = r"""
class DCLogic {
  constructor(props) { this.props = props || {}; }
  setState(next) { Object.assign(this.state, next); }
}
"""

EXPAND = r"""
function lookup(path, scope) {
  const parts = path.trim().split('.');
  let value = scope[parts[0]];
  for (let i = 1; i < parts.length; i++) value = value == null ? value : value[parts[i]];
  return value;
}
function whole(text, scope) {
  const m = text.match(/^\s*\{\{\s*([\w.]+)\s*\}\}\s*$/);
  if (!m) return undefined;
  if (m[1] === 'true') return true;
  if (m[1] === 'false') return false;
  return lookup(m[1], scope);
}
function fill(text, scope) {
  return text.replace(/\{\{\s*([\w.]+)\s*\}\}/g, (_, path) => String(lookup(path, scope)));
}
function expand(node, scope, parent) {
  if (node.nodeType === 3) { parent.appendChild(document.createTextNode(fill(node.textContent, scope))); return; }
  if (node.nodeType !== 1) return;
  const tag = node.localName;
  if (tag === 'sc-for') {
    const list = whole(node.getAttribute('list'), scope) || [];
    const name = node.getAttribute('as');
    for (const item of list) {
      const inner = Object.assign({}, scope, { [name]: item });
      node.childNodes.forEach((child) => expand(child, inner, parent));
    }
    return;
  }
  if (tag === 'sc-if') {
    if (whole(node.getAttribute('value'), scope)) node.childNodes.forEach((child) => expand(child, scope, parent));
    return;
  }
  const el = document.createElementNS(node.namespaceURI, tag);
  for (const attr of node.attributes) {
    if (attr.name.startsWith('hint-')) continue;
    if (attr.value.indexOf('{{') < 0) { el.setAttribute(attr.name, attr.value); continue; }
    const bound = whole(attr.value, scope);
    if (bound !== undefined && typeof bound === 'object') {
      for (const key of Object.keys(bound)) el.style[key] = bound[key];
    } else if (typeof bound === 'function') {
      // event handlers: nothing to run in a still picture
    } else if (bound !== undefined) {
      el.setAttribute(attr.name, String(bound));
    } else {
      el.setAttribute(attr.name, fill(attr.value, scope));
    }
  }
  node.childNodes.forEach((child) => expand(child, scope, el));
  parent.appendChild(el);
}
"""


def split_frame(text: str) -> tuple[str, str, str, dict]:
    template = text[text.index("<x-dc>") + len("<x-dc>"): text.index("</x-dc>")]
    style = "".join(re.findall(r"<style>(.*?)</style>", template, flags=re.S))
    template = re.sub(r"<helmet>.*?</helmet>", "", template, flags=re.S)
    script_match = re.search(r"<script type=\"text/x-dc\" data-dc-script data-props='([^']*)'>(.*?)</script>", text, re.S)
    assert script_match, "no frame script"
    return template, style, script_match.group(2), json.loads(script_match.group(1))


def fontface() -> str:
    def url(name: str) -> str:
        return (FONTS / name).as_uri()

    return (
        f"@font-face{{font-family:'Plus Jakarta Sans';src:url('{url('PlusJakartaSans-VariableFont_wght.ttf')}');"
        "font-weight:200 800;font-style:normal}"
        f"@font-face{{font-family:'Plus Jakarta Sans';src:url('{url('PlusJakartaSans-Italic-VariableFont_wght.ttf')}');"
        "font-weight:200 800;font-style:italic}"
        f"@font-face{{font-family:'Amiri';src:url('{url('Amiri-Regular.ttf')}');font-weight:400}}"
        f"@font-face{{font-family:'Amiri';src:url('{url('Amiri-Bold.ttf')}');font-weight:700}}"
    )


def page(frame: Path, props: dict, state: dict) -> tuple[str, dict]:
    template, style, script, meta = split_frame(frame.read_text(encoding="utf-8"))
    html = f"""<!doctype html><html><head><meta charset="utf-8"><style>{fontface()}{style}</style>
<script>{SHIM}</script><script>{script}</script></head><body>
<template id="frame">{template}</template>
<script>{EXPAND}
const component = new Component({json.dumps(props)});
Object.assign(component.state, {json.dumps(state)});
const values = component.renderVals();
const host = document.createElement('div');
document.body.appendChild(host);
document.getElementById('frame').content.childNodes.forEach((child) => expand(child, values, host));
</script></body></html>"""
    return html, meta


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("frame")
    parser.add_argument("out")
    parser.add_argument("--props", default="{}")
    parser.add_argument("--state", default="{}")
    parser.add_argument("--scale", type=float, default=2)
    parser.add_argument("--height", type=int)
    parser.add_argument("--keep-html")
    args = parser.parse_args()
    html, meta = page(Path(args.frame), json.loads(args.props), json.loads(args.state))
    preview = meta.get("$preview", {"width": 390, "height": 844})
    with tempfile.TemporaryDirectory() as tmp:
        target = Path(tmp) / "frame.html"
        target.write_text(html, encoding="utf-8")
        if args.keep_html:
            Path(args.keep_html).write_text(html, encoding="utf-8")
        result = subprocess.run(
            [CHROME, "--headless=new", "--hide-scrollbars", "--allow-file-access-from-files",
             f"--force-device-scale-factor={args.scale}",
             f"--window-size={preview['width']},{args.height or preview['height']}",
             f"--screenshot={args.out}", target.as_uri()],
            capture_output=True, text=True,
        )
    if result.returncode != 0 or not Path(args.out).exists():
        sys.exit(result.stderr)


if __name__ == "__main__":
    main()
