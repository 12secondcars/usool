"""GATE G0 · Foundations. `make verify-g0`.

One check per G0 exit criterion (the /goal criteria 1 to 9 and docs/backlog.md G0). Frozen after `g0-complete`.
"""

from __future__ import annotations

import functools
import hashlib
import json
import os
import re
import socket
import subprocess
import time
import urllib.request
from pathlib import Path

import yaml

from verify import constraints, guardrails, package_graph
from verify.gate import Check, Problems, grep_files, main_for, make, missing, sh, tail

PACKAGES = [
    "UsoolDesign",
    "UsoolUI",
    "UsoolDomain",
    "UsoolContent",
    "UsoolData",
    "UsoolAPI",
    "UsoolPlatform",
    "UsoolFeatures",
]
PRIMITIVES = [
    "UsoolText",
    "ArabicText",
    "UsoolButton",
    "IconButton",
    "Card",
    "Tag",
    "ProgressBar",
    "UsoolTabBar",
    "ScreenHeader",
    "LessonHeader",
]
MVP_TABLES = ["cache_prayer_times", "cache_api", "partner_orgs", "content_reports", "app_config"]
DESIGN = "ios/Packages/UsoolDesign"
UI = "ios/Packages/UsoolUI"
TOKENS = f"{DESIGN}/Sources/UsoolDesign/Tokens.swift"
FONT_SOURCES = "ios/Usool/Resources/Fonts/SOURCES.md"
SPEC_LESSONS = {"1.1.md", "1.2.md"}  # G1 writes these from docs/09 §4; the prototype has no frame to extract them from
LESSON_RENDERER = "ios/Packages/UsoolFeatures/Sources/UsoolFeatures/Lesson/Renderer/"  # G1-45, G1-48: not a screen


# 1 · Repository layout, build, API, Supabase ---------------------------------------------------------------------


def layout(repo: Path) -> Problems:
    paths = [
        "ios/Usool.xcodeproj/project.pbxproj",
        "ios/Usool",
        "ios/UsoolUITests",
        "ios/Usool.xctestplan",
        "api/pyproject.toml",
        "api/uv.lock",
        "api/app/main.py",
        "api/tests",
                "supabase/migrations",
        "content",
        "tools/extract_prototype",
        "tools/build_content",
        "tools/verify",
        "docs/adr",
        "Makefile",
        "Brewfile",
        ".swiftlint.yml",
        "CONSTRAINTS.md",
    ]
    paths += [f"ios/Packages/{p}/Package.swift" for p in PACKAGES]
    return missing(repo, paths)


def package_graph_rule(repo: Path) -> Problems:
    return package_graph.check(repo)


def ios_build(repo: Path) -> Problems:
    result = sh(["make", "ios"], repo, timeout=1800)
    lines = [ln for ln in result.output.splitlines() if "** BUILD SUCCEEDED **" in ln]
    if result.code != 0 or not lines:
        return [f"`make ios` exited {result.code} without ** BUILD SUCCEEDED **", *tail(result.output)]
    print(f"    {lines[-1].strip()}", flush=True)
    return []


def ios_tests(repo: Path) -> Problems:
    return make("test-ios", repo, timeout=3600)


def ui_tests(repo: Path) -> Problems:
    return make("test-ui", repo, timeout=3600)


def domain_tests(repo: Path) -> Problems:
    return make("test-domain", repo, timeout=900)


def _free_port() -> int:
    with socket.socket() as s:
        s.bind(("127.0.0.1", 0))
        port: int = s.getsockname()[1]
        return port


def api_health(repo: Path) -> Problems:
    port = _free_port()
    proc = subprocess.Popen(  # the same app `make api` serves, on a free localhost port
        ["/opt/homebrew/bin/uv", "run", "--quiet", "uvicorn", "app.main:app", "--port", str(port)],
        cwd=repo / "api",
        env={**os.environ, "USOOL_UPSTREAM": "mock"},  # as `make api` sets it; without it the app refuses to start
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )
    try:
        deadline = time.monotonic() + 60
        while time.monotonic() < deadline:
            try:
                with urllib.request.urlopen(f"http://127.0.0.1:{port}/health", timeout=2) as resp:  # noqa: S310
                    status = resp.status
                    body = resp.read().decode()
                print(f"    GET /health → HTTP {status} {body}", flush=True)
                return [] if status == 200 else [f"/health returned {status}"]
            except OSError:
                time.sleep(0.5)
        return ["API did not answer on /health within 60 s"]
    finally:
        proc.terminate()
        proc.wait(timeout=10)


