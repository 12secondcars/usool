"""Map a lesson frame's DOM to a lesson (front matter + blocks), in document order.

Known structures map to their block types (ARCHITECTURE §6.2). Anything the mapper can only approximate is
written down in ``notes`` for tools/extract_prototype/report.md. Text is copied, never rewritten: the only
transformations are whitespace collapsing and turning <em>/<strong> into *italic*/**bold**.
"""

from __future__ import annotations

import re
from dataclasses import dataclass, field
from typing import Any

from build_content.framemap import MINUTES_WITHOUT_FRAME_VALUE, TEMPLATES, route

from .dom import Frame, Node, body, runs_inline
from .jslit import returned_literals, script
from .plaintext import PLACEHOLDER, node_lines, normalise

SCHOOL_NAMES = {"Hanafi": "hanafi", "Maliki": "maliki", "Shafiʿi": "shafii", "Hanbali": "hanbali"}
_KICKER = re.compile(r"^Stage (\d) · (.+?) · Lesson (\d+)(?: of (\d+))?$")
_META = re.compile(r"^(\d+) min read( · Essential)?$")
_COUNTER = re.compile(r"^\d+ / \d+$")
_STEP_LABEL = re.compile(r"^Step (\d+) of \d+ · (\w+)$")
_QURAN_REF = re.compile(r"\((Quran [0-9][0-9:–\-, ]*)\)")
_CHAPTER = re.compile(r"^Chapter (\d+) · ")
_FOLLOWS_MALIKI = re.compile(
    r"(?:This page|The \w+ above|These steps|The prayer guide and the Qunut above) follows? the Maliki school"
)
POSTURES = {"Standing": "standing", "Bowing": "bowing", "Prostration": "prostration", "Sitting": "sitting"}
TAGS = {"Essential": "essential", "Recommended": "recommended"}
PRIMARY = "#007A00"


@dataclass
class Header:
    stage: int
    stage_label: str
    order: int
    count: int | None
    title: str
    minutes: int | None
    essential: bool


@dataclass
class Imam:
    school: str
    school_name: str
    ar: str
    name: str
    dates: str
    text: str


@dataclass
class Extraction:
    lesson_id: str
    frame: str
    header: Header | None = None
    intro: str | None = None
    blocks: list[dict[str, Any]] = field(default_factory=list)
    key_points: list[str] | None = None
    chips: list[str] = field(default_factory=list)
    reflect: str | None = None
    next_label: str | None = None
    next_href: str | None = None
    check_in: bool = False
    imams: list[Imam] = field(default_factory=list)
    removed: list[tuple[list[str], str, str]] = field(default_factory=list)  # (lines, reason, decision)
    relocated: list[tuple[list[str], str]] = field(default_factory=list)  # (lines, reason)
    moved: list[tuple[list[str], str]] = field(default_factory=list)  # (lines, reason): same text, new place
    replaced: list[tuple[list[str], list[str], str]] = field(default_factory=list)  # (prototype, content, reason)
    notes: list[str] = field(default_factory=list)
    scope: dict[str, Any] = field(default_factory=dict)

    def add(self, block: dict[str, Any]) -> None:
        if self.next_label is not None:  # a primary button with content after it is a link, not the Next button
            self.blocks.append({"type": "link", "label": self.next_label, "to": route(self.next_href or "")})
            self.next_label = self.next_href = None
            self.check_in = False
        last = self.blocks[-1] if self.blocks else None
        if block["type"] == "steps" and last and last["type"] == "steps" and "title" not in block:
            last["steps"].extend(block["steps"])
            return
        if block["type"] == "imams" and last and last["type"] == "imams":
            return
        self.blocks.append(block)

    def note(self, where: Node | None, message: str) -> None:
        snippet = " | ".join(node_lines(where))[:90] if where is not None else ""
        self.notes.append(f"{self.lesson_id} ({self.frame}): {message}" + (f": “{snippet}”" if snippet else ""))


# --- text helpers ---------------------------------------------------------------------------------------


