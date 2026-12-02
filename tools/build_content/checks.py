"""The content tests CT-1 to CT-12 (QA plan §4.2) behind ``python -m build_content check``.

Each check returns a CheckResult; ``run_checks`` prints one line per check and returns False on any failure.
Checks never change content.
"""

from __future__ import annotations

import re
from collections import Counter
from collections.abc import Callable, Iterator
from dataclasses import dataclass, field
from pathlib import Path

from . import expected
from .loader import Content, load_content
from .parity import check_lesson
from .render import plain, render_lesson
from .schema import ALL_SCHOOLS, KEY_POINT_MAX_WORDS, PARAGRAPH_MAX_WORDS, REFLECT_MAX_WORDS, Phrase, words

EM_DASH = "—"
SUPPORTED_SCHEMA_VERSIONS = ("1.0.0",)
_PROPHET = re.compile(r"\b[Tt]he Prophet(?!(?:’s|'s)? ﷺ)\b")
_PLACEHOLDERS = re.compile(r"\[|\bTBD\b|\bLorem\b|\bTODO\b")


@dataclass
class CheckResult:
    id: str
    title: str
    ok: bool
    summary: str
    problems: list[str] = field(default_factory=list)
    notes: list[str] = field(default_factory=list)
    blocked: bool = False  # can't run yet for a recorded reason; not a failure

    def line(self) -> str:
        status = "BLOCKED" if self.blocked else ("PASS" if self.ok else "FAIL")
        return f"{self.id} {self.title}: {status} ({self.summary})"


def _result(id_: str, title: str, problems: list[str], summary: str, notes: list[str] | None = None) -> CheckResult:
    return CheckResult(id_, title, not problems, summary, problems, notes or [])


# --- CT-1 ------------------------------------------------------------------------------------------------


def ct1_schema(content: Content) -> CheckResult:
    return _result(
        "CT-1", "schema", content.errors, f"{content.files - len(content.errors)}/{content.files} files valid"
    )


# --- CT-2 ------------------------------------------------------------------------------------------------


def ct2_counts(content: Content, phase: str = expected.PHASE) -> CheckResult:  # noqa: C901
    want = expected.BY_PHASE[phase]
    problems: list[str] = []
    stages = content.stages.stages if content.stages else []
    pending = [p.id for p in content.stages.pending] if content.stages else []
    slots = sum(len(s.lesson_ids) for s in stages)
    if len(stages) != expected.STAGES:
        problems.append(f"{len(stages)} stages, expected {expected.STAGES}")
    if slots != expected.LESSON_SLOTS:
        problems.append(f"{slots} lesson slots, expected {expected.LESSON_SLOTS}")
    if len(content.lessons) != want.extracted:
        problems.append(f"{len(content.lessons)} lesson files, expected {want.extracted} in {phase}")
    if tuple(pending) != want.pending:
        problems.append(f"pending lessons {pending}, expected {list(want.pending)} in {phase}")
    essential = sum(1 for lesson in content.lessons.values() if lesson.essential)
    if essential != expected.ESSENTIAL:
        problems.append(f"{essential} essential lessons, expected {expected.ESSENTIAL}")
    sets = Counter(w.set for w in content.words.words) if content.words else Counter()
    if dict(sets) != expected.WORDS:
        problems.append(f"words by set {dict(sets)}, expected {expected.WORDS}")
    names = len(content.names.names) if content.names else 0
    if names != expected.NAMES:
        problems.append(f"{names} names, expected {expected.NAMES}")
    profiles = len(content.tour.profiles) if content.tour else 0
    stops = len(content.tour.stops) if content.tour else 0
    if (profiles, stops) != (expected.TOUR_PROFILES, expected.TOUR_STOPS):
        problems.append(f"tour {profiles}×{stops}, expected {expected.TOUR_PROFILES}×{expected.TOUR_STOPS}")
    for (lesson_id, count), label in ((expected.PRAYER_STEPS, "prayer"), (expected.WUDU_STEPS, "wudu")):
        lesson = content.lessons.get(lesson_id)
        got = sum(len(b.steps) for b in lesson.blocks if b.type == "steps") if lesson else 0
        if got != count:
            problems.append(f"{got} {label} steps in {lesson_id}, expected {count}")
    if len(content.check_ins) != want.check_ins:
        problems.append(f"{len(content.check_ins)} check-ins, expected {want.check_ins} in {phase}")
    for check_in in content.check_ins:
        if len(check_in.questions) != expected.CHECK_IN_QUESTIONS:
            problems.append(f"check-in {check_in.id} has {len(check_in.questions)} questions")
    summary = (
        f"{len(stages)} stages · {slots} lesson slots: {len(content.lessons)} extracted + {len(pending)} pending "
        f"({', '.join(pending) or 'none'}) · {essential} essential · {sum(sets.values())} words "
        f"{sets['iman']}/{sets['islam']}/{sets['ihsan']} · {names} names · tour {profiles}×{stops} · "
        f"check-ins {len(content.check_ins)} of 12 ({phase})"
    )
    return _result("CT-2", "counts", problems, summary)


