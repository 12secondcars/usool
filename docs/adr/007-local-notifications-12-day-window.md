# ADR 007: Local notifications only, rolling 12-day window

## Status
Accepted

## Date
29 Nov 2026

## Context
Prayer reminders must work offline and without a push server. iOS allows 64 pending local notifications.

## Decision
Only local notifications are used. The app schedules 12 days x 5 prayers = 60, rebuilt on location, method, school, preference or time zone change and once a day at first open. Authorization is asked only from the reminders prompt.

## Consequences
- No device tokens, no push server, nothing to store or leak.
- Nothing new may be added to the schedule without changing the window (limit 64).
- A time zone change must trigger a reschedule.

## Alternatives considered
- **Remote push**: Needs device tokens and a server, which conflicts with the privacy driver.
- **A longer window**: Would exceed the 64 limit.
