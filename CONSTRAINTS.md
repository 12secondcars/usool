# CONSTRAINTS.md · Usool quality bar

**Owner:** orchestrator with `test-runner` · **Written:** 1 Dec 2026 (G0-14) · **Source:** docs/13 QA Plan §2, AGENTS.md §6
**Frozen:** at the `g0-complete` tag. After that, `verify-g1` to `verify-g4` fail any diff to this file or to `tools/verify/**` (check `frozen-gates`).
**Approval:** the numbers below are copied from QA §2 unchanged and wait for Josh's one-time approval (HUMAN-PENDING H-20).

Every row is a floor, never a target to drift down to. "CI" rows name the workflow job and the script or check id that enforces them; "Perf job", "Sentry alert" and "Review" rows name who enforces them and where.

## 1. The bar

| Dimension | Threshold | Enforced | Check id | Where |
|---|---|---|---|---|
| Tests written first | Every PR's report names the failing test written before the change | Review | `review:tests-first` | code-reviewer, AGENTS.md §3.2 report |
| Domain logic coverage (`UsoolDomain`) | ≥ 95% lines | CI (`xccov`) | `domain-coverage` | `ios.yml` → `make test-ios`; `tools/verify/coverage.py` |
| UI components (`UsoolUI`) | Every variant has a `#Preview` and a snapshot; ≥ 80% lines | CI | `ui-coverage`, `primitives` | `ios.yml`; `tools/verify/coverage.py`, `tools/verify/verify_g0.py` |
| Overall app coverage | ≥ 70% lines | CI | `app-coverage` | `ios.yml`; `tools/verify/coverage.py` |
| API coverage (`api/app`) | ≥ 85% lines, ≥ 80% branches | CI (pytest-cov) | `api-coverage` | `api.yml` → pytest `--cov-fail-under`; `tools/verify/coverage.py` |
| Content tools coverage (`tools/`) | ≥ 85% lines | CI | `tools-coverage` | `content.yml`; `tools/pyproject.toml` `--cov-fail-under=85` |
| Disabled or skipped tests (`.disabled`, `XCTSkip`, `pytest.mark.skip`) | 0 | CI | `skipped-tests` | `guardrails.yml`; `tools/verify/guardrails.py` |
| New `// swiftlint:disable`, `# type: ignore`, `# noqa`, force unwraps outside tests | 0 without an approved exception comment linking an issue | CI | `suppressions` | `guardrails.yml`; `tools/verify/guardrails.py`; SwiftLint `force_unwrapping` |
| SwiftLint `--strict`, ruff, mypy `--strict` | 0 errors | CI | `lint` | `ios.yml`, `api.yml`, `content.yml` → `make lint` |
| Content validation errors | 0 | CI | `content-check` | `content.yml` → `make content-check` |
| Stale ReviewRecords on `main` | 0 | CI | `ct-9-reviews` | `content.yml` → `make content-check` (CT-9) |
| Em dashes in `content/` or `Localizable.xcstrings` | 0 | CI | `em-dashes` | `guardrails.yml`; `tools/verify/guardrails.py` |
| Colour literals or system font sizes outside `UsoolDesign` | 0 | CI (SwiftLint custom rules) | `swiftlint-rules` | `ios.yml` → `make lint`; `.swiftlint.yml` |
| Secrets in repo, history or the `.ipa` | 0 (gitleaks + strings scan) | CI | `gitleaks` | `gitleaks.yml`; `make secrets-scan` |
| App download size | ≤ 40 MB (App Store Connect estimate, or `.ipa` thinned size) | CI on release builds | `ipa-size` | release lane (G3-27); `tools/verify/verify_g4.py` |
| Launch to Opening first frame | ≤ 0.8 s on iPhone 11 class, release build | Perf job (`XCTApplicationLaunchMetric`) | `perf-launch` | perf job (G4); `tools/verify/verify_g4.py` |
| Opening → Today interactive | ≤ 3.0 s | Perf job (signposts) | `perf-opening` | perf job (G4); `tools/verify/verify_g4.py` |
| Lesson open | ≤ 300 ms | Perf job | `perf-lesson` | perf job (G4); `tools/verify/verify_g4.py` |
| Scroll (99 Names, longest lesson) | Hitch time ratio < 5 ms/s | Perf job (`XCTOSSignpostMetric.scrollDecelerationMetric`) | `perf-scroll` | perf job (G4); `tools/verify/verify_g4.py` |
| Prayer-time parity (device vs API) | ≤ 2 min for every prayer, every city in §4.5, compared as QA §4.5 defines: the API's whole-hour clock error removed first; ʿAsr exceptions only in the suite's named, pinned table of known API differences | CI (recorded fixtures) + nightly (live) | `prayer-parity` | `ios.yml` (UsoolPlatform parity suite); `tools/verify/verify_g1.py` |
| Qiblah bearing | ≤ 0.1° from reference values in §4.3 | CI | `qiblah-bearing` | `ios.yml` (QB suite); `tools/verify/verify_g1.py` |
| Crash-free sessions (beta, production) | ≥ 99.5% | Sentry alert | `crash-free` | Sentry alert rule (G1-38); reported in G4 launch readiness |
| Accessibility audit (`performAccessibilityAudit()`) | 0 issues on every screen | CI | `a11y-audit` | `ios.yml` → `make test-ui`; `tools/verify/verify_g2.py`, `verify_g3.py` |
| Snapshot regression vs approved baselines | 0 unapproved diffs | CI | `snapshots` | `ios.yml` → `make test-ios` (snapshot tests never record in CI) |

## 2. Per-PR and package coverage rules

Both rules are kept (G0-14):
- **Per PR:** changed lines covered ≥ 90% (AGENTS.md §6, checked in review from the coverage report).
- **Per package:** the package thresholds in §1 (`UsoolDomain` ≥ 95% lines, `UsoolUI` ≥ 80%, app ≥ 70%, `api/app` ≥ 85% lines and ≥ 80% branches, `tools/` ≥ 85%).

## 3. Exceptions

A suppression (`// swiftlint:disable`, `# type: ignore`, `# noqa`) is allowed only with a comment on the same line naming an approved exception issue, written as `exception: #<issue>`. `tools/verify/guardrails.py` rejects any suppression without one. Skipped and disabled tests have no exception route.

## 4. How to change a number

1. Open an ADR (`docs/adr/NNN-constraints-<topic>.md`) with the reason, the evidence, and the old and new number.
2. Josh approves the ADR in writing.
3. Change the number here in the same PR. Before `g0-complete` that's an ordinary PR; after it, the PR also has to say why the freeze is being lifted, because `frozen-gates` will fail and Josh merges it by hand.

Nobody lowers a number to get a build green. Fix the cause or report it.
