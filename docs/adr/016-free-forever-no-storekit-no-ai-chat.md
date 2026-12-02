# ADR 016: Free forever: no StoreKit, no in-app purchases, no subscriptions; no AI chat at launch

## Status
Accepted (1 Dec 2026)

## Date
1 Dec 2026

## Context
The app is Sadaqah on behalf of the Rehman family. A language model cannot guarantee religious accuracy, so reviewed content is the trust model.

## Decision
No StoreKit, payments, subscriptions or ads. No AI chat in the MVP. No model generates, summarises or rephrases religious content. A Phase 2 lesson finder using Foundation Models could only route to reviewed lessons by id and would need its own ADR and privacy review (ARCHITECTURE §6.3).

## Consequences
- Funding comes from outside the app (Roadmap §6).
- No payment data and no purchase-related SDKs.
- Users with questions are pointed to reviewed lessons and to teachers in their community.

## Alternatives considered
- **Subscriptions or donations in the app**: Conflicts with Sadaqah and App Review's rules on donations.
- **AI chat**: Cannot guarantee accuracy of religious answers.
