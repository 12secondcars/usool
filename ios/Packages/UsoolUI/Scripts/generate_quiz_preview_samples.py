# /// script
# dependencies = ["pyyaml>=6,<7"]
# ///
"""Writes Previews/QuizG2PreviewSamples.swift: the check-in text that QuizQuestion, AnswerOption and ResultCard show
in previews, the catalog page and the tests.

Check-in prompts, options and "why" lines are reviewed religious content. Nothing here is typed, reworded, trimmed or
normalised: every string is read from its source and written out as it is (no Unicode normalisation).
  - content/checkins/*.yaml, in file-name order: the FIRST file's three questions in order (each whole: topic, prompt,
    all options, answer index, why), the whole question with the longest prompt, and the whole question holding the
    longest option (longest by Unicode scalars; the first wins a tie). One question's options are never paired with
    another's prompt.
  - the whole question with the longest "why" and the whole question holding the longest word (same rules), the number
    of check-in files, and the longest `passMessage` of all files (longest by Unicode scalars; the first wins a tie);
  - every question's "why", in file order (`QuizSample.whys`), for the verdict card's word-fit test (G2-55);
  - the first file's `passMessage`, and the message for 0 or 1 right with its "Try again" label: docs/09 section 5.
  - the two verdict lines: docs/03 section 9 ("Quiz feedback"), checked against UsoolDomain's Checkin.Verdict.
  - the next-lesson button: the UsoolUI catalog key `Next: %@` and the title of the lesson the pass message points
    to (the next Essential lesson after the first file's).
Copy that no catalog or document holds is a synthetic placeholder, marked "placeholder, no key" in the generated file.

A test (QuizSamplesTests) reads the content files at test time and compares every sample scalar for scalar. A second
run changes nothing.

Run it with the tools environment:
    cd tools && uv run python ../ios/Packages/UsoolUI/Scripts/generate_quiz_preview_samples.py          # rewrite
    cd tools && uv run python ../ios/Packages/UsoolUI/Scripts/generate_quiz_preview_samples.py --check  # exit 1 if stale
    cd tools && uv run python ../ios/Packages/UsoolUI/Scripts/generate_quiz_preview_samples.py --table  # source table
"""
import json
import re
import sys
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parents[4]
CHECKINS = ROOT / "content/checkins"
LESSONS = ROOT / "content/lessons"
DOC_03 = ROOT / "docs/03-design-system.md"
DOC_09 = ROOT / "docs/09-content-spec.md"
DOMAIN = ROOT / "ios/Packages/UsoolDomain/Sources/UsoolDomain/Checkin/Checkin.swift"
UI_CATALOG = ROOT / "ios/Packages/UsoolUI/Sources/UsoolUI/Resources/Localizable.xcstrings"
OUTPUT = ROOT / "ios/Packages/UsoolUI/Sources/UsoolUI/Previews/QuizG2PreviewSamples.swift"

PLACEHOLDER = "placeholder, no key"
table: list[tuple[str, str, str]] = []


def swift(text: str) -> str:
    out = json.dumps(text, ensure_ascii=False)
    if any(ord(c) < 32 for c in text):
        sys.exit(f"control character in {text!r}")
    return out


def load(path: Path) -> dict:
    data = yaml.safe_load(path.read_text(encoding="utf-8"))
    for q in data["questions"]:
        for value in (q["topic"], q["prompt"], q["why"], *q["options"]):
            if not isinstance(value, str):
                sys.exit(f"{path.name}: {value!r} is not a string")
        if not 0 <= q["answer"] < len(q["options"]):
            sys.exit(f"{path.name}: answer out of range")
    return data


def question(file: str, index: int, q: dict) -> str:
    options = ",\n".join(f"            {swift(o)}" for o in q["options"])
    return f"""QuizSampleQuestion(
        source: {swift(f"content/checkins/{file} questions[{index}]")},
        topic: {swift(q['topic'])},
        prompt: {swift(q['prompt'])},
        options: [
{options},
        ],
        answer: {q['answer']},
        why: {swift(q['why'])}
    )"""


def english(strings: dict, key: str) -> str:
    return strings[key]["localizations"]["en"]["stringUnit"]["value"]