# --- CT-3 ------------------------------------------------------------------------------------------------


def ct3_references(content: Content) -> CheckResult:
    problems: list[str] = []
    notes: list[str] = []
    word_ids = {w.id for w in content.words.words} if content.words else set()
    stages = content.stages.stages if content.stages else []
    pending = {p.id for p in content.stages.pending} if content.stages else set()
    slots = {lesson_id for s in stages for lesson_id in s.lesson_ids}
    known = set(content.lessons) | pending
    for lesson in content.lessons.values():
        for word_id in lesson.word_ids or []:
            if word_id not in word_ids:
                problems.append(f"{lesson.id}: word {word_id!r} is not in words.yaml")
        for chip in lesson.word_chips or []:
            if chip.word_id is None:
                notes.append(f"{lesson.id}: chip {chip.label!r} has no Words entry (TODO(content))")
        if lesson.next and lesson.next.lesson_id and lesson.next.lesson_id not in known:
            problems.append(f"{lesson.id}: next lesson {lesson.next.lesson_id} doesn't exist")
        if lesson.id not in slots:
            problems.append(f"{lesson.id}: orphan lesson (not in stages.yaml)")
        if lesson.check_in_id and lesson.check_in_id not in {c.id for c in content.check_ins}:
            problems.append(f"{lesson.id}: check-in {lesson.check_in_id} doesn't exist")
    for lesson_id in sorted(slots - known):
        problems.append(f"stages.yaml lists {lesson_id}, which has no lesson file and isn't pending")
    for check_in in content.check_ins:
        if check_in.lesson_id not in known:
            problems.append(f"check-in {check_in.id}: lesson {check_in.lesson_id} doesn't exist")
    summary = f"{len(content.lessons)} lessons linked; {len(notes)} chips without a Words entry"
    return _result("CT-3", "references", problems, summary, notes)


# --- CT-4 (blocked) --------------------------------------------------------------------------------------


def ct4_quran(content: Content) -> CheckResult:
    """Blocked until the pinned Uthmani snapshot exists (G0-29 waits on Josh's download approval, H-16)."""
    blocks = sum(1 for lesson in content.lessons.values() for b in lesson.blocks if b.type == "quran")
    snapshot = content.content_dir / "sources" / "quran-uthmani.json"
    if snapshot.exists():
        return _result(
            "CT-4", "Quran text", ["snapshot found, but the comparison lands with G0-31"], f"{blocks} blocks"
        )
    result = _result("CT-4", "Quran text", [], f"no pinned snapshot yet (G0-29, H-16); {blocks} quran blocks unchecked")
    result.blocked = True
    return result


# --- CT-5, CT-6 ------------------------------------------------------------------------------------------


def _phrases(content: Content) -> Iterator[tuple[str, Phrase]]:
    for lesson in content.lessons.values():
        for block in lesson.blocks:
            if block.type == "phrase":
                yield lesson.id, block
            if block.type == "steps":
                for step in block.steps:
                    for phrase in [step.phrase, *(step.phrases or [])]:
                        if phrase:
                            yield lesson.id, phrase


def ct5_phrases(content: Content) -> CheckResult:
    """A gap that is already in the prototype (the phrase's Arabic and English appear there as they are) is
    reported as TODO(content) for Josh, not failed: extraction can't write the missing text. Any other phrase
    without transliteration or English fails."""
    problems: list[str] = []
    notes: list[str] = []
    count = 0
    for lesson_id, phrase in _phrases(content):
        count += 1
        missing = [name for name in ("translit", "en") if not getattr(phrase, name).strip()]
        if missing:
            line = f"{lesson_id}: phrase {phrase.ar[:30]!r} has no {' or '.join(missing)}"
            in_prototype = _verbatim(content, lesson_id, phrase.ar) and _verbatim(content, lesson_id, phrase.en or "-")
            (notes if in_prototype else problems).append(
                line + (" (as in the prototype; TODO(content))" if in_prototype else "")
            )
    complete = count - len(problems) - len(notes)
    summary = f"{complete}/{count} phrases complete; {len(notes)} prototype gap(s) reported"
    return _result("CT-5", "phrases", problems, summary, notes)


