"""A small DOM for the prototype's dc.html frames, built on the stdlib HTML parser.

Text is kept exactly as decoded from the file (UTF-8 plus HTML character references). Nothing is
normalised here, so Arabic stays byte for byte what the prototype contains.
"""

from __future__ import annotations

from dataclasses import dataclass, field
from html.parser import HTMLParser
from pathlib import Path

VOID = frozenset({"area", "base", "br", "col", "embed", "hr", "img", "input", "link", "meta", "source", "track", "wbr"})
SKIPPED = frozenset({"script", "style", "svg", "helmet", "head"})
INLINE = frozenset({"em", "strong", "b", "i", "u", "small", "sup", "sub", "abbr", "code", "mark", "cite", "q"})


@dataclass
class Node:
    tag: str
    attrs: dict[str, str] = field(default_factory=dict)
    children: list[Node | str] = field(default_factory=list)
    parent: Node | None = field(default=None, repr=False)

    @property
    def style(self) -> dict[str, str]:
        out: dict[str, str] = {}
        for decl in self.attrs.get("style", "").split(";"):
            if ":" in decl:
                key, _, value = decl.partition(":")
                out[key.strip().lower()] = value.strip()
        return out

    def elements(self) -> list[Node]:
        return [c for c in self.children if isinstance(c, Node)]

    def iter(self) -> list[Node]:
        out: list[Node] = [self]
        for child in self.elements():
            out.extend(child.iter())
        return out

    def text(self) -> str:
        """Concatenated raw text of this subtree (no separators added)."""
        parts: list[str] = []
        for child in self.children:
            parts.append(child if isinstance(child, str) else child.text())
        return "".join(parts)


class _Builder(HTMLParser):
    def __init__(self) -> None:
        super().__init__(convert_charrefs=True)
        self.root = Node("#document")
        self.stack: list[Node] = [self.root]
        self.skip_depth = 0
        self.skip_tag: str | None = None
        self.title_parts: list[str] = []
        self.in_title = False

    def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        if tag == "title":
            self.in_title = True
            return
        if self.skip_depth:
            if tag == self.skip_tag:
                self.skip_depth += 1
            return
        if tag in SKIPPED:
            self.skip_tag = tag
            self.skip_depth = 1
            return
        node = Node(tag, {k: (v or "") for k, v in attrs}, parent=self.stack[-1])
        self.stack[-1].children.append(node)
        if tag not in VOID:
            self.stack.append(node)

    def handle_startendtag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        if self.skip_depth or tag in SKIPPED:
            return
        node = Node(tag, {k: (v or "") for k, v in attrs}, parent=self.stack[-1])
        self.stack[-1].children.append(node)

    def handle_endtag(self, tag: str) -> None:
        if tag == "title":
            self.in_title = False
            return
        if self.skip_depth:
            if tag == self.skip_tag:
                self.skip_depth -= 1
            return
        if tag in VOID:
            return
        for i in range(len(self.stack) - 1, 0, -1):
            if self.stack[i].tag == tag:
                del self.stack[i:]
                return

    def handle_data(self, data: str) -> None:
        if self.in_title:
            self.title_parts.append(data)
            return
        if self.skip_depth:
            return
        self.stack[-1].children.append(data)


@dataclass
class Frame:
    name: str
    title: str
    root: Node
    source: str


def parse(source: str, name: str = "") -> Frame:
    builder = _Builder()
    builder.feed(source)
    builder.close()
    return Frame(name=name, title="".join(builder.title_parts).strip(), root=builder.root, source=source)


def load(path: Path) -> Frame:
    return parse(path.read_text(encoding="utf-8"), path.name.removesuffix(".dc.html"))


def runs_inline(node: Node) -> bool:
    """True when the node sits inside running text: an inline formatting tag, or a link/span whose parent
    also holds text of its own (so it is part of a sentence, not a separate box in a flex layout)."""
    if node.tag in INLINE:
        return True
    if node.tag not in ("a", "span") or node.style.get("display") == "block" or node.parent is None:
        return False
    return any(isinstance(c, str) and c.strip() for c in node.parent.children)


def body(frame: Frame) -> Node:
    """The frame's first <x-dc> element (the rendered screen)."""
    for node in frame.root.iter():
        if node.tag == "x-dc":
            return node
    return frame.root