def verdicts() -> tuple[str, str]:
    line = next(
        (l for l in DOC_03.read_text(encoding="utf-8").splitlines() if l.startswith("**Quiz feedback:**")), None
    )
    if line is None:
        sys.exit("docs/03 has no '**Quiz feedback:**' line")
    quoted = re.findall(r'"([^"]+)"', line)
    if len(quoted) < 2:
        sys.exit("docs/03 Quiz feedback line has no two quoted verdicts")
    right, wrong = quoted[0], quoted[1]
    domain = DOMAIN.read_text(encoding="utf-8")
    for case, text in (("correct", right), ("wrong", wrong)):
        if f'case .{case}: "{text}"' not in domain:
            sys.exit(f"Checkin.Verdict.{case} no longer says {text!r}")
    return right, wrong


def low_score_message() -> tuple[str, str]:
    for line in DOC_09.read_text(encoding="utf-8").splitlines():
        match = re.search(r'0–1/3: "([^"]+)" with "([^"]+)"', line)
        if match:
            return match.group(1), match.group(2)
    sys.exit("docs/09 section 5 has no '0–1/3: \"...\" with \"...\"' line")


def lesson_title(lesson_id: str) -> str:
    text = (LESSONS / f"{lesson_id}.md").read_text(encoding="utf-8")
    front = yaml.safe_load(re.match(r"---\n(.*?)\n---\n", text, re.S).group(1))
    return front["title"]