def ct6_schools(content: Content) -> CheckResult:
    problems = []
    count = 0
    diffs: list[tuple[str, str, list[list[str]]]] = []
    for lesson in content.lessons.values():
        for block in lesson.blocks:
            if block.type == "schoolDiff":
                diffs.append((lesson.id, block.topic, [list(r.schools) for r in block.rows]))
    if content.compared:
        for part in content.compared.parts:
            for group in part.groups:
                for issue in group.issues:
                    diffs.append(
                        (f"schools-compared part {part.part}", issue.topic, [list(r.schools) for r in issue.rows])
                    )
    for where, topic, rows in diffs:
        count += 1
        seen = Counter(s for row in rows for s in row)
        if sorted(seen) != sorted(ALL_SCHOOLS) or any(v != 1 for v in seen.values()):
            problems.append(f"{where}: '{topic}' covers {dict(seen)}")
    return _result("CT-6", "four schools", problems, f"{count - len(problems)}/{count} differences cover all four once")


# --- CT-8 ------------------------------------------------------------------------------------------------


def _texts(content: Content) -> Iterator[tuple[str, str, str]]:
    """(lesson id, field, text) for every piece of lesson text."""
    for lesson in content.lessons.values():
        for name in ("title", "intro", "reflect"):
            value = getattr(lesson, name)
            if value:
                yield lesson.id, name, value
        for point in lesson.key_points or []:
            yield lesson.id, "keyPoint", point
        for block in lesson.blocks:
            for value in _block_strings(block.model_dump()):
                yield lesson.id, block.type, value


def _block_strings(value: object) -> Iterator[str]:
    if isinstance(value, str):
        yield value
    elif isinstance(value, dict):
        for key, item in value.items():
            if key not in ("type", "id", "ar", "to", "style", "tone", "tag", "posture", "schools"):
                yield from _block_strings(item)
    elif isinstance(value, list):
        for item in value:
            yield from _block_strings(item)


def _verbatim(content: Content, lesson_id: str, text: str) -> bool:
    """True when the text appears word for word in the lesson's prototype frame."""
    frame = _frame_text(content, lesson_id)
    return bool(frame) and re.sub(r"\s+", " ", plain(text)) in frame


_FRAME_CACHE: dict[tuple[Path, str], str] = {}


def _frame_text(content: Content, lesson_id: str) -> str:
    from .framemap import LESSON_FRAMES

    frame = LESSON_FRAMES.get(lesson_id)
    if frame is None:
        return ""
    key = (content.root, frame)
    if key not in _FRAME_CACHE:
        path = content.root / "prototype" / "txt" / f"{frame}.txt"
        text = path.read_text(encoding="utf-8") if path.exists() else ""
        _FRAME_CACHE[key] = re.sub(r"\s+", " ", text)
    return _FRAME_CACHE[key]


def ct8_style(content: Content) -> CheckResult:
    problems: list[str] = []
    notes: list[str] = []

    def flag(lesson_id: str, where: str, message: str, text: str) -> None:
        line = f"{lesson_id} {where}: {message}: {plain(text)[:70]!r}"
        (notes if _verbatim(content, lesson_id, text) else problems).append(line)

    for lesson_id, where, text in _texts(content):
        if EM_DASH in text:
            flag(lesson_id, where, "em dash", text)
        if _PROPHET.search(plain(text)):
            flag(lesson_id, where, "'the Prophet' without ﷺ", text)
        if _PLACEHOLDERS.search(text):
            flag(lesson_id, where, "placeholder", text)
        limit = {"reflect": REFLECT_MAX_WORDS, "keyPoint": KEY_POINT_MAX_WORDS, "paragraph": PARAGRAPH_MAX_WORDS}
        if where in limit and words(plain(text)) > limit[where]:
            flag(lesson_id, where, f"{words(plain(text))} words (limit {limit[where]})", text)
    summary = f"{len(problems)} problems; {len(notes)} in prototype-verbatim text reported, not failed"
    return _result("CT-8", "style", problems, summary, notes)


# --- CT-9, CT-10 ------------------------------------------------------------------------------------------


def ct9_reviews(content: Content, launch: bool = False) -> CheckResult:
    problems = []
    pending = 0
    for lesson_id, digest in content.lesson_hashes.items():
        record = content.reviews.get(lesson_id)
        if record is None:
            problems.append(f"{lesson_id}: no ReviewRecord in content/reviews/")
            continue
        if record.content_hash != digest:
            problems.append(
                f"{lesson_id}: ReviewRecord is stale (hash {record.content_hash[:19]}… ≠ file {digest[:19]}…)"
            )
        if record.status == "pending":
            pending += 1
            if launch:
                problems.append(f"{lesson_id}: not approved (launch gate)")
    for lesson_id in sorted(set(content.reviews) - set(content.lesson_hashes)):
        problems.append(f"content/reviews/{lesson_id}.yaml has no lesson")
    total = len(content.lesson_hashes)
    summary = f"{total - len(problems)}/{total} current; {pending} pending Josh's approval"
    return _result("CT-9", "reviews", problems, summary)


