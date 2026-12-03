# ADR 005: Qiblah computed on the device

## Status
Accepted

## Date
29 Nov 2026

## Context
The qiblah needs only coordinates and a compass heading. The prototype already proves the maths.

## Decision
Bearing and distance are great-circle calculations in `UsoolDomain`. Heading comes from CoreLocation. No network is involved.

## Consequences
- Works offline and sends nothing.
- Pure Swift, so it is tested with fixed fixtures (Toronto 54.6 degrees, 10,496 km).
- True heading needs location running, see the compass gotchas in CLAUDE.md.

## Alternatives considered
- **A server endpoint for the bearing**: Adds latency and sends coordinates for no benefit.
