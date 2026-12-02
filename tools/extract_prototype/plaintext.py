"""Plain text of a frame, in document order, independent of the block mapping.

Rules:
- the <title> is the first line; <script>, <style>, <svg> and <head> are dropped;
- every tag boundary starts a new line, except inline formatting tags (em, strong, ...) and links or spans
  that sit inside running text (their parent has text of its own);
- runs of ASCII whitespace collapse to one space; blank lines are dropped; nothing else is changed;
- an ``<sc-for list="{{ name }}" as="x">`` loop is expanded with the frame's own data when ``name`` is a plain
  literal returned by the component script; any placeholder that can't be resolved that way is kept as
  written (``{{ p.time }}``), because its value is computed at run time.
"""

from __future__ import annotations

import re
from typing import Any

from .dom import Frame, Node, body, runs_inline
from .jslit import returned_literals, script

_WS = re.compile(r"[ \t\n\r\f\v]+")
PLACEHOLDER = re.compile(r"\{\{\s*([A-Za-z_$][\w$]*(?:\.[\w$]+)*)\s*\}\}")


def normalise(text: str) -> str:
    """Collapse ASCII whitespace runs to one space and trim. Never touches other characters."""
    return _WS.sub(" ", text).strip()


def _resolve(path: str, scope: dict[str, Any]) -> Any:
    head, *rest = path.split(".")
    if head not in scope:
        return None
    value = scope[head]
    for part in rest:
        if not isinstance(value, dict) or part not in value:
            return None
        value = value[part]
    return value


def _substitute(text: str, scope: dict[str, Any]) -> str:
    def repl(match: re.Match[str]) -> str:
        value = _resolve(match.group(1), scope)
        if isinstance(value, bool) or value is None or isinstance(value, (dict, list)):
            return match.group(0)
        return str(value)

    return PLACEHOLDER.sub(repl, text)


def _walk(node: Node, out: list[str], scope: dict[str, Any]) -> None:
    for child in node.children:
        if isinstance(child, str):
            out[-1] += _substitute(child, scope) if scope else child
            continue
        if child.tag == "sc-for":
            items = _loop_items(child, scope)
            if items is not None:
                name = child.attrs.get("as", "item")
                for item in items:
                    out.append("")
                    _walk(child, out, {**scope, name: item})
                    out.append("")
                continue
        inline = runs_inline(child)
        if not inline:
            out.append("")
        if child.tag == "br":
            continue
        _walk(child, out, scope)
        if not inline:
            out.append("")


def _loop_items(node: Node, scope: dict[str, Any]) -> list[Any] | None:
    match = PLACEHOLDER.fullmatch(node.attrs.get("list", "").strip())
    if not match:
        return None
    value = _resolve(match.group(1), scope)
    return value if isinstance(value, list) else None


def _scope(frame: Frame) -> dict[str, Any]:
    try:
        return returned_literals(script(frame))
    except ValueError:
        return {}


def lines(frame: Frame) -> list[str]:
    out: list[str] = [""]
    _walk(body(frame), out, _scope(frame))
    result = [frame.title] if frame.title else []
    result.extend(n for n in (normalise(line) for line in out) if n)
    return result


def node_lines(node: Node, scope: dict[str, Any] | None = None) -> list[str]:
    out: list[str] = [""]
    _walk(node, out, scope or {})
    return [n for n in (normalise(line) for line in out) if n]


def to_text(frame: Frame) -> str:
    return "\n".join(lines(frame)) + "\n"
