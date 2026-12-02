import pytest

from extract_prototype.jslit import JSParseError, Ref, const, literal, returned_literals


def test_objects_arrays_and_scalars() -> None:
    src = "{ a: 1, 'b': \"two\", c: [true, false, null, 2.5,], d: { e: -3 }, }"
    assert literal(src) == {"a": 1, "b": "two", "c": [True, False, None, 2.5], "d": {"e": -3}}


def test_escapes_are_decoded() -> None:
    assert literal(r"'God’s law'") == "God’s law"
    assert literal(r"'it\'s'") == "it's"
    assert literal(r'"a\"b"') == 'a"b'
    assert literal(r"'\u{1F600}'") == "\U0001f600"


def test_comments_are_skipped() -> None:
    assert literal("[1, // one\n /* two */ 2]") == [1, 2]


def test_member_expressions_become_refs() -> None:
    assert literal("{ k: P.introKicker }") == {"k": Ref("P.introKicker")}


def test_arabic_strings_are_untouched() -> None:
    arabic = "ٱلْحَمْدُ لِلَّهِ"
    assert literal(f"['{arabic}']")[0].encode() == arabic.encode()


@pytest.mark.parametrize("bad", ["{ a: 1 ", "[1 2]", "'open", "{ ...x }", "{ a.b: 1 }", "#", "[1] x", "{a:1 b:2}"])
def test_errors(bad: str) -> None:
    with pytest.raises(JSParseError):
        literal(bad)


def test_const_and_missing_const() -> None:
    src = "const X = [1, 2];\nconst Y = { a: 'b' };"
    assert const(src, "Y") == {"a": "b"}
    with pytest.raises(JSParseError):
        const(src, "Z")


def test_returned_literals_only_takes_top_level_literals() -> None:
    src = (
        "renderVals() { const q = 1; return { dims: [{ a: 1 }], f: (x) => ({ inner: [1] }), "
        "s: 'x, y', o: { k: 2 }, m: X.map((r) => r) }; }"
    )
    assert returned_literals(src) == {"dims": [{"a": 1}], "o": {"k": 2}}
    assert returned_literals("no render") == {}
