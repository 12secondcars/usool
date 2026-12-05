# ADR 021: The frozen G0 `api-health` check starts the API with the mock upstream

## Status
Accepted (5 Dec 2026). Josh chose this option in chat ("Fix in the gate") and approved the merge in chat the same day ("Approve, merge them"). The change lifts the `g0-complete` freeze on one file (CONSTRAINTS.md §4). On his instruction the orchestrator merged the branch and moved the tag.

## Date
5 Dec 2026

## Context
- `tools/verify/verify_g0.py::api_health` starts `uv run uvicorn app.main:app` in `api/` with the caller's environment and waits 60 s for `GET /health` to answer 200. Its own comment says it runs "the same app `make api` serves".
- `make api` runs `USOOL_UPSTREAM=mock uv run uvicorn app.main:app --reload`.
- Since G1-21 (commit `3e55841`, 2 Dec 2026) `Settings.from_env` raises `ConfigError` at startup when `ISLAMICAPI_KEY` or `DATABASE_URL` is missing, unless `USOOL_UPSTREAM=mock`. That is deliberate: a production server with no key must not look alive.
- The gate runs with neither variable set (the key exists only in the API server's environment, CLAUDE.md rule 3), so the server exits at startup and the check reports "API did not answer on /health within 60 s". `make verify-g1` reruns the G0 gate, so `earlier-gates` fails too.
- The other way to clear the check was to let the server start unconfigured, answer `/health`, and return 503 on data routes. That needs no gate change but weakens the fail-fast start. Josh chose the gate change.

## Decision
The check passes `USOOL_UPSTREAM=mock` to the server it starts, as `make api` does. Nothing else in the check changes: same command, same port handling, same 60 s deadline, same requirement of HTTP 200 from `/health`.

```diff
+import os
…
         cwd=repo / "api",
+        env={**os.environ, "USOOL_UPSTREAM": "mock"},  # as `make api` sets it; without it the app refuses to start
         stdout=subprocess.DEVNULL,
```

No number in CONSTRAINTS.md changes. No check is removed, skipped or loosened.

## Why the freeze is lifted
The check was written before the server had a fail-fast start, and it already claimed to run what `make api` runs. The amendment makes that claim true. It does not make any failing behaviour pass: the server's refusal to start without a key is kept and stays covered by the API tests (`api/tests/test_settings_and_startup.py`).

## Evidence
Run in a separate worktree on 5 Dec 2026, with `USOOL_UPSTREAM`, `ISLAMICAPI_KEY` and `DATABASE_URL` unset in the caller's environment.

| | Result of `api_health(REPO)` |
|---|---|
| Before the change | `['API did not answer on /health within 60 s']` |
| After the change | `GET /health → HTTP 200 {"status":"ok","version":"0.1.0"}`, no problems reported |

`ruff check` and `mypy --strict` are clean on `tools/`. The gate's own tests (`tools/verify/tests`) pass.

## Consequences
- `frozen-gates` fails on any branch that carries this change until `g0-complete` is moved to a commit that includes it. That is the intended signal that a person merged it.
- `api-health` proves the app boots and serves `/health` in mock mode. It does not prove a production configuration starts. That is checked at deploy time (ADR 014), not by this gate.
- This ADR covers the fifth item of H-29 only. The other four (`content-extracted` 47 against 49, `forbidden-code` against the lesson renderer, `domain-coverage` target name, ST-5 already handled by ADR 020) are still open in `docs/HUMAN-PENDING.md`.