def _is_block_span(node: Node) -> bool:
    return node.style.get("display") == "block"


def inline(node: Node) -> str:
    """Text of a node with <em>/<strong> as *x*/**x**; block-level children start a new line."""

    def walk(n: Node) -> str:
        out = ""
        for child in n.children:
            if isinstance(child, str):
                out += child
                continue
            inner = walk(child)
            if child.tag in ("em", "i"):
                out += _wrap(inner, "*")
            elif child.tag in ("strong", "b"):
                out += _wrap(inner, "**")
            elif child.tag == "br":
                out += "\n"
            elif runs_inline(child):
                out += inner
            else:
                out += "\n" + inner + "\n"
        return out

    lines = [normalise(line) for line in walk(node).split("\n")]
    return "\n".join(line for line in lines if line)


def _wrap(inner: str, marker: str) -> str:
    stripped = inner.strip()
    if not stripped:
        return inner
    lead = inner[: len(inner) - len(inner.lstrip())]
    trail = inner[len(inner.rstrip()) :]
    return f"{lead}{marker}{stripped}{marker}{trail}"


def lines_of(node: Node) -> list[str]:
    return node_lines(node)


def first_line(node: Node) -> str:
    found = node_lines(node)
    return found[0] if found else ""


def has_ar(node: Node) -> bool:
    return any(n.attrs.get("lang") == "ar" for n in node.iter())


def text_elements(node: Node) -> list[Node]:
    """Element children that carry text."""
    return [c for c in node.elements() if node_lines(c)]


def _bg(node: Node) -> str:
    return node.style.get("background", "").upper()


# --- the mapper -------------------------------------------------------------------------------------------


def content_column(frame: Frame) -> Node:
    cur = body(frame)
    while len(cur.elements()) == 1:
        cur = cur.elements()[0]
    if len(cur.elements()) <= 3:
        cur = max(cur.elements(), key=lambda e: len(e.elements()))
    return cur


def extract(frame: Frame, lesson_id: str) -> Extraction:
    ex = Extraction(lesson_id=lesson_id, frame=frame.name, scope=returned_literals(script(frame)))
    for element in content_column(frame).elements():
        if node_lines(element) or element.tag == "sc-for":
            _top(ex, element)
    return ex


def _top(ex: Extraction, el: Node) -> None:  # noqa: C901 (one dispatch table, read top to bottom)
    lines = lines_of(el)
    first = lines[0] if lines else ""
    if ex.header is None and any(_KICKER.match(line) for line in lines):
        _header(ex, el, lines)
        return
    if el.tag == "div" and _COUNTER.match(lines[-1] if lines else "") and len(lines) == 1:
        return  # top bar: back button and "n / m"
    if el.tag == "sc-for" or (len(el.elements()) == 1 and el.elements()[0].tag == "sc-for"):
        _template_loop(ex, el if el.tag == "sc-for" else el.elements()[0])
        return
    if el.tag in ("h1", "h2", "h3"):
        ex.add({"type": "heading", "level": int(el.tag[1]), "text": inline(el)})
        return
    kids = text_elements(el)
    if el.tag == "div" and len(kids) == 2 and kids[0].tag == "span" and kids[1].tag in ("h2", "h1"):
        ex.add({"type": "heading", "level": int(kids[1].tag[1]), "text": inline(kids[1]), "kicker": inline(kids[0])})
        return
    if el.tag == "div" and len(kids) == 2 and kids[0].tag == "h2" and kids[1].tag == "p":
        ex.add({"type": "heading", "level": 2, "text": inline(kids[0])})
        _paragraph(ex, kids[1])
        return
    if el.tag == "p" and not has_ar(el):
        if _bg(el):
            ex.add({"type": "callout", "tone": "note", "text": inline(el)})
        else:
            _paragraph(ex, el)
        return
    if el.tag == "blockquote":
        _quote(ex, el)
        return
    if first == "Key points":
        ex.key_points = [inline(li) for li in el.iter() if li.tag == "li"]
        return
    if first == "Words from this lesson":
        ex.chips = lines[1:]
        return
    if first == "Reflect" and len(lines) == 2:
        ex.reflect = inline([c for c in el.elements() if c.tag == "p"][0])
        return
    if el.tag == "a":
        _link(ex, el, lines)
        return
    if first == "The four schools":
        _schools(ex, el)
        return
    if el.tag == "section" and _step_card(ex, el, lines):
        return
    if el.tag == "section" and first in SCHOOL_NAMES and has_ar(el):
        _imam(ex, el, lines)
        return
    if el.tag == "section" and _CHAPTER.match(first):
        _surah(ex, el)
        return
    if _bg(el) == "#000000" and ex.lesson_id == "3.9":
        _nisab(ex, el)
        return
    if any(n.tag == "input" for n in el.iter()):
        ex.add({"type": "zakatCalculator"})
        ex.relocated.append((node_lines(el), "Zakah calculator labels are app UI; its results are computed"))
        return
    before = len(ex.blocks)
    _card(ex, el)
    added = [b["type"] for b in ex.blocks[before:]]
    if len(added) != 1 or added[0] in ("callout", "paragraph", "heading"):
        ex.note(el, f"card mapped to {', '.join(added) or 'nothing'}; check the grouping")