def api_tests(repo: Path) -> Problems:
    return make("test-api", repo, timeout=1200)


def supabase_up(repo: Path) -> Problems:
    status = sh(["supabase", "status", "-o", "json"], repo, timeout=120)
    if status.code != 0:  # never print `supabase status` output: it lists the local stack's keys
        return ["`supabase status` failed: the local stack is not running (run `supabase start`)"]
    listing = sh(["supabase", "migration", "list", "-o", "json"], repo, timeout=120)
    if listing.code != 0:
        return ["`supabase migration list` failed", *tail(listing.output, 3)]
    applied: set[str] = set()
    for line in listing.output.splitlines():
        if line.lstrip().startswith("{"):
            for row in json.loads(line).get("migrations", []):
                if row.get("local") and row.get("local") == row.get("remote"):
                    applied.add(str(row["local"]))
        else:  # table output: `local | remote | time`
            match = re.match(r"\s*`?(\d{14})`?\s*\|\s*`?(\d{14})`?\s*\|", line)
            if match and match.group(1) == match.group(2):
                applied.add(match.group(1))
    files = sorted((repo / "supabase/migrations").glob("*.sql"))
    problems = [] if files else ["no migrations in supabase/migrations"]
    for migration in files:
        if migration.name.split("_")[0] not in applied:
            problems.append(f"migration not applied to the local stack: {migration.name}")
    if not problems:
        print(f"    {len(files)} migration(s) applied to the local stack", flush=True)
    return problems


def _migrations_sql(repo: Path) -> str:
    return "\n".join(
        p.read_text(encoding="utf-8") for p in sorted((repo / "supabase/migrations").glob("*.sql"))
    ).lower()


def supabase_rls(repo: Path) -> Problems:
    sql = _migrations_sql(repo)
    problems = []
    for table in MVP_TABLES:
        if not re.search(rf"create table (if not exists )?(public\.)?{table}\b", sql):
            problems.append(f"table not created: {table}")
        if not re.search(rf"alter table (public\.)?{table}\s+enable row level security", sql):
            problems.append(f"RLS not enabled: {table}")
    if re.search(r"create policy[^;]*\bto\s+(anon|authenticated|public)\b", sql):
        problems.append("a policy grants anon/authenticated/public access")
    rls_test = repo / "api/tests/test_rls.py"
    if not rls_test.exists():
        problems.append("missing api/tests/test_rls.py (anon key reads and writes nothing)")
    else:
        text = rls_test.read_text(encoding="utf-8")
        problems += [f"test_rls.py does not cover {t}" for t in MVP_TABLES if t not in text]
    return problems


# 2 · CI and lint ---------------------------------------------------------------------------------------------------


def ci_workflows(repo: Path) -> Problems:
    workflows = {p.name: p.read_text(encoding="utf-8") for p in (repo / ".github/workflows").glob("*.yml")}
    every = "\n".join(workflows.values())
    needs = {
        "SwiftLint": r"make lint\b|swiftlint",
        "xcodebuild test": r"make test-ios|xcodebuild test",
        "ruff": r"ruff|make lint",
        "mypy": r"mypy|make lint",
        "pytest": r"pytest|make test-api",
        "content checks": r"make content-check",
        "gitleaks": r"gitleaks",
        "guardrails": r"verify\.guardrails",
    }
    return [f"no workflow runs {name}" for name, pattern in needs.items() if not re.search(pattern, every)]


