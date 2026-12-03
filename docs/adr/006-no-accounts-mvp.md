# ADR 006: No accounts in the MVP; on-device storage is the source of truth

## Status
Accepted (store now SwiftData)

## Date
29 Nov 2026

## Context
Religious affiliation is sensitive data. The app should be fully usable with no identity (ARCHITECTURE §1 driver 3).

## Decision
No sign-in, no user identifiers. Progress, prayer log and notes live on the device. The store is now SwiftData with `VersionedSchema` and tested migrations. Accounts are optional and arrive in Phase 2 (ARCHITECTURE §12).

## Consequences
- Nothing user-identifying is stored on the server. No table holds who a user is (PRD §5.3).
- Losing the phone loses progress until Phase 2 sync exists. "Export my data" and "Reset progress" are in Settings.

## Alternatives considered
- **Required account**: Collects identity and religious affiliation for no MVP benefit.
- **Anonymous server-side profile**: Still an identifier.
