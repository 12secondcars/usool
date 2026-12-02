# ADR 003: islamicapi.com only from our server; key never in the client

## Status
Accepted (server now FastAPI, see 013)

## Date
29 Nov 2026

## Context
The founder has an islamicapi.com account. An API key shipped in an app binary can be extracted (ARCHITECTURE §1 driver 4).

## Decision
Only the API server calls islamicapi.com. The key lives in the server environment as `ISLAMICAPI_KEY`. The app talks to our own API, which validates the upstream response and caches it.

## Consequences
- No secret in the `.ipa`. gitleaks scans every PR and the built binary's strings (SP-1).
- The server can cache and normalise responses for many users. Whether islamicapi.com's terms allow that caching is open item H-07.
- The server became FastAPI, see [ADR 013](013-fastapi-backend.md).

## Alternatives considered
- **Call islamicapi.com directly from the app**: Leaks the key.
- **Compute everything on the device**: Kept as the offline fallback, see ADR 004. The API is the primary source because the founder chose it.