def ct10_check_ins(content: Content) -> CheckResult:
    problems = []
    for check_in in content.check_ins:
        for n, question in enumerate(check_in.questions, start=1):
            if not 0 <= question.answer < len(question.options):
                problems.append(f"check-in {check_in.id} Q{n}: answer {question.answer} out of range")
            if not question.why.strip():
                problems.append(f"check-in {check_in.id} Q{n}: empty 'why'")
    count = sum(len(c.questions) for c in content.check_ins)
    return _result("CT-10", "check-ins", problems, f"{count - len(problems)}/{count} questions")


# --- CT-11 -----------------------------------------------------------------------------------------------


def ct11_parity(content: Content) -> CheckResult:
    from .framemap import LESSON_FRAMES

    problems: list[str] = []
    entries = content.allowlist.entries if content.allowlist else []
    for entry in entries:
        if not (content.root / entry.review_record).exists():
            problems.append(
                f"allowlist entry for {entry.lesson_id} points to a missing ReviewRecord: {entry.review_record}"
            )
        if not entry.review_record.endswith(f"/{entry.lesson_id}.yaml"):
            problems.append(f"allowlist entry for {entry.lesson_id} cites another lesson's ReviewRecord")
    stages = {s.id: s for s in content.stages.stages} if content.stages else {}
    imams = content.imams.imams if content.imams else []
    passed = 0
    extracted = [lesson_id for lesson_id in LESSON_FRAMES if lesson_id in content.lessons]
    for lesson_id in extracted:
        lesson = content.lessons[lesson_id]
        txt = content.root / "prototype" / "txt" / f"{LESSON_FRAMES[lesson_id]}.txt"
        if not txt.exists() or lesson.stage_id not in stages:
            problems.append(f"{lesson_id}: no prototype text or stage")
            continue
        result = check_lesson(
            lesson_id,
            txt.read_text(encoding="utf-8").splitlines(),
            render_lesson(lesson, stages[lesson.stage_id], imams),
            [e for e in entries if e.lesson_id == lesson_id],
        )
        if result.ok:
            passed += 1
        else:
            problems.append(f"{lesson_id}: {result.message}")
    missing = [lesson_id for lesson_id in LESSON_FRAMES if lesson_id not in content.lessons]
    problems += [f"{lesson_id}: lesson file missing" for lesson_id in missing]
    return _result("CT-11", "parity", problems, f"{passed}/{len(LESSON_FRAMES)}")


# --- CT-12 -----------------------------------------------------------------------------------------------


def ct12_manifest(content: Content) -> CheckResult:
    from .pack import pack_bytes, read_built, sha256

    problems: list[str] = []
    try:
        data, manifest = pack_bytes(content)
    except ValueError as error:
        return _result("CT-12", "manifest", [str(error)], "pack could not be built")
    if manifest.sha256 != sha256(data):
        problems.append("manifest sha256 doesn't match the pack")
    if manifest.schema_version not in SUPPORTED_SCHEMA_VERSIONS:
        problems.append(f"schema version {manifest.schema_version} is not supported")
    built = read_built(content.root)
    if built is not None:
        built_pack, built_manifest = built
        if built_manifest.sha256 != sha256(built_pack):
            problems.append("content/build/manifest.json doesn't match content/build/content-pack.json")
    return _result("CT-12", "manifest", problems, f"sha256 {manifest.sha256[:12]}…, schema {manifest.schema_version}")


CHECKS: tuple[Callable[[Content], CheckResult], ...] = (
    ct1_schema,
    ct2_counts,
    ct3_references,
    ct4_quran,
    ct5_phrases,
    ct6_schools,
    ct8_style,
    ct10_check_ins,
    ct11_parity,
    ct12_manifest,
)


def run_checks(root: Path, launch: bool = False, verbose: bool = True) -> bool:
    content = load_content(root)
    results = [check(content) for check in CHECKS]
    results.insert(7, ct9_reviews(content, launch=launch))
    for result in results:
        print(result.line())
        if verbose:
            for problem in result.problems[:20]:
                print(f"    ✗ {problem}")
            for note in result.notes[:60]:
                print(f"    · {note}")
    print("CT-7 school footer: not in G0 (G0-31)")
    ok = all(r.ok for r in results)
    print("content check: " + ("PASS" if ok else "FAIL"))
    return ok
