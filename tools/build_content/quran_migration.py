"""G0-31: move prototype-typed Quran Arabic out of lesson files and onto snapshot references, by script.

Nothing here types, edits or normalises Arabic. For each ``quran`` block that still carries a typed ``ar`` the
script (1) checks the typed text is the same words as the pinned snapshot, in the prototype's encoding (comparison
form only), (2) finds the word span for a part-verse quote, (3) deletes the ``ar:`` line from the lesson file (adding
``span: words a-b`` where needed), (4) lists the change in the CT-11 allowlist and in a comparison packet for the
content gate, and (5) re-stamps the lesson's pending ReviewRecord. A block it cannot resolve stops the run before
any file is written. It is idempotent: with no typed ``ar`` left it does nothing.
"""

from __future__ import annotations

import difflib
import subprocess
import tempfile
import unicodedata
from dataclasses import dataclass
from pathlib import Path
from typing import Any

import yaml

from . import quran, quran_spans, reviews
from .framemap import LESSON_FRAMES
from .lessonfile import dump_yaml, loads
from .parity import apply_allowlist, lesson_lines
from .schema import AllowlistEntry

PACKET_FILE = Path("docs") / "review-packets" / "quran-snapshot-diff.md"
ALLOWLIST_FILE = Path("content") / "parity-allowlist.yaml"
ALLOWLIST_REASON = "Arabic sourced from the pinned Quran snapshot (CLAUDE.md rule 1, G0-31), block {block}, {ref}"


class MigrationError(ValueError):
    pass


@dataclass(frozen=True)
class BlockChange:
    lesson_id: str
    block_id: str
    ref: str
    prototype_ar: str
    snapshot_ar: str
    span: quran.Span | None

    @property
    def unchanged(self) -> bool:
        return self.prototype_ar == self.snapshot_ar


def _lesson_paths(root: Path) -> list[Path]:
    paths = (root / "content" / "lessons").glob("*.md")
    return sorted(paths, key=lambda p: tuple(int(x) for x in p.stem.split(".")))


def plan(root: Path) -> list[BlockChange]:
    snapshot, problem = quran.load_snapshot(root)
    if snapshot is None:
        raise MigrationError(problem or "no pinned Quran snapshot: content/sources/quran-uthmani.json")
    changes: list[BlockChange] = []
    for path in _lesson_paths(root):
        lesson = loads(path.read_text(encoding="utf-8"))
        for block in lesson["blocks"]:
            if block["type"] != "quran" or not block.get("ar"):
                continue
            where = f"{path.stem} {block['id']}"
            typed = str(block["ar"])
            try:
                ref = quran.parse_ref(block["ref"])
                verses = snapshot.segments(ref)
            except (KeyError, ValueError) as error:
                raise MigrationError(f"{where}: {block['ref']} cannot be read from the snapshot ({error})") from error
            span: quran.Span | None = None
            if len(verses) == 1 and ref.first is not None:
                try:
                    found = quran_spans.locate_unique(typed, verses[0])
                except quran_spans.SpanError as error:
                    raise MigrationError(f"{where}: {block['ref']} {error}") from error
                if found != quran.Span(1, len(verses[0].split(" "))):
                    span = found
            elif quran_spans.comparison_form(typed) != quran_spans.comparison_form(" ".join(verses)):
                raise MigrationError(
                    f"{where}: {block['ref']} typed text is not the snapshot verses in another encoding"
                )
            changes.append(BlockChange(path.stem, block["id"], block["ref"], typed, snapshot.text(ref, span), span))
    return changes


def _rewrite(text: str, by_block: dict[str, BlockChange]) -> str:
    """The lesson file without the typed ``ar`` lines of the blocks in ``by_block``; span line in its place."""
    ids = [b["id"] for b in loads(text)["blocks"] if b["type"] == "quran"]
    lines = text.split("\n")
    out: list[str] = []
    seen = -1
    inside = False
    skipping = False
    for line in lines:
        if line == ":::quran":
            seen += 1
            inside = True
        elif line == ":::" and inside:
            inside = False
        block_id = ids[seen] if inside and 0 <= seen < len(ids) else ""
        if skipping:
            if line[:1] in (" ", "\t"):
                continue
            skipping = False
        if inside and block_id in by_block and line.startswith("ar:"):
            skipping = True
            span = by_block[block_id].span
            if span is not None:
                out.append(f"span: {span}")
            continue
        out.append(line)
    return "\n".join(out)


