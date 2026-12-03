# ADR 017: Pinned versions

## Status
Accepted (1 Dec 2026)

## Date
1 Dec 2026

## Context
Reproducible builds and honest evidence need known tool versions. PRD §3 says to pin exact versions at project start and not upgrade during the MVP without an ADR.

## Decision
Versions in use on the development machine on 1 Dec 2026:

| Tool | Version |
|---|---|
| Xcode | 27.2 (build 27B52) |
| Swift | 6.4.2 (language mode 6, strict concurrency) |
| uv | 0.13.10 |
| supabase CLI | 3.5.0 |
| SwiftLint | 0.65.1 |
| gitleaks | 8.30.1 |
| Python (`api/`, `tools/`) | 3.13 (`requires-python >= 3.13` in `tools/pyproject.toml`) |
| iOS deployment target | 26.0 |
| iOS Simulator runtime | 26.5 (23F77) |

CI pins today (`.github/workflows/*.yml`): `actions/checkout@v7`, `astral-sh/setup-uv@v10.4.1`, gitleaks `v8.30.1` (container), runner `macos-26` with `/Applications/Xcode_26.6.app` selected, SwiftLint and xcbeautify from Homebrew (unpinned). Swift packages are pinned by `Package.resolved` and Python packages by `uv.lock`, both committed.

Open item: CI selects Xcode 26.6 while the local machine has Xcode 27.2, so local and CI compilers differ. Decide whether to align them (install 26.6 locally or move CI to 27.x when the runner image has it) before G0 closes. SwiftLint is also unpinned in CI and should be pinned to 0.65.1. Both belong to the orchestrator and `test-runner`.

No third-party Swift package is added in G0 (see ADR 012).

Third-party Swift code added in G1 (2 Dec 2026, decision and reasons in ADR 020):

| Library | Exact version | Licence | May be used by |
|---|---|---|---|
| Adhan Swift | 1.5.0 | MIT | `UsoolPlatform` only |
| Swift OpenAPI Generator | 1.14.4 | Apache-2.0 | Build tool for `make openapi` only; no Usool package |
| Swift OpenAPI Runtime | 1.13.4 | Apache-2.0 | `UsoolAPI` only |
| Swift HTTP Types | 1.8.0 | Apache-2.0 | `UsoolAPI` only |
| Swift OpenAPI URLSession | 1.4.0 | Apache-2.0 | `UsoolAPI` only (ADR 020 prefers an in-house transport) |

## Consequences
- Upgrades need an ADR line.
- Versions must be re-checked against the official docs when a dependency is added (source-driven-development).
- The Xcode mismatch above can hide compiler differences until it is resolved.

## Alternatives considered
- **Float on latest**: Builds change without a commit.
- **Pin only in CI**: Local results would not match CI.
