# ADR 008: Analytics opt-in, anonymous, PostHog

## Status
Accepted

## Date
29 Nov 2026

## Context
The team needs funnel and activation numbers without identifying anyone. Religious affiliation is sensitive.

## Decision
PostHog, off until the user says yes, never identified, no person profiles, IP capture off, no session replay. Events are a typed Swift enum so a free-text property cannot be sent. The event list is in 10 Onboarding §6.

## Consequences
- Activation is measured only from opted-in users, plus App Store Connect analytics.
- No ATT prompt is needed (no tracking).
- The PostHog iOS SDK is a dependency that needs an ADR line when added (G2).

## Alternatives considered
- **No analytics**: Loses the activation measure the roadmap relies on.
- **Opt-out analytics**: Collects before consent.