def _check_rewrite(
    lesson_id: str, new_text: str, snapshot: quran.QuranSnapshot, by_block: dict[str, BlockChange]
) -> None:
    data = loads(new_text)
    quran.fill_quran_blocks(data, snapshot, {})
    for block in data["blocks"]:
        change = by_block.get(block["id"])
        if change and block["ar"] != change.snapshot_ar:
            raise MigrationError(f"{lesson_id} {block['id']}: the rewritten block does not build to the snapshot text")


def _proto_lines(root: Path, lesson_id: str) -> list[str]:
    frame = LESSON_FRAMES.get(lesson_id)
    path = root / "prototype" / "txt" / f"{frame}.txt"
    if frame is None or not path.exists():
        raise MigrationError(f"{lesson_id}: no prototype text to match the allowlist entry against")
    return [line.strip() for line in path.read_text(encoding="utf-8").splitlines()]


def allowlist_entry(change: BlockChange) -> dict[str, Any]:
    return {
        "lessonId": change.lesson_id,
        "kind": "replaced",
        "prototype": [change.prototype_ar],
        "content": [change.snapshot_ar],
        "reason": ALLOWLIST_REASON.format(block=change.block_id, ref=change.ref),
        "reviewRecord": f"content/reviews/{change.lesson_id}.yaml",
    }


def first_difference(prototype: str, snapshot: str) -> str:
    if prototype == snapshot:
        return "identical"
    n = min(len(prototype), len(snapshot))
    i = next((k for k in range(n) if prototype[k] != snapshot[k]), n)

    def describe(text: str) -> str:
        if i >= len(text):
            return "end of string"
        return f"U+{ord(text[i]):04X} {unicodedata.name(text[i], '(unnamed)')}"

    return f"character {i}: prototype {describe(prototype)}, snapshot {describe(snapshot)}"


def _describe(text: str) -> str:
    return " ".join(f"U+{ord(c):04X} {unicodedata.name(c, '(unnamed)')}" for c in text) or "(nothing)"


def all_differences(prototype: str, snapshot: str) -> list[str]:
    """Every position where the two strings differ, one entry each (character index counted in the prototype)."""
    if prototype == snapshot:
        return ["identical"]
    out: list[str] = []
    for tag, i1, i2, j1, j2 in difflib.SequenceMatcher(None, prototype, snapshot, autojunk=False).get_opcodes():
        if tag == "equal":
            continue
        if tag == "replace" and i2 - i1 == j2 - j1:
            out += [
                f"character {i1 + k}: prototype {_describe(prototype[i1 + k])}, snapshot {_describe(snapshot[j1 + k])}"
                for k in range(i2 - i1)
            ]
            continue
        note = {"insert": " (inserted)", "delete": " (deleted)", "replace": ""}[tag]
        where = f"character {i1}" if i2 - i1 <= 1 else f"characters {i1} to {i2 - 1}"
        out.append(f"{where}: prototype {_describe(prototype[i1:i2])}, snapshot {_describe(snapshot[j1:j2])}{note}")
    return out


def diff_packet(changes: list[BlockChange]) -> str:
    rows = []
    for c in changes:
        label = f"{c.lesson_id} {c.block_id}, {c.ref}" + (f" ({c.span})" if c.span else "")
        cells = [label, c.prototype_ar, c.snapshot_ar, "<br>".join(all_differences(c.prototype_ar, c.snapshot_ar))]
        rows.append("| " + " | ".join(cell.replace("\n", " ").replace("|", "\\|") for cell in cells) + " |")
    return "\n".join(
        [
            "# Quran snapshot comparison (G0-31)",
            "",
            "Generated by `python -m build_content quran-snapshot` "
            "(tools/build_content/quran_migration.py). Do not edit.",
            "Prototype: the Arabic typed in the lesson file before this change. Snapshot: what the pack now carries, "
            "copied from content/sources/quran-uthmani.json. The verse separator between whole verses is "
            "`quran.VERSE_SEPARATOR` (U+06DD between spaces).",
            "",
            "| Block | Prototype | Snapshot | Every difference |",
            "| --- | --- | --- | --- |",
            *rows,
            "",
        ]
    )