def _nisab(ex: Extraction, el: Node) -> None:
    """The nisab card: live figures (relocated to the Toronto fixture) and one sentence of lesson text."""
    kids = text_elements(el)
    ex.add({"type": "nisab"})
    live = [line for k in kids[:-1] for line in node_lines(k)]
    ex.relocated.append((live, "Live nisab figures (islamicapi.com), kept in content/fixtures/toronto-2026-11-29.yaml"))
    ex.add({"type": "paragraph", "text": inline(kids[-1])})


def _header(ex: Extraction, el: Node, lines: list[str]) -> None:
    for i, line in enumerate(lines):
        match = _KICKER.match(line)
        if match:
            title = lines[i + 1]
            meta = _META.match(lines[i + 2]) if i + 2 < len(lines) else None
            ex.header = Header(
                stage=int(match.group(1)),
                stage_label=match.group(2),
                order=int(match.group(3)),
                count=int(match.group(4)) if match.group(4) else None,
                title=title,
                minutes=int(meta.group(1)) if meta else None,
                essential=bool(meta and meta.group(2)),
            )
            return


def _paragraph(ex: Extraction, el: Node) -> None:
    text = inline(el)
    if ex.header and not ex.blocks and ex.intro is None and TEMPLATES.get(ex.lesson_id) in (None, "schools"):
        ex.intro = text
    else:
        ex.add({"type": "paragraph", "text": text})
    for a in el.iter():
        if a.tag == "a" and a is not el:
            ex.note(a, f"inline link to {route(a.attrs.get('href', ''))} kept as text only")


def _quote(ex: Extraction, el: Node) -> None:
    kids = text_elements(el)
    if len(kids) >= 2:
        ex.add({"type": "quote", "text": "\n".join(inline(k) for k in kids[:-1]), "ref": inline(kids[-1])})
    else:
        ex.add({"type": "quote", "text": inline(el), "ref": ""})
        ex.note(el, "quote has no reference line")


def _link(ex: Extraction, el: Node, lines: list[str]) -> None:
    href = el.attrs.get("href", "")
    label = inline(el)
    if lines[0].startswith("Previous: "):
        return  # navigation chrome, derived from the stage order
    if _bg(el) == PRIMARY:
        ex.next_label, ex.next_href = label, href
        ex.check_in = href == "Quiz.dc.html"
        return
    if label == "Ask a teacher":
        ex.removed.append((lines, "H-15: lesson 3.13's 'Ask a teacher' button is dropped; its prose stays", "H-15"))
        return
    if _bg(el) == "#F6F2E8":
        ex.add({"type": "callout", "tone": "aid", "text": label})
        ex.note(el, f"learning-aid callout linked to {route(href)}; the link is not kept")
        return
    if len(lines) > 2:
        _card(ex, el)
        return
    if ex.key_points is not None:
        ex.moved.append((lines, "A link placed after the key points is shown with the lesson's blocks"))
    ex.add({"type": "link", "label": label, "to": route(href)})


