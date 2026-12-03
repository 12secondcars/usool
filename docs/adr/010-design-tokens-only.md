# ADR 010: Design tokens as the only source of colour and spacing values

## Status
Accepted

## Date
29 Nov 2026

## Context
The prototype is the visual source of truth. Hard-coded values drift.

## Decision
Colours, fonts, spacing, radii and motion come from `UsoolDesign` only. SwiftLint custom rules reject `Color(red:`, hex literals, `.font(.system(size:` outside tokens and font sizes under 12. Small green text uses #007A00 and small gold text #7A6635 for contrast.

## Consequences
- Visual changes happen in one place.
- Snapshot tests need the bundled fonts, so a system font in snapshots is not allowed.
- Lint rules are a CI gate and must not be disabled to get to green.

## Alternatives considered
- **Per-view styling**: No guarantee of fidelity to the prototype.