def render() -> str:
    files = sorted(CHECKINS.glob("*.yaml"), key=lambda p: p.name)
    # Lesson order for "the next Essential lesson": 1.3, 2.1, 2.2, 3.2 ... is the file order here.
    data = {p.name: load(p) for p in files}
    first_name = files[0].name
    first = data[first_name]
    if len(first["questions"]) != 3:
        sys.exit(f"{first_name} does not have three questions")

    all_questions = [(p.name, i, q) for p in files for i, q in enumerate(data[p.name]["questions"])]
    longest_prompt = max(all_questions, key=lambda t: len(t[2]["prompt"]))
    longest_option = max(
        ((n, i, q, k) for n, i, q in all_questions for k in range(len(q["options"]))),
        key=lambda t: len(t[2]["options"][t[3]]),
    )
    longest_why = max(all_questions, key=lambda t: len(t[2]["why"]))
    words = [w for _, _, q in all_questions for w in (q["prompt"].split() + [x for o in q["options"] for x in o.split()])]
    longest_word = max(words, key=len)
    word_question = next(
        t for t in all_questions if longest_word in t[2]["prompt"].split() + [x for o in t[2]["options"] for x in o.split()]
    )
    longest_pass = max(data.values(), key=lambda d: len(d["passMessage"]))["passMessage"]
    longest_pass_file = next(n for n, d in data.items() if d["passMessage"] == longest_pass)

    right, wrong = verdicts()
    low, try_again = low_score_message()
    ui = json.loads(UI_CATALOG.read_text(encoding="utf-8"))["strings"]
    next_format = english(ui, "Next: %@")
    next_id = files[1].stem
    next_title = next_format.replace("%@", lesson_title(next_id))

    for index, q in enumerate(first["questions"]):
        table.append((f"first[{index}] topic", q["topic"], f"content/checkins/{first_name} questions[{index}].topic"))
        table.append((f"first[{index}] prompt", q["prompt"], f"content/checkins/{first_name} questions[{index}].prompt"))
        for k, o in enumerate(q["options"]):
            table.append((f"first[{index}] option {k}", o, f"content/checkins/{first_name} questions[{index}].options[{k}]"))
        table.append((f"first[{index}] answer", str(q["answer"]), f"content/checkins/{first_name} questions[{index}].answer"))
        table.append((f"first[{index}] why", q["why"], f"content/checkins/{first_name} questions[{index}].why"))
    n, i, q = longest_prompt
    table.append(("longest prompt (whole question)", q["prompt"], f"content/checkins/{n} questions[{i}].prompt"))
    n, i, q, k = longest_option
    table.append(("longest option (whole question)", q["options"][k], f"content/checkins/{n} questions[{i}].options[{k}]"))
    n, i, q = longest_why
    table.append(("longest why (whole question)", q["why"], f"content/checkins/{n} questions[{i}].why"))
    n, i, q = word_question
    table.append(("longest word (whole question)", longest_word, f"content/checkins/{n} questions[{i}]"))
    table.append(("longest passMessage", longest_pass, f"content/checkins/{longest_pass_file} passMessage"))
    table.append(("checkin count", str(len(files)), "number of content/checkins/*.yaml"))
    table.extend([
        ("longest word", longest_word, "longest word in any check-in prompt or option"),
        ("passMessage", first["passMessage"], f"content/checkins/{first_name} passMessage"),
        ("lowScoreMessage", low, "docs/09 section 5 (0-1/3 message)"),
        ("tryAgain", try_again, "docs/09 section 5 (the label after the 0-1/3 message)"),
        ("verdict correct", right, "docs/03 section 9 Quiz feedback; Checkin.Verdict.correct"),
        ("verdict wrong", wrong, "docs/03 section 9 Quiz feedback; Checkin.Verdict.wrong"),
        ("nextTitle", next_title, f"UsoolUI catalog key `Next: %@` + content/lessons/{next_id}.md title"),
        ("announcement", "Placeholder announcement, no key", PLACEHOLDER),
    ])

    whys_swift = "\n".join(f"        {swift(q['why'])}," for _, _, q in all_questions)
    firsts = ",\n    ".join(question(first_name, index, q) for index, q in enumerate(first["questions"]))
    n_p, i_p, q_p = longest_prompt
    n_o, i_o, q_o, k_o = longest_option
    n_w, i_w, q_w = longest_why
    n_k, i_k, q_k = word_question
    return f"""// Generated by Scripts/generate_quiz_preview_samples.py from content/checkins/*.yaml, content/lessons/{next_id}.md,
// docs/03-design-system.md section 9, docs/09-content-spec.md section 5 and the UsoolUI String Catalog.
// Do not edit by hand. Check-in text is reviewed religious content: it is copied, never typed or reworded.
// Strings marked "{PLACEHOLDER}" have no approved key anywhere; they are synthetic stand-ins.
#if DEBUG
import Foundation

/// One check-in question exactly as `content/checkins/<lesson>.yaml` holds it. `source` names the file and position.
struct QuizSampleQuestion {{
    let source: String
    let topic: String
    let prompt: String
    let options: [String]
    let answer: Int
    let why: String
}}

enum QuizSample {{
    /// The first check-in file's three questions, in order, each whole.
    static let first: [QuizSampleQuestion] = [
    {firsts},
    ]

    /// The question with the longest prompt in any check-in file, whole.
    static let longestPrompt = {question(n_p, i_p, q_p)}

    /// The question that holds the longest option in any check-in file, whole.
    static let longestOption = {question(n_o, i_o, q_o)}
    /// Which of `longestOption.options` is the longest one.
    static let longestOptionIndex = {k_o}

    /// The question with the longest "why" in any check-in file, whole.
    static let longestWhy = {question(n_w, i_w, q_w)}

    /// The longest single word in any check-in prompt or option.
    static let longestWord = {swift(longest_word)}
    /// The first question that holds `longestWord`, whole.
    static let longestWordQuestion = {question(n_k, i_k, q_k)}

    /// Every check-in question's "why", in file order, whole (the verdict card's text at its real range).
    static let whys: [String] = [
{whys_swift}
    ]

    /// How many check-in files `content/checkins` holds.
    static let checkinCount = {len(files)}
    /// The longest `passMessage` of all check-in files (`content/checkins/{longest_pass_file}`).
    static let longestPassMessage = {swift(longest_pass)}

    /// `content/checkins/{first_name}` `passMessage`.
    static let passMessage = {swift(first['passMessage'])}
    /// docs/09 section 5: the message for 0 or 1 right.
    static let lowScoreMessage = {swift(low)}
    /// docs/09 section 5: the label that goes with the message above.
    static let tryAgain = {swift(try_again)}
    /// UsoolUI catalog key `Next: %@` filled with the title of lesson {next_id} (the pass message's "next up").
    static let nextTitle = {swift(next_title)}

    /// docs/03 section 9 (Quiz feedback) and QA CI-1; the same words as `Checkin.Verdict.catalogKey`.
    static let verdictCorrect = {swift(right)}
    static let verdictWrong = {swift(wrong)}

    /// {PLACEHOLDER}: no approved line exists for what VoiceOver says when a choice is revealed.
    static let announcement = "Placeholder announcement, no key"
}}
#endif
"""


def main() -> None:
    rendered = render()
    if "--table" in sys.argv:
        print("| Sample | Value | Source |\n|---|---|---|")
        for name, value, source in table:
            print(f"| {name} | {value} | {source} |")
        return
    if "--check" in sys.argv:
        current = OUTPUT.read_text(encoding="utf-8") if OUTPUT.exists() else ""
        if current != rendered:
            sys.exit(f"{OUTPUT} is out of date; run this script without --check")
        return
    OUTPUT.write_text(rendered, encoding="utf-8")


if __name__ == "__main__":
    main()