def _template_loop(ex: Extraction, el: Node) -> None:
    match = PLACEHOLDER.fullmatch(el.attrs.get("list", "").strip())
    items = ex.scope.get(match.group(1)) if match else None
    if not isinstance(items, list):
        ex.relocated.append((lines_of(el), "computed at run time by the prototype script"))
        return
    terms = [{"term": i["name"], "ar": i["ar"], "gloss": i["part"], "text": i["desc"]} for i in items]
    ex.add({"type": "terms", "items": terms})
    ex.note(el, "card list read from the frame script's literal data")


# --- schools, steps, imams, surahs ------------------------------------------------------------------------


def _schools(ex: Extraction, el: Node) -> None:
    title: str | None = None
    for child in text_elements(el):
        lines = lines_of(child)
        if lines[0] == "The four schools":
            title = " ".join(lines[1:]) or None
            continue
        if child.tag == "div" and any(_chips(row) for row in child.elements()):
            kids = text_elements(child)
            topic = inline(kids[0])
            rows = []
            for row in kids[1:]:
                schools = _chips(row)
                if not schools:
                    ex.note(row, "row without school chips in a four-schools card")
                    continue
                text_nodes = [k for k in text_elements(row) if not _chips(k) or k.tag == "p"]
                rows.append({"schools": schools, "text": "\n".join(inline(k) for k in text_nodes)})
            block: dict[str, Any] = {"type": "schoolDiff", "topic": topic, "rows": rows}
            if title:
                block["title"] = title
                title = None
            ex.add(block)
            continue
        if child.tag == "a":
            ex.add({"type": "link", "label": inline(child), "to": route(child.attrs.get("href", ""))})
            continue
        if child.tag == "p":
            if title:
                ex.add({"type": "heading", "level": 3, "text": title, "kicker": "The four schools"})
                title = None
            ex.add({"type": "paragraph", "text": inline(child)})
            continue
        _card(ex, child)
    if title:
        ex.add({"type": "heading", "level": 3, "text": title, "kicker": "The four schools"})


def _chips(node: Node) -> list[str]:
    """School ids if this node is (or directly wraps) a row of school chips."""
    candidates = [node, *node.elements()]
    for cand in candidates:
        kids = cand.elements()
        if kids and all(k.tag == "span" and inline(k) in SCHOOL_NAMES for k in kids):
            return [SCHOOL_NAMES[inline(k)] for k in kids]
        if cand is node and cand.tag == "span" and inline(cand) in SCHOOL_NAMES and not kids:
            return []
    return []


def _step_card(ex: Extraction, el: Node, lines: list[str]) -> bool:
    label = _STEP_LABEL.match(lines[0])
    if label:
        _prayer_step(ex, el, label)
        return True
    if not lines[0].isdigit():
        return False
    head, *rest = text_elements(el)
    head_lines = lines_of(head)
    step: dict[str, Any] = {"n": int(lines[0])}
    if len(head_lines) >= 2 and head.tag == "div":  # wudu card: n, title, count, tag
        step["title"] = head_lines[1]
        if len(head_lines) > 2:
            step["count"] = head_lines[2]
        if len(head_lines) > 3 and head_lines[3] in TAGS:
            step["tag"] = TAGS[head_lines[3]]
        step["body"] = "\n".join(inline(r) for r in rest)
    else:  # numbered card: n, then a span with title and body
        parts = text_elements(rest[0]) if rest else []
        if len(parts) < 2:
            return False
        step["title"] = inline(parts[0])
        step["body"] = "\n".join(inline(p) for p in parts[1:])
    ex.add({"type": "steps", "steps": [step]})
    return True


