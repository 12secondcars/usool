# ADR 012: Module boundaries as local Swift packages

## Status
Accepted (1 Dec 2026)

## Date
1 Dec 2026

## Context
ADR 009 relied on lint rules. With Swift, the compiler can enforce boundaries, which suits parallel agent work.

## Decision
Eight local packages under `ios/Packages/`: UsoolDesign, UsoolUI, UsoolDomain, UsoolContent, UsoolData, UsoolAPI, UsoolPlatform, UsoolFeatures. Dependencies run one way: `app → UsoolFeatures → UsoolUI | UsoolDomain | UsoolAPI | UsoolData | UsoolContent | UsoolPlatform → UsoolDesign`. UsoolDomain imports only Foundation. UsoolUI depends only on UsoolDesign.

Dependency note: because snapshot testing uses an in-house harness, G0 adds no third-party Swift package. Any later package needs an ADR line first.

## Consequences
- A wrong import does not compile.
- Views never touch `ModelContext` or `URLSession`.
- More `Package.swift` files to maintain.

## Alternatives considered
- **Single app target with folders**: No compile-time enforcement.
- **Lint rules (ADR 009)**: Weaker, and superseded.
