# ADR 009: Monorepo with lint-enforced module boundaries

## Status
Superseded by 012

## Date
29 Nov 2026

## Context
One repo holds app, API, content and tools. Boundaries between modules had to stop agents colliding.

## Decision
A monorepo with module boundaries enforced by lint rules (the approach for the Expo stack).

## Superseded
Superseded on 1 Dec 2026 by [ADR 012](012-local-swift-packages.md). The monorepo itself stays; only the enforcement mechanism changed, from lint rules to the Swift package graph.

## Consequences
- One repo and one PR flow remain.
- A wrong import is now a compile error rather than a lint finding.

## Alternatives considered
- **Separate repos**: More coordination for one human and several agents.