def _prayer_step(ex: Extraction, el: Node, label: re.Match[str]) -> None:
    kids = text_elements(el)
    head = lines_of(kids[0])
    step: dict[str, Any] = {"n": int(label.group(1)), "title": head[1], "label": head[0], "body": ""}
    posture = POSTURES.get(label.group(2))
    if posture:
        step["posture"] = posture
    phrases: list[dict[str, Any]] = []
    notes: list[str] = []
    for kid in kids[1:]:
        if has_ar(kid):
            phrases.extend(_phrases(ex, kid))
        elif kid.tag == "p" and not _bg(kid) and not phrases and not step["body"]:
            step["body"] = inline(kid)
        else:
            notes.append(inline(kid))
    if phrases:
        step["phrase"] = phrases[0]
        if len(phrases) > 1:
            step["phrases"] = phrases[1:]
    if notes:
        step["note"] = notes[0]
        if len(notes) > 1:
            step["notes"] = notes[1:]
    ex.add({"type": "steps", "steps": [step]})


def _imam(ex: Extraction, el: Node, lines: list[str]) -> None:
    kids = text_elements(el)
    head = lines_of(kids[0])
    rest = [inline(k) for k in kids[1:]]
    if len(head) != 2 or len(rest) < 3:
        ex.note(el, "imam card with an unexpected shape")
    ex.imams.append(
        Imam(
            school=SCHOOL_NAMES[head[0]],
            school_name=head[0],
            ar=head[1],
            name=rest[0],
            dates=rest[1],
            text="\n".join(rest[2:]),
        )
    )
    ex.add({"type": "imams"})


def _surah(ex: Extraction, el: Node) -> None:
    kids = text_elements(el)
    head = lines_of(kids[0])
    chapter = _CHAPTER.match(head[0])
    assert chapter
    intro = [inline(k) for k in kids[1:] if not has_ar(k)]
    for box in [k for k in kids if has_ar(k)]:
        for phrase in _phrases(ex, box):
            block: dict[str, Any] = {
                "type": "quran",
                "ref": f"Quran {chapter.group(1)}",
                "ar": phrase["ar"],
                "translit": phrase["translit"] or None,
                "en": phrase["en"],
                "title": head[0],
                "subtitle": head[1] if len(head) > 1 else None,
            }
            if intro:
                block["intro"] = "\n".join(intro)
            ex.add({k: v for k, v in block.items() if v is not None})
    ex.note(el, f"surah card mapped to a quran block (ref Quran {chapter.group(1)}, whole surah, from its title)")


# --- generic cards ----------------------------------------------------------------------------------------


def _phrases(ex: Extraction, box: Node) -> list[dict[str, Any]]:
    """Arabic + transliteration + English groups inside a box, in order."""
    out: list[dict[str, Any]] = []
    flat = _flatten_phrase_parts(box)
    current: dict[str, Any] | None = None
    for node in flat:
        if node.attrs.get("lang") == "ar":
            current = {"ar": "\n".join(lines_of(node)), "translit": "", "en": ""}
            out.append(current)
            continue
        if current is None:
            ex.note(node, "text before the Arabic in a phrase box")
            continue
        text = _joined(node)
        if not current["translit"] and _is_translit(node) and not current["en"]:
            current["translit"] = text
        elif not current["en"]:
            current["en"] = text
        else:
            current["en"] += "\n" + text
    return out


def _flatten_phrase_parts(box: Node) -> list[Node]:
    parts: list[Node] = []
    for kid in text_elements(box):
        if kid.attrs.get("lang") == "ar" or kid.tag == "p" or not text_elements(kid) or _all_block_spans(kid):
            parts.append(kid)
        else:
            parts.extend(_flatten_phrase_parts(kid))
    return parts


def _all_block_spans(node: Node) -> bool:
    kids = node.elements()
    return bool(kids) and all(k.tag == "span" and _is_block_span(k) for k in kids)


def _joined(node: Node) -> str:
    return inline(node)


def _is_translit(node: Node) -> bool:
    style = node.style
    return style.get("font-style") == "italic" or style.get("color", "").upper() == "#003D00"