TYPED_REF = "6e1554f^"  # the commit before G0-31 moved the typed Quran Arabic out of the lesson files


def regenerate_packet(root: Path, ref: str = TYPED_REF) -> Path:
    """Rebuild the comparison packet from the lesson files as they were at ``ref`` (still carrying the typed Arabic)
    and the pinned snapshot. Writes only the packet; no lesson, allowlist or record is touched."""
    with tempfile.TemporaryDirectory() as tmp:
        work = Path(tmp)
        (work / "content" / "lessons").mkdir(parents=True)
        (work / "content" / "sources").mkdir(parents=True)
        for name in ("quran-uthmani.json", "SOURCES.md"):
            (work / "content" / "sources" / name).write_bytes((root / "content" / "sources" / name).read_bytes())
        listing = subprocess.run(
            ["git", "-C", str(root), "ls-tree", "--name-only", ref, "content/lessons/"],
            capture_output=True,
            text=True,
            check=False,
        )
        if listing.returncode != 0:
            raise MigrationError(f"git cannot list content/lessons at {ref}: {listing.stderr.strip()}")
        for name in listing.stdout.split():
            shown = subprocess.run(
                ["git", "-C", str(root), "show", f"{ref}:{name}"],
                capture_output=True,
                check=True,
            )
            (work / name).write_bytes(shown.stdout)
        changes = plan(work)
    path = root / PACKET_FILE
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(diff_packet(changes), encoding="utf-8")
    return path


def _append_allowlist(root: Path, entries: list[dict[str, Any]]) -> None:
    path = root / ALLOWLIST_FILE
    existing = yaml.safe_load(path.read_text(encoding="utf-8"))["entries"]
    have = {(e["lessonId"], tuple(e["prototype"])) for e in existing}
    new = [e for e in entries if (e["lessonId"], tuple(e["prototype"])) not in have]
    if not new:
        return
    text = path.read_text(encoding="utf-8")
    path.write_text(text + ("" if text.endswith("\n") else "\n") + dump_yaml(new), encoding="utf-8")


def apply(root: Path) -> list[BlockChange]:
    """Rewrite lesson files and the allowlist. Returns the changes made (empty when nothing was typed)."""
    changes = plan(root)
    if not changes:
        return []
    snapshot, _ = quran.load_snapshot(root)
    assert snapshot is not None
    proto: dict[str, list[str]] = {}
    for change in changes:
        if not change.unchanged:
            lines = proto.setdefault(change.lesson_id, _proto_lines(root, change.lesson_id))
            if change.prototype_ar not in lines:
                raise MigrationError(f"{change.lesson_id} {change.block_id}: no line of the prototype text equals it")
    new_texts: dict[Path, str] = {}
    for path in _lesson_paths(root):
        by_block = {c.block_id: c for c in changes if c.lesson_id == path.stem}
        if by_block:
            new_text = _rewrite(path.read_text(encoding="utf-8"), by_block)
            _check_rewrite(path.stem, new_text, snapshot, by_block)
            new_texts[path] = new_text
    for path, new_text in new_texts.items():
        path.write_text(new_text, encoding="utf-8")
    _append_allowlist(root, [allowlist_entry(c) for c in changes if not c.unchanged])
    return changes