def swiftlint_rules(repo: Path) -> Problems:
    config = repo / ".swiftlint.yml"
    if not config.exists():
        return ["missing .swiftlint.yml"]
    rules = yaml.safe_load(config.read_text(encoding="utf-8")).get("custom_rules", {}) or {}
    regexes = " ".join(str(r.get("regex", "")) for r in rules.values())
    problems = []
    if "Color" not in regexes or "red" not in regexes:
        problems.append("no custom rule for Color(red: / hex colour literals")
    if "system" not in regexes:
        problems.append("no custom rule for .font(.system(size:")
    if not any("12" in f"{name} {r.get('name', '')} {r.get('message', '')}" for name, r in rules.items()):
        problems.append("no custom rule for font sizes under 12")
    for r in rules.values():
        excluded = " ".join(r.get("excluded", []) if isinstance(r.get("excluded"), list) else [str(r.get("excluded"))])
        if (
            "Color" in str(r.get("regex", "")) or "system" in str(r.get("regex", ""))
        ) and "UsoolDesign" not in excluded:
            problems.append(f"token rule does not exempt UsoolDesign: {r.get('name', r.get('regex'))}")
    result = sh(
        [
            "uv",
            "run",
            "--quiet",
            "pytest",
            "verify/tests/test_swiftlint_rules.py",
            "--no-cov",
            "-q",
            "-p",
            "no:cacheprovider",
        ],
        repo / "tools",
        timeout=600,
    )
    if result.code != 0:
        problems += ["fixture test for the SwiftLint rules failed", *tail(result.output)]
    return problems


def lint(repo: Path) -> Problems:
    return make("lint", repo, timeout=1200)


# 3 · UsoolDesign and the 10 primitives -------------------------------------------------------------------------------


def _normalise(code: str) -> str:
    return re.sub(r"\s+", " ", code).strip()


def tokens_exact(repo: Path) -> Problems:
    doc = (repo / "docs/03-design-system.md").read_text(encoding="utf-8")
    section = doc[doc.index("## 9. Token file") :]
    block = re.search(r"```swift\n(.*?)```", section, re.S)
    if block is None:
        return ["no swift block in docs/03 §9"]
    expected = _normalise(block.group(1).replace("import SwiftUI", ""))
    if not (repo / TOKENS).exists():
        return [f"missing {TOKENS}"]
    actual = _normalise((repo / TOKENS).read_text(encoding="utf-8"))
    if expected in actual:
        return []
    exp_words, act = expected.split(" "), actual
    for size in range(len(exp_words), 0, -1):
        if " ".join(exp_words[:size]) in act:
            return [f"Tokens.swift diverges from docs/03 §9 after: …{' '.join(exp_words[max(0, size - 8) : size])}"]
    return ["Tokens.swift does not contain the docs/03 §9 token block"]


def fonts(repo: Path) -> Problems:
    sources = (repo / FONT_SOURCES).read_text(encoding="utf-8") if (repo / FONT_SOURCES).exists() else ""
    expected = dict(re.findall(r"\|\s*`([^`]+\.(?:ttf|txt))`\s*\|[^|]*\|\s*`([0-9a-f]{64})`", sources))
    if len(expected) != 6:
        return [f"{FONT_SOURCES} should list 6 files with SHA-256, found {len(expected)}"]
    problems = []
    for name, sha in expected.items():
        found = [p for p in repo.glob(f"{DESIGN}/**/{name}") if ".build" not in p.parts]
        if not found:
            problems.append(f"{name} is not bundled in UsoolDesign")
            continue
        actual = hashlib.sha256(found[0].read_bytes()).hexdigest()
        if actual != sha:
            problems.append(f"{name} hash {actual[:12]}… differs from SOURCES.md {sha[:12]}…")
    sources_text = " ".join(p.read_text(encoding="utf-8") for p in repo.glob(f"{DESIGN}/Sources/**/*.swift"))
    if "CTFontManagerRegister" not in sources_text:
        problems.append("no CTFontManagerRegister… call in UsoolDesign")
    tests_text = " ".join(p.read_text(encoding="utf-8") for p in repo.glob(f"{DESIGN}/Tests/**/*.swift"))
    if "SOURCES" not in tests_text and "sha256" not in tests_text.lower():
        problems.append("no UsoolDesign test checks the font hashes")
    if "Amiri" not in tests_text or "PlusJakartaSans" not in tests_text:
        problems.append("no UsoolDesign test resolves both font families")
    return problems