def _card(ex: Extraction, el: Node, title: str | None = None) -> None:  # noqa: C901
    """Decompose a card into blocks, keeping its text in order."""
    if el.tag in ("ul", "ol"):
        _list(ex, el, title)
        return
    if el.tag == "table":
        _table(ex, el, title, None)
        return
    if has_ar(el) and _is_phrase_box(el):
        for phrase in _phrases(ex, el):
            _emit_phrase(ex, phrase, title)
            title = None
        return
    kids = text_elements(el)
    if not kids:
        if title:
            ex.add({"type": "heading", "level": 3, "text": title})
        ex.add({"type": "paragraph", "text": inline(el)})
        return
    if _leaf(el) and not has_ar(el) and _chip_row(el):
        chips: dict[str, Any] = {"type": "list", "style": "bullet", "items": [inline(k) for k in el.elements()]}
        if title:
            chips["title"] = title
        ex.add(chips)
        return
    if _leaf(el) and not has_ar(el):
        if title:
            ex.add({"type": "heading", "level": 3, "text": title})
        ex.add(
            {"type": "callout", "tone": "note", "text": inline(el)}
            if _bg(el)
            else {"type": "paragraph", "text": inline(el)}
        )
        return
    if not has_ar(el) and all(k.tag in ("p", "span", "strong") and _leaf(k) for k in kids):
        if title:
            callout_title: str | None = title
            body_nodes = kids
        else:
            callout_title = inline(kids[0]) if len(kids) > 1 and kids[0].tag == "span" else None
            body_nodes = kids[1:] if callout_title else kids
        if _bg(el) or el.tag in ("section", "div"):
            if len(body_nodes) >= 3 and all(k.tag == "span" for k in body_nodes):
                block: dict[str, Any] = {"type": "list", "style": "bullet", "items": [inline(k) for k in body_nodes]}
                if callout_title:
                    block["title"] = callout_title
                ex.add(block)
                return
            text = "\n".join(inline(k) for k in body_nodes)
            callout: dict[str, Any] = {"type": "callout", "tone": "note", "text": text}
            if callout_title:
                callout["title"] = callout_title
            ex.add(callout)
            return
    pending = title
    i = 0
    while i < len(kids):
        kid = kids[i]
        nxt = kids[i + 1] if i + 1 < len(kids) else None
        lines = lines_of(kid)
        if kid.tag == "span" and not text_elements(kid) and nxt is not None and len(lines) == 1 and pending is None:
            pending = inline(kid)
            if nxt.tag in ("div", "section") and _chip_row(nxt):
                ex.add({"type": "recipients", "title": pending, "items": lines_of(nxt)})
                pending = None
                i += 2
                continue
            i += 1
            continue
        if kid.tag in ("ul", "ol"):
            _list(ex, kid, pending)
            pending = None
        elif kid.tag == "table":
            note = inline(nxt) if nxt is not None and nxt.tag == "p" else None
            _table(ex, kid, pending, note)
            pending = None
            if note is not None:
                i += 1
        elif has_ar(kid):
            if kid.attrs.get("lang") == "ar":
                group = [k for k in kids[i:]]
                for phrase in _phrases(ex, _Wrapper(group)):
                    _emit_phrase(ex, phrase, pending)
                    pending = None
                return
            for phrase in _phrases(ex, kid):
                _emit_phrase(ex, phrase, pending)
                pending = None
        elif kid.tag == "span" and ex.blocks and ex.blocks[-1]["type"] == "phrase" and "source" not in ex.blocks[-1]:
            ex.blocks[-1]["source"] = inline(kid)
        elif kid.tag in ("p", "span", "strong", "label"):
            if pending:
                ex.add({"type": "heading", "level": 3, "text": pending})
                pending = None
            ex.add({"type": "paragraph", "text": inline(kid)})
        elif kid.tag == "a":
            _link(ex, kid, lines)
        else:
            _card(ex, kid, pending)
            pending = None
        i += 1
    if pending:
        ex.add({"type": "heading", "level": 3, "text": pending})


