# ADR 014: API hosting: one stateless container on a managed host (Railway preferred, Fly.io as fallback)

## Status
Proposed

## Date
1 Dec 2026

## Context
The API is stateless and ships as one container (Dockerfile in `api/`). A host must be chosen before staging.

## Decision
Proposed: Railway preferred, Fly.io as fallback. Josh picks the host (H-06, needed by 14 Dec 2026). Until then the API runs locally and in CI against `mock_upstream`. This ADR stays Proposed until he decides.

## Consequences
- A stateless container can move host without a data migration.
- Staging and production each get their own Supabase project (H-09).
- API deploys on merge to `main` after tests pass, staging first.

## Alternatives considered
- **Railway**: Preferred option.
- **Fly.io**: Fallback option.
- **Self-hosted**: More operations work than a small team can carry.