def primitives(repo: Path) -> Problems:
    sources = list(repo.glob(f"{UI}/Sources/**/*.swift"))
    tests = list(repo.glob(f"{UI}/Tests/**/*.swift"))
    baselines = [p for p in repo.glob(f"{UI}/Tests/**/__Snapshots__/**/*.png")]
    problems = []
    for name in PRIMITIVES:
        defining = [p for p in sources if re.search(rf"\bstruct {name}\b", p.read_text(encoding="utf-8"))]
        if not defining:
            problems.append(f"{name}: no `struct {name}` in UsoolUI")
            continue
        if "#Preview" not in defining[0].read_text(encoding="utf-8"):
            problems.append(f"{name}: no #Preview in {defining[0].name}")
        if not any(re.search(rf"\b{name}\b", t.read_text(encoding="utf-8")) for t in tests):
            problems.append(f"{name}: no test references it")
        if not any(name.lower() in b.as_posix().lower() for b in baselines):
            problems.append(f"{name}: no snapshot baseline under __Snapshots__")
    return problems


# 4 · Content ----------------------------------------------------------------------------------------------------------


@functools.cache
def _content_check(repo: Path) -> tuple[int, str]:
    result = sh(["make", "content-check"], repo, timeout=900)
    return result.code, result.output


def content_schema(repo: Path) -> Problems:
    code, output = _content_check(repo)
    ct1 = [ln for ln in output.splitlines() if ln.strip().startswith("CT-1 ")]
    problems = [] if ct1 and "PASS" in ct1[0] else ["CT-1 (Pydantic schema) did not report PASS", *tail(output)]
    if code != 0:
        problems.append(f"`make content-check` exited {code}")
    if not (repo / "content/content-schema.json").exists():
        problems.append("missing content/content-schema.json")
    return problems


def _yaml(repo: Path, rel: str) -> object:
    path = repo / rel
    return yaml.safe_load(path.read_text(encoding="utf-8")) if path.exists() else None


def _items(data: object, *keys: str) -> list[object]:
    if isinstance(data, list):
        return data
    if isinstance(data, dict):
        for key in keys:
            if isinstance(data.get(key), list):
                return list(data[key])
    return []


def content_extracted(repo: Path) -> Problems:
    problems = []
    extracted = [p for p in (repo / "content/lessons").glob("*.md") if p.name not in SPEC_LESSONS]
    if len(extracted) != 47:
        problems.append(f"{len(extracted)} extracted lesson files (1.1 and 1.2 not counted), expected 47")
    words = _items(_yaml(repo, "content/words.yaml"), "words")
    tiers: dict[str, int] = {}
    for word in words:
        if isinstance(word, dict):
            tier = str(word.get("set", word.get("tier", "?")))
            tiers[tier] = tiers.get(tier, 0) + 1
    if len(words) != 58 or sorted(tiers.values()) != [16, 17, 25]:
        problems.append(f"words: {len(words)} with groups {tiers}, expected 58 as 16/25/17")
    names = _items(_yaml(repo, "content/names.yaml"), "names")
    if len(names) != 99:
        problems.append(f"names: {len(names)}, expected 99")
    tour = _yaml(repo, "content/tour.yaml")
    profiles, stops = _items(tour, "profiles"), _items(tour, "stops")
    if len(profiles) != 3 or len(stops) != 8:
        problems.append(f"tour: {len(profiles)} profiles × {len(stops)} stops, expected 3 × 8")
    problems += missing(repo, ["content/quiz-1.3.yaml", "content/schools-compared.yaml", "content/stages.yaml"])
    compared = _yaml(repo, "content/schools-compared.yaml")
    if isinstance(compared, dict) and len(_items(compared, "parts")) != 2:
        problems.append("schools-compared.yaml should hold parts 1 and 2")
    return problems


def ct11_parity(repo: Path) -> Problems:
    _, output = _content_check(repo)
    line = next((ln for ln in output.splitlines() if ln.strip().startswith("CT-11")), "")
    if "PASS" in line and "47/47" in line:
        print(f"    {line.strip()}", flush=True)
        return []
    return [f"CT-11 did not pass for 47/47: {line.strip() or 'no CT-11 line'}"]