_BLOCK_TAGS = frozenset({"p", "div", "section", "ul", "ol", "li", "table", "h1", "h2", "h3", "blockquote"})


def _leaf(node: Node) -> bool:
    """Only text and inline formatting inside (no nested blocks or block spans)."""
    return not any(n.tag in _BLOCK_TAGS or _is_block_span(n) for n in node.iter()[1:])


class _Wrapper(Node):
    def __init__(self, kids: list[Node]) -> None:
        super().__init__("div", {}, list(kids))


def _chip_row(node: Node) -> bool:
    """Three or more plain spans side by side with no text of their own around them."""
    kids = node.elements()
    loose_text = any(isinstance(c, str) and c.strip() for c in node.children)
    return len(kids) >= 3 and not loose_text and all(k.tag == "span" and not k.elements() for k in kids)


def _is_phrase_box(el: Node) -> bool:
    """A box whose text is only Arabic + transliteration + English (no labels, lists or prose before it)."""
    kids = text_elements(el)
    return bool(kids) and (kids[0].attrs.get("lang") == "ar" or (len(kids) == 1 and has_ar(kids[0])))


def _emit_phrase(ex: Extraction, phrase: dict[str, Any], title: str | None) -> None:
    ref = _QURAN_REF.search(phrase["en"])
    if ref:
        block: dict[str, Any] = {"type": "quran", "ref": ref.group(1), "ar": phrase["ar"], "en": phrase["en"]}
        if phrase["translit"]:
            block["translit"] = phrase["translit"]
    else:
        block = {"type": "phrase", **phrase}
    if title:
        block["title"] = title
    ex.add(block)


def _list(ex: Extraction, el: Node, title: str | None) -> None:
    items = [li for li in el.elements() if li.tag == "li"]
    structured = all(len(text_elements(li)) >= 2 for li in items)
    if structured:
        terms = []
        for li in items:
            kids = text_elements(li)
            term_node = kids[0]
            sub = text_elements(term_node)
            if len(kids) == 1:  # timeline: decorative spans, then one span holding the text
                kids = text_elements(kids[0])
                term_node, sub = kids[0], []
            term: dict[str, Any]
            if sub and term_node.tag == "span":
                own = normalise("".join(c for c in term_node.children if isinstance(c, str)))
                gloss = "\n".join(inline(s) for s in sub)
                term = {"term": own, "gloss": gloss.removeprefix("· ")}
            else:
                term = {"term": inline(term_node)}
            text = "\n".join(inline(k) for k in kids[1:])
            if text:
                term["text"] = text
            terms.append(term)
        block: dict[str, Any] = {"type": "terms", "items": terms}
        if el.tag == "ol":
            block["numbered"] = True
    elif title and el.tag == "ul":
        block = {"type": "checklist", "title": title, "items": [inline(li) for li in items]}
        title = None
    else:
        block = {
            "type": "list",
            "style": "numbered" if el.tag == "ol" else "bullet",
            "items": [inline(li) for li in items],
        }
    if title:
        block["title"] = title
    for a in el.iter():
        if a.tag == "a":
            ex.note(a, f"inline link to {route(a.attrs.get('href', ''))} kept as text only")
    ex.add(block)


def _table(ex: Extraction, el: Node, title: str | None, note: str | None) -> None:
    head = [inline(th) for th in el.iter() if th.tag == "th"]
    rows = [[inline(td) for td in tr.elements() if td.tag == "td"] for tr in el.iter() if tr.tag == "tr"]
    rows = [r for r in rows if r]
    block: dict[str, Any] = {"type": "table", "columns": head, "rows": rows}
    if note:
        block["note"] = note
    if title:
        block["title"] = title
    ex.add(block)


def follows_school(frame_text: str) -> str:
    return "maliki" if _FOLLOWS_MALIKI.search(frame_text) else "all"


def default_minutes(lesson_id: str) -> int | None:
    return MINUTES_WITHOUT_FRAME_VALUE.get(lesson_id)
