# ADR 013: FastAPI + Pydantic v2 + slowapi replaces Supabase Edge Functions; Supabase keeps Postgres (RLS on every table) and Storage

## Status
Accepted (1 Dec 2026)

## Date
1 Dec 2026

## Context
The founder chose Python for the backend. Every upstream islamicapi.com response should be validated with typed models, and the API should be easy to test with pytest.

## Decision
A FastAPI server (uvicorn, Pydantic v2, slowapi, httpx, SQLAlchemy 2 async) replaces Edge Functions. Supabase keeps Postgres with RLS enabled on every table and no policies for `anon` or `authenticated` in the MVP, plus Storage for correction packs. The OpenAPI document is the contract and `UsoolAPI` is generated from it. Routes are public, per-IP rate limited (IP in memory only) and never log coordinates.

## Consequences
- An unexpected upstream shape returns 502, never a guess.
- The server's database role is the only way into Postgres.
- A host is needed, see [ADR 014](014-api-hosting.md).
- Python dependencies are pinned by `uv.lock`.

## Alternatives considered
- **Keep Supabase Edge Functions**: Not the founder's chosen stack; weaker typing of upstream payloads.
- **A different Python framework**: FastAPI gives OpenAPI generation for free.