def review_records(repo: Path) -> Problems:
    records = sorted((repo / "content/reviews").glob("*.yaml"))
    lessons = {p.stem for p in (repo / "content/lessons").glob("*.md")}
    problems = []
    if {p.stem for p in records} != lessons:
        problems.append(f"{len(records)} ReviewRecords for {len(lessons)} lessons")
    for record in records:
        data = yaml.safe_load(record.read_text(encoding="utf-8")) or {}
        if data.get("status") != "pending":
            problems.append(f"{record.name}: status {data.get('status')!r}, G0 allows only 'pending'")
        if data.get("reviewedBy"):
            problems.append(f"{record.name}: reviewedBy is not empty")
    return problems


def tools_tests(repo: Path) -> Problems:
    result = sh(["uv", "run", "--quiet", "pytest", "-q", "-p", "no:cacheprovider"], repo / "tools", timeout=1200)
    return [] if result.code == 0 else ["tools/ pytest failed (incl. ≥ 85% coverage)", *tail(result.output)]


# 6 to 9 · Quality bar, gates, decisions, human list


def constraints_rows(repo: Path) -> Problems:
    return constraints.check(repo)


def verify_scripts(repo: Path) -> Problems:
    problems = missing(repo, [f"tools/verify/verify_g{n}.py" for n in range(5)])
    makefile = (repo / "Makefile").read_text(encoding="utf-8")
    problems += [f"Makefile has no verify-g{n} target" for n in range(5) if f"verify-g{n}:" not in makefile]
    for n in range(1, 5):
        result = sh(
            ["uv", "run", "--quiet", "python", "-m", f"verify.verify_g{n}"],
            repo / "tools",
            timeout=900,
            env={"USOOL_VERIFY_NESTED": "1"},
        )
        last = result.output.strip().splitlines()[-1] if result.output.strip() else ""
        if not re.fullmatch(rf"GATE G{n}: (PASS|FAIL) \(\d+/\d+\)", last):
            problems.append(f"verify_g{n} did not run to a GATE line: {last!r}")
        elif not all(
            re.fullmatch(r"CHECK [\w-]+: (PASS|FAIL)|    - .*|GATE .*", ln)
            for ln in result.output.splitlines()
            if ln.strip()
        ):
            problems.append(f"verify_g{n} printed lines outside the CHECK/GATE format")
        else:
            print(f"    verify_g{n}: {last}", flush=True)
    return problems


ADR_STATUS = {
    "001": "superseded",
    "009": "superseded",
    "011": "accepted",
    "012": "accepted",
    "013": "accepted",
    "014": "proposed",
    "015": "accepted",
    "016": "accepted",
}


def adrs(repo: Path) -> Problems:
    problems = []
    for number, status in ADR_STATUS.items():
        files = sorted((repo / "docs/adr").glob(f"{number}-*.md"))
        if not files:
            problems.append(f"missing docs/adr/{number}-*.md")
            continue
        text = files[0].read_text(encoding="utf-8")
        lines = text.splitlines()
        heading = next((i for i, ln in enumerate(lines) if re.fullmatch(r"#+\s*Status\s*", ln.strip(), re.I)), None)
        if heading is not None:
            line = next((ln for ln in lines[heading + 1 :] if ln.strip()), "")
        else:
            line = next((ln for ln in lines if re.search(r"status", ln, re.I)), "")
        if status not in line.lower():
            problems.append(f"ADR {number}: status line {line.strip()!r} should say {status}")
    if (repo / "docs/adr/README.md").exists() is False:
        problems.append("missing docs/adr/README.md index")
    return problems


