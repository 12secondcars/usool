from pathlib import Path

import pytest

from extract_prototype.dom import load, parse
from extract_prototype.plaintext import lines, normalise, to_text

PROTOTYPE = Path(__file__).resolve().parents[3] / "prototype"


def frame(body: str, script: str = "renderVals() { return {}; }") -> str:
    return (
        "<!doctype html><html><head><title>T</title><script src='x.js'></script></head><body><x-dc>"
        "<helmet><style>body{}</style></helmet>"
        f"{body}</x-dc><script type='text/x-dc' data-dc-script>class C {{ {script} }}</script></body></html>"
    )


def test_title_first_then_block_lines() -> None:
    f = parse(frame("<div><h1>Head</h1><p>One <em>two</em> three</p><span>a</span><span>b</span></div>"))
    assert lines(f) == ["T", "Head", "One two three", "a", "b"]


def test_svg_script_and_style_are_dropped() -> None:
    f = parse(frame("<div><svg><text>no</text></svg><p>yes</p></div>"))
    assert lines(f) == ["T", "yes"]


def test_ascii_whitespace_collapses_but_other_characters_stay() -> None:
    assert normalise("  a \n\t b  ") == "a b"
    assert normalise("a b") == "a b"


def test_arabic_is_kept_byte_for_byte() -> None:
    arabic = "أَشْهَدُ أَنْ لَا إِلَٰهَ إِلَّا ٱللَّهُ ۝"
    f = parse(frame(f'<p lang="ar">{arabic}</p>'))
    assert lines(f)[1].encode("utf-8") == arabic.encode("utf-8")


def test_entities_are_decoded() -> None:
    f = parse(frame("<p>Fish &amp; chips &#8217;</p>"))
    assert lines(f)[1] == "Fish & chips ’"


def test_literal_loops_are_expanded_and_computed_ones_kept() -> None:
    body = (
        '<sc-for list="{{ dims }}" as="d"><div><span>{{ d.name }}</span> <span>· {{ d.part }}</span></div></sc-for>'
        '<sc-for list="{{ rows }}" as="r"><p>{{ r.x }}</p></sc-for>'
    )
    script = "renderVals() { return { dims: [{ name: 'Islam', part: 'the body' }], rows: X.map((r) => r) }; }"
    assert lines(parse(frame(body, script))) == ["T", "Islam", "· the body", "{{ r.x }}"]


def test_links_and_spans_inside_running_text_stay_on_the_line() -> None:
    f = parse(frame('<li>Face the Kaʿbah (<a href="Q.html">find it</a>) <span>now</span></li>'))
    assert lines(f) == ["T", "Face the Kaʿbah (find it) now"]


def test_br_breaks_a_line() -> None:
    assert lines(parse(frame("<p>a<br>b</p>"))) == ["T", "a", "b"]


@pytest.mark.parametrize("name", ["Belief1", "Lesson", "Times"])
def test_real_frames_render(name: str) -> None:
    text = to_text(load(PROTOTYPE / f"{name}.dc.html"))
    assert text.endswith("\n")
    assert "<" not in text.replace("<=", "")


def test_lesson_frame_dims_come_from_the_script() -> None:
    ls = lines(load(PROTOTYPE / "Lesson.dc.html"))
    assert "Islam · the body" in ls
    assert not any("{{" in line for line in ls)
