# ADR 004: On-device calculation as the offline fallback for prayer times

## Status
Accepted (library now Adhan Swift)

## Date
29 Nov 2026

## Context
Reminders and the Prayer tab must work with no network, including on first launch (ARCHITECTURE §10).

## Decision
Prayer times are also calculated on the device. The app caches 30 days from the API; where a date is missing or the app is offline, it uses the calculation library on the device. The library is now Adhan Swift (Batoul Apps). A parity test keeps device times within 2 minutes of the API for the QA city set.

## Consequences
- Offline first launch still shows times, with a "Calculated on your phone" note.
- Two sources must agree. A gap over 5 minutes raises a Sentry warning with only the area key and method.
- High-latitude rules need tests (H-04 is open).

## Alternatives considered
- **API only**: Fails offline.
- **Device only**: Drops the founder's chosen source and the Hijri date from the API.
