# ADR 011: Native iOS only: SwiftUI, Swift 6, iOS 26+. Android later

## Status
Accepted (1 Dec 2026)

## Date
1 Dec 2026

## Context
The founder chose a native iPhone app first. Native gives first-class location, heading, haptics, notifications, biometrics and accessibility, and one platform done well is better than two.

## Decision
Build a native iPhone app with SwiftUI and Swift 6 (strict concurrency), deployment target iOS 26.0. Android is Phase 3 and will reuse the API, content pack and JSON Schema (ARCHITECTURE §12). The app stays free (see [ADR 016](016-free-forever-no-storekit-no-ai-chat.md)).

## Consequences
- iPhone XS and XR are excluded. This is accepted.
- iOS 26 runs on iPhone 11 and later and the iPhone SE 2nd generation and later.
- Swift Testing, snapshot tests and XCUITest replace the Expo test tools.
- Pinned tools are in [ADR 017](017-pinned-versions.md).

## Alternatives considered
- **Expo + React Native (ADR 001)**: Superseded by this decision.
- **Lower deployment target**: Rejected to keep the newest platform APIs.
