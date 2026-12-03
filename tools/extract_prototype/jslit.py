"""Read JavaScript object and array literals out of a frame's component script.

Supports what the prototype scripts use: objects (quoted or bare keys), arrays, single/double-quoted strings
with escapes (including \\uXXXX), numbers, true/false/null, trailing commas, comments, and bare member
expressions such as ``P.introKicker``, which come back as ``Ref`` values instead of being evaluated.
String contents are returned exactly as written apart from escape decoding.
"""

from __future__ import annotations

import re
from dataclasses import dataclass
from typing import Any

from .dom import Frame


class JSParseError(ValueError):
    pass


@dataclass(frozen=True)
class Ref:
    """An unevaluated identifier or member expression, e.g. ``P.introKicker``."""

    path: str


_IDENT = re.compile(r"[A-Za-z_$][A-Za-z0-9_$]*(?:\.[A-Za-z_$][A-Za-z0-9_$]*)*")
_NUMBER = re.compile(r"-?(?:\d+\.?\d*|\.\d+)(?:[eE][+-]?\d+)?")
_ESCAPES = {"n": "\n", "t": "\t", "r": "\r", "b": "\b", "f": "\f", "v": "\v", "0": "\0"}


class _Parser:
    def __init__(self, src: str, pos: int) -> None:
        self.src = src
        self.pos = pos

    def error(self, msg: str) -> JSParseError:
        snippet = self.src[self.pos : self.pos + 40].replace("\n", " ")
        return JSParseError(f"{msg} at offset {self.pos}: {snippet!r}")

    def skip(self) -> None:
        src = self.src
        while self.pos < len(src):
            ch = src[self.pos]
            if ch.isspace():
                self.pos += 1
            elif src.startswith("//", self.pos):
                end = src.find("\n", self.pos)
                self.pos = len(src) if end < 0 else end + 1
            elif src.startswith("/*", self.pos):
                end = src.find("*/", self.pos)
                if end < 0:
                    raise self.error("unterminated comment")
                self.pos = end + 2
            else:
                return

    def peek(self) -> str:
        self.skip()
        if self.pos >= len(self.src):
            raise self.error("unexpected end of input")
        return self.src[self.pos]

    def expect(self, ch: str) -> None:
        if self.peek() != ch:
            raise self.error(f"expected {ch!r}")
        self.pos += 1

    def value(self) -> Any:
        ch = self.peek()
        if ch == "{":
            return self.obj()
        if ch == "[":
            return self.arr()
        if ch in "'\"":
            return self.string()
        number = _NUMBER.match(self.src, self.pos)
        if number:
            self.pos = number.end()
            text = number.group()
            return float(text) if any(c in text for c in ".eE") else int(text)
        ident = _IDENT.match(self.src, self.pos)
        if ident:
            self.pos = ident.end()
            word = ident.group()
            if word in ("true", "false"):
                return word == "true"
            if word == "null":
                return None
            return Ref(word)
        raise self.error("unsupported value")

    def string(self) -> str:
        quote = self.src[self.pos]
        self.pos += 1
        out: list[str] = []
        src = self.src
        while True:
            if self.pos >= len(src):
                raise self.error("unterminated string")
            ch = src[self.pos]
            if ch == quote:
                self.pos += 1
                return "".join(out)
            if ch == "\\":
                nxt = src[self.pos + 1]
                if nxt == "u":
                    if src[self.pos + 2] == "{":
                        end = src.index("}", self.pos)
                        out.append(chr(int(src[self.pos + 3 : end], 16)))
                        self.pos = end + 1
                    else:
                        out.append(chr(int(src[self.pos + 2 : self.pos + 6], 16)))
                        self.pos += 6
                    continue
                out.append(_ESCAPES.get(nxt, nxt))
                self.pos += 2
                continue
            if ch == "\n":
                raise self.error("newline in string")
            out.append(ch)
            self.pos += 1

    def key(self) -> str:
        ch = self.peek()
        if ch in "'\"":
            return self.string()
        ident = _IDENT.match(self.src, self.pos)
        number = re.compile(r"\d+").match(self.src, self.pos)
        match = ident or number
        if not match or "." in match.group():
            raise self.error("bad object key")
        self.pos = match.end()
        return match.group()

    def obj(self) -> dict[str, Any]:
        self.expect("{")
        out: dict[str, Any] = {}
        while self.peek() != "}":
            if self.src.startswith("...", self.pos):
                raise self.error("spread is not a literal")
            k = self.key()
            self.expect(":")
            out[k] = self.value()
            if self.peek() == ",":
                self.pos += 1
            elif self.peek() != "}":
                raise self.error("expected ',' or '}'")
        self.pos += 1
        return out

    def arr(self) -> list[Any]:
        self.expect("[")
        out: list[Any] = []
        while self.peek() != "]":
            out.append(self.value())
            if self.peek() == ",":
                self.pos += 1
            elif self.peek() != "]":
                raise self.error("expected ',' or ']'")
        self.pos += 1
        return out


def parse_literal(src: str, pos: int = 0) -> tuple[Any, int]:
    """Parse one literal starting at ``pos``; return the value and the offset just after it."""
    parser = _Parser(src, pos)
    value = parser.value()
    return value, parser.pos


def literal(text: str) -> Any:
    value, end = parse_literal(text)
    rest = _Parser(text, end)
    rest.skip()
    if rest.pos != len(text):
        raise JSParseError(f"trailing input at offset {rest.pos}")
    return value


def script(frame: Frame) -> str:
    """The frame's component script (the ``data-dc-script`` block), or an empty string."""
    match = re.search(r"<script[^>]*data-dc-script[^>]*>(.*?)</script>", frame.source, re.S)
    return match.group(1) if match else ""


def const(src: str, name: str) -> Any:
    """Value of ``const NAME = <literal>`` in a script."""
    match = re.search(rf"\b(?:const|let|var)\s+{re.escape(name)}\s*=\s*", src)
    if not match:
        raise JSParseError(f"no const {name}")
    value, _ = parse_literal(src, match.end())
    return value


def returned_literals(src: str) -> dict[str, Any]:
    """Keys of renderVals()'s returned object whose values are plain literals (arrays or objects)."""
    match = re.search(r"renderVals\s*\(\s*\)\s*\{", src)
    if not match:
        return {}
    ret = src.rfind("return {", match.end())
    if ret < 0:
        return {}
    out: dict[str, Any] = {}
    pos = ret + len("return {")
    while pos < len(src):
        parser = _Parser(src, pos)
        if parser.peek() == "}":
            break
        key = _IDENT.match(src, parser.pos)
        if not key:
            break
        parser.pos = key.end()
        if parser.peek() == ":":
            parser.pos += 1
            start = parser.pos
            if parser.peek() in "[{":
                try:
                    value, end = parse_literal(src, start)
                    if _Parser(src, end).peek() in ",}":
                        out[key.group()] = value
                except JSParseError:
                    pass
        pos = _skip_expression(src, parser.pos)
        if pos < len(src) and src[pos] == ",":
            pos += 1
    return out


def _skip_expression(src: str, pos: int) -> int:
    """Offset of the next top-level ',' or '}' after ``pos`` (brackets and strings skipped)."""
    depth = 0
    while pos < len(src):
        ch = src[pos]
        if ch in "'\"`":
            end = pos + 1
            while end < len(src) and src[end] != ch:
                end += 2 if src[end] == "\\" else 1
            pos = end + 1
            continue
        if ch in "([{":
            depth += 1
        elif ch in ")]}":
            if depth == 0:
                return pos
            depth -= 1
        elif ch == "," and depth == 0:
            return pos
        pos += 1
    return pos