def run(root: Path) -> list[str]:
    """The whole migration: lessons, allowlist, packet, re-stamped records. Returns the lessons it changed."""
    changes = apply(root)
    if not changes:
        return []
    packet = root / PACKET_FILE
    packet.parent.mkdir(parents=True, exist_ok=True)
    packet.write_text(diff_packet(changes), encoding="utf-8")
    lessons = sorted({c.lesson_id for c in changes}, key=lambda i: tuple(int(x) for x in i.split(".")))
    for lesson_id in lessons:
        mine = [c for c in changes if c.lesson_id == lesson_id]
        listed = "; ".join(
            f"{c.block_id} {c.ref}" + (f" ({c.span})" if c.span else "") + (" (text identical)" if c.unchanged else "")
            for c in mine
        )
        reviews.restamp(
            root,
            lesson_id,
            source_line=(
                "Quran Arabic changed from prototype-typed to snapshot-sourced (G0-31, "
                f"content/sources/quran-uthmani.json): {listed}"
            ),
            note=(
                "Quran Arabic of the listed block(s) is now copied from the pinned snapshot at build time; "
                f"see {PACKET_FILE.as_posix()}."
            ),
        )
    return lessons


CHECK_IN_BUTTON = "Check your understanding"
BUTTON_REASON = (
    "Primary button (PRD 6.5): a lesson with a check-in shows 'Check your understanding' "
    "where the prototype frame shows its Next link"
)


BUTTON_REASON_NO_NEXT = (
    "Primary button (PRD 6.5): a lesson with a check-in shows 'Check your understanding'; "
    "this prototype frame ends without a Next link, so the button follows its last line"
)


def _button_entry(root: Path, lesson_id: str, lesson: dict[str, Any]) -> dict[str, Any] | None:
    """The CT-11 allowlist entry for the check-in button, or None when the prototype frame already shows it."""
    frame = LESSON_FRAMES.get(lesson_id)
    path = root / "prototype" / "txt" / f"{frame}.txt"
    if frame is None or not path.exists():
        return None
    lines = [line.strip() for line in lesson_lines(path.read_text(encoding="utf-8").splitlines())]
    # The anchor is the last prototype line that no earlier allowlist entry of the lesson removes (CT-11 applies
    # the entries in file order).
    earlier = [
        AllowlistEntry.model_validate(e)
        for e in yaml.safe_load((root / ALLOWLIST_FILE).read_text(encoding="utf-8"))["entries"]
        if e["lessonId"] == lesson_id
    ]
    if CHECK_IN_BUTTON in lines or any(e.reason in (BUTTON_REASON, BUTTON_REASON_NO_NEXT) for e in earlier):
        return None
    lines = apply_allowlist(lines, [], earlier)[0]
    if not lines:
        return None
    label = (lesson.get("next") or {}).get("label")
    last = lines[-1]
    replaces_next = last == label
    return {
        "lessonId": lesson_id,
        "kind": "replaced",
        "prototype": [last],
        "content": [CHECK_IN_BUTTON] if replaces_next else [last, CHECK_IN_BUTTON],
        "reason": BUTTON_REASON if replaces_next else BUTTON_REASON_NO_NEXT,
        "reviewRecord": f"content/reviews/{lesson_id}.yaml",
    }


def link_check_ins(root: Path) -> list[str]:
    """Add ``checkInId`` to the front matter of every lesson that has a check-in file but no link (front matter
    only; the body bytes are untouched). Re-stamps the lessons' pending records. Returns the lesson ids."""
    linked: list[str] = []
    entries: list[dict[str, Any]] = []
    for check_in in sorted((root / "content" / "checkins").glob("*.yaml")):
        data = yaml.safe_load(check_in.read_text(encoding="utf-8"))
        lesson_id = str(data["lessonId"])
        path = root / "content" / "lessons" / f"{lesson_id}.md"
        text = path.read_text(encoding="utf-8")
        entry = _button_entry(root, lesson_id, loads(text))
        if entry:
            entries.append(entry)
        end = text.find("\n---\n", 4)
        front, body = text[: end + 1], text[end + 1 :]
        lines = front.split("\n")
        if any(line.startswith("checkInId:") for line in lines):
            continue
        at = next((i for i, line in enumerate(lines) if line.startswith("next:")), len(lines) - 1)
        lines.insert(at, f"checkInId: '{data['id']}'")
        path.write_text("\n".join(lines) + body, encoding="utf-8")
        reviews.restamp(
            root,
            lesson_id,
            source_line=None,
            note=f"Front matter checkInId '{data['id']}' added (G1-32 follow-up); the lesson body is unchanged.",
        )
        linked.append(lesson_id)
    if entries:
        _append_allowlist(root, entries)
    return linked
