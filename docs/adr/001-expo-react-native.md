# ADR 001: Expo + React Native + TypeScript for iOS and Android

## Status
Superseded by 011

## Date
29 Nov 2026

## Context
The first plan was one codebase for iOS and Android, built by a small team of agents and one human, shipping both stores together.

## Decision
Build the app with Expo, React Native and TypeScript for iOS and Android.

## Superseded
Superseded on 1 Dec 2026 by [ADR 011](011-native-ios-swiftui.md). The founder chose a native iPhone app first, with Android later. Nothing was built on this stack. The old decision stays here for history.

## Consequences
- Would have given one codebase for two platforms.
- Would have needed a cross-platform layer for location, heading, notifications, biometrics and accessibility, which the product leans on heavily.

## Alternatives considered
- **Native SwiftUI for iOS first**: Chosen later, see ADR 011.
- **Native Kotlin for Android**: Deferred to the later roadmap.