def human_pending(repo: Path) -> Problems:
    path = repo / "docs/HUMAN-PENDING.md"
    if not path.exists():
        return ["missing docs/HUMAN-PENDING.md"]
    text = path.read_text(encoding="utf-8")
    problems = []
    if not re.search(r"\*\*Updated:\*\* \d{1,2} Dec 2026 \(G0", text):
        problems.append("HUMAN-PENDING has no '**Updated:** <d> Dec 2026 (G0 …' line")
    changed = sh(["git", "log", "--format=%h", "8ae0728..HEAD", "--", "docs/HUMAN-PENDING.md"], repo)
    if not changed.output.strip():
        problems.append("HUMAN-PENDING.md not updated during G0")
    rows = [ln for ln in text.splitlines() if re.match(r"\| H-\d+", ln)]
    problems += [f"row without a status: {ln[:40]}" for ln in rows if not re.search(r"(⬜|🟡|✅)", ln)]
    return problems


# Constraints on G0 itself ---------------------------------------------------------------------------------------------


def gitleaks(repo: Path) -> Problems:
    result = sh(["gitleaks", "git", "--redact", "--no-banner", "--exit-code", "1", "."], repo, timeout=600)
    return [] if result.code == 0 else ["gitleaks found leaks", *tail(result.output)]


def guardrail_checks(repo: Path) -> Problems:
    return guardrails.all_problems(repo)


def forbidden_code(repo: Path) -> Problems:
    pattern = r"import StoreKit|import FoundationModels|\bClerk\b|SKPaymentQueue|LanguageModelSession"
    hits = grep_files(repo, ["ios/**/*.swift", "api/**/*.py"], pattern)
    problems = [f"{p.relative_to(repo)}:{n}: forbidden in the MVP: {ln}" for p, n, ln in hits]
    screens = grep_files(repo, ["ios/Packages/UsoolFeatures/Sources/**/*.swift"], r":\s*View\b")
    paths = [(p.relative_to(repo).as_posix(), n) for p, n, _ in screens]
    problems += [f"{rel}:{n}: feature screen before G3" for rel, n in paths if not rel.startswith(LESSON_RENDERER)]
    return problems


def privacy_docs(repo: Path) -> Problems:
    problems = missing(repo, ["docs/threat-model.md", "docs/privacy.md"])
    if problems:
        return problems
    threat = (repo / "docs/threat-model.md").read_text(encoding="utf-8")
    problems += [f"threat model does not reference SP-{n}" for n in range(1, 10) if f"SP-{n}" not in threat]
    privacy = (repo / "docs/privacy.md").read_text(encoding="utf-8")
    models = [
        "Profile",
        "LessonProgress",
        "CheckinAttempt",
        "ReflectionNote",
        "PrayerLogEntry",
        "DhikrLog",
        "HeartCheckin",
        "PrayerTimesCache",
        "RemoteCache",
        "NotificationSchedule",
    ]
    problems += [f"privacy.md does not list {name}" for name in models + MVP_TABLES if name not in privacy]
    return problems


CHECKS = [
    Check("layout", layout),
    Check("package-graph", package_graph_rule),
    Check("ios-build", ios_build, heavy=True),
    Check("ios-tests", ios_tests, heavy=True),
    Check("ui-tests", ui_tests, heavy=True),
    Check("domain-tests", domain_tests, heavy=True),
    Check("api-health", api_health, heavy=True),
    Check("api-tests", api_tests, heavy=True),
    Check("supabase-migrations", supabase_up, heavy=True),
    Check("supabase-rls", supabase_rls),
    Check("ci-workflows", ci_workflows),
    Check("swiftlint-rules", swiftlint_rules, heavy=True),
    Check("lint", lint, heavy=True),
    Check("tokens-exact", tokens_exact),
    Check("fonts", fonts),
    Check("primitives", primitives),
    Check("content-schema", content_schema, heavy=True),
    Check("content-extracted", content_extracted),
    Check("ct-11-parity", ct11_parity, heavy=True),
    Check("review-records", review_records),
    Check("tools-tests", tools_tests, heavy=True),
    Check("constraints", constraints_rows),
    Check("verify-scripts", verify_scripts, heavy=True),
    Check("adrs", adrs),
    Check("human-pending", human_pending),
    Check("privacy-docs", privacy_docs),
    Check("gitleaks", gitleaks, heavy=True),
    Check("guardrails", guardrail_checks),
    Check("forbidden-code", forbidden_code),
]


def main() -> None:
    main_for("G0", CHECKS)


if __name__ == "__main__":
    main()
