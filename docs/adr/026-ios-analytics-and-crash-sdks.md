# ADR 026: iOS crash reporting and opt-in analytics: Sentry and PostHog, how they come in, how they are configured, and the `UsoolPlatform` protocols

## Status
Accepted in part (14 Dec 2026). Drafted by schema-architect. Josh accepted the main proposal in chat the same day ("Yes, accept it", to: Sentry through its binaries package and our own typed analytics client in place of the PostHog SDK). Still open with him (H-41): how the Sentry package comes in (amend ST-5 for the one remote package, or commit the signed zip), crash reports and consent, regions and IP settings, the event buckets, `school`, the drift warning's area key, and `permission_prompted`. No package is added and no live transport is switched on until those are answered. Original status line: Proposed (14 Dec 2026). Privacy gate: `code-reviewer`. Josh accepts, amends or rejects it; §2, §3.4 and the open questions at the end need his answer before G2-24 adds a package or a live transport. This ADR adds no dependency and no code.

Updated 17 Dec 2026 to match the merged code (G2-23 to G2-62); no decision changed. §3.1, §3.2 and §6 now describe what `b79af24` built in `ios/Packages/UsoolPlatform/Sources/UsoolPlatform/`; source [P16] is added. Nothing in H-41 is answered or changed here.

## Date
14 Dec 2026

## Context
- G2-24 (opt-in analytics and scrubbed crash reporting) may not add a Swift package without an ADR line (CLAUDE.md, "How to work"; ADR 012; ADR 017). ADR 008 chose PostHog: off until the user says yes, never identified, no person profiles, IP capture off, no session replay, events as a typed Swift enum. ARCHITECTURE §2, §7 and §9 and PRD §3 and §8 name the PostHog iOS SDK and sentry-cocoa.
- The G2 gate (`tools/verify/verify_g2.py`, check `platform-protocols`) looks for a `struct`, `class`, `enum`, `protocol` or `actor` named `AnalyticsClient`, `CrashReporter`, `Haptics`, `NetworkMonitor` and `Biometrics` in `ios/Packages/UsoolPlatform/Sources/**/*.swift` (`tools/verify/phase.py`, `swift_types`).
- The frozen package-graph check ST-5 (`tools/verify/package_graph.py`) fails on any `.package(url:)` in `ios/Packages/*/Package.swift`. ADR 020 met it by vendoring source and left open whether Josh would rather allow exact remote pins.
- Two merged hooks already promise reports to Sentry: `StoreOpenFailure` in `UsoolData` (`UsoolStoreOpener.swift`: "Holds an error domain and code only, never a path or user data, so it can be sent to Sentry as it is"; ARCHITECTURE §10) and the release-build `UnknownBlockPolicy.skip` in `UsoolContent` (`ContentDecoding.swift`: "the app wires to a Sentry breadcrumb").
- Religious affiliation is sensitive personal data (CLAUDE.md rule 2; `docs/threat-model.md` asset A1). The fact of using Usool can reveal it.
- Every claim below about an SDK, Apple or SwiftPM carries a source tag; the sources are listed at the end, all read on 14 Dec 2026. Two throwaway SwiftPM packages outside the repository were resolved the same day with Swift 6.4.2 (Xcode 27.2) to see what SwiftPM downloads and pins [X1]; nothing was built, and nothing was added to Usool.

## Decision

### 1. Packages and exact versions

| | PostHog iOS SDK | Sentry Cocoa SDK |
|---|---|---|
| Repository | `github.com/PostHog/posthog-ios` | `github.com/getsentry/sentry-cocoa` (source and binaries) and `github.com/getsentry/sentry-apple-binaries` (Sentry's binaries-only package: same release, same artifact) [S2, S15] |
| Current stable release | **4.5.7**, published 14 Dec 2026 16:53 UTC, commit `bbdafdaadeb9374c0d8ffe704362eaf1e93e0c59` [P1, X1]. Its note: "No SDK runtime changes" (packaging); 4.5.6, earlier the same day, changed feature-flag exposure events. Eight releases between 8 and 14 Dec [P1] | **9.37.0**, published 9 Dec 2026 17:19 UTC; sentry-cocoa commit `4053467f0f37ed29ca8ba8c8e7e00775d10a2966`, sentry-apple-binaries commit `62e6723315039a7a7e210367befc3ab227d55d33` [S1, S2, X1] |
| Minimum iOS | 15 (`Package.swift` line 7) [P2] | 15 [S2, S3] |
| Swift tools version | 6.2 (line 1); PostHog's page: "Xcode 26 or later" [P2, P9] | sentry-cocoa: 6.0, with `Package@swift-6.1.swift` and `Package@swift-6.2.swift`, so Xcode 26.6 and 27.2 read the 6.2 manifest; sentry-apple-binaries: 6.0 [S2, S3] |
| Language mode of the SDK's own code | Swift 5 (`swiftLanguageModes: [.v5]`, line 150) [P2] | Swift 5; the binary's `.swiftinterface` says `-swift-version 5`, compiler "Apple Swift version 6.1.2" [S3, S5] |
| Licence | MIT (PostHog, 2023), with MIT (Sentry, 2015) for files derived from sentry-cocoa [P3] | MIT (Sentry, 2015), both repositories [S2, S4] |
| Its own dependencies | `OHHTTPStubs` (`from: "9.0.0"`), used only by PostHog's test targets, so a consumer neither fetches nor pins it [P2, SPM1, X1]. Copied into its repository: `libwebp` (session replay) and `PHPLCrashReporter` with a bundled `protobuf-c` (crash capture), compiled only with the package traits `SessionReplay` and `CrashReporting`, which are on by default (lines 22 to 35) [P2, P1] | None remote. sentry-cocoa has a local test package. The product used here (`Sentry-Static`) is the binary target `Sentry.xcframework.zip` (static) plus `SentryCppHelper`, an empty Swift file whose target only links `libc++` [S2, S3] |
| Swift 6 strict concurrency | A `PostHogSwift6Tests` target "Compiles in Swift 6 language mode to check the public API the way a Swift 6 app sees it" (Package.swift line 139); `BeforeSendBlock` is `@Sendable` [P2, P4] | No release note claims Swift 6 support beyond "Make SentryId Sendable" (searched the 9.37.0 CHANGELOG for "strict concurrency" and "Sendable"). Option callbacks such as `beforeSend` are plain blocks that Sentry calls on its own queues. `SentrySDK.start` is to be called on the main thread [S1, S6] |
| iOS 26, Xcode 26.6 (CI), Xcode 27.2 (this Mac) | Needs Xcode 26 or later. Recent notes mention iOS 26 only for session replay masking (4.5.4) [P1]. Not compiled here | The 9.37.0 static XCFramework was built with Xcode 16.4 (`DTXcode` 1640, build 16F6) against the iOS 18.5 SDK and ships `.swiftinterface` files from Swift 6.1.2, which newer compilers read. 9.36.1 fixed a source build with a Swift 6.4 toolchain and the Xcode 26 SDK; an iOS 26 crash in frame tracking was fixed in 9.16 (#7943); session replay masking under Liquid Glass is discussed in 9.x notes (replay stays off here) [S1, S5]. Not compiled here |

Unverified until G2-24's first build: that either SDK compiles and links in Usool under Swift 6 language mode on Xcode 26.6 and on Xcode 27.2.

### 2. How they come in

What SwiftPM actually fetches, measured with the probes [X1]:
- **`sentry-cocoa` 9.37.0** declares seven binary targets, and SwiftPM downloaded all seven although only `Sentry` was asked for: about 915 MB of zips (sizes from the release page [S1]), 3.4 GB once extracted, plus a git clone; 177 s on this connection. The compile-from-source product (`SentrySPM`, which Sentry's page calls "recommended" [S15]) lives in the same manifest, so it would download the same 915 MB (inferred from the same run, not run separately), then compile 1,196 source files; and at 9.37.0 none of its targets declares the SDK's privacy manifest as a resource (the source targets exclude `Resources`) [S3].
- **`sentry-apple-binaries` 9.37.0** declares two binary targets, the same static `Sentry.xcframework.zip` with the same checksum and `SentryObjC-Static`: about 133 MB downloaded, 572 MB extracted, a 200 KB clone [S2, X1].
- **`posthog-ios` 4.5.7** with `traits: []`: one source package, no binary artifacts; `Package.resolved` pins only `posthog-ios` [X1].

**Sentry: a remote SwiftPM package with an exact pin. Recommended.**
- `ios/Packages/UsoolPlatform/Package.swift` gains `.package(url: "https://github.com/getsentry/sentry-apple-binaries", exact: "9.37.0")`, and the `UsoolPlatform` target depends on `.product(name: "Sentry-Static", package: "sentry-apple-binaries")`. The module is `Sentry`. Only `Sources/UsoolPlatform/Crash/` imports it, as `internal import Sentry` (as `AdhanPrayerCalculator` imports `Adhan`), so no other package can call the SDK. No other Usool package may depend on it.
- It is pinned four ways: `exact:` in our manifest; the revision `62e6723315039a7a7e210367befc3ab227d55d33` in the committed `Package.resolved`; the SHA-256 `93ce95ade665fa27cc05c9b3e644cc4c9c599b39aaa49dae5b9b79041db30126` of the zip in Sentry's manifest, which SwiftPM checks on download (recomputed here from the release asset: it matches) [S2, S5]; and Apple code signing: the XCFramework is signed "Apple Distribution: GetSentry LLC (97JCY7859U)", timestamped 9 Dec 2026, and `codesign --verify --deep --strict` passes [S5]. Apple: "When you adopt a new version of a third-party SDK in your app, Xcode will validate that it was signed by the same developer" [A1].
- Why not vendored as in ADR 020: Sentry's crash handler is 1,196 Objective-C, C, C++ and Swift files over six internal targets with header-path settings [S3]. A source copy would be a diff nobody can review at each upgrade and would need the privacy manifest added by hand. The signed zip could be committed instead (`.binaryTarget(name:path:)` accepts an archive [SPM2]); ST-5 would pass unchanged, but every upgrade would add about 84 MiB to the repository's history (GitHub warns above 50 MiB and blocks files above 100 MiB [G2]) and Dependabot would not see it. **That is the fallback if Josh does not want to amend ST-5.**
- Why not `sentry-cocoa` itself: the same artifact for 915 MB and 3.4 GB on every cold CI cache.
- A remote `.binaryTarget(url:checksum:)` written into `UsoolPlatform` itself would fetch only the 88 MB zip and would pass ST-5 as written, because ST-5 only matches `.package(url:)`. Rejected for the reason ADR 020 rejected hiding a URL from ST-5: the gate would pass while a remote artifact is fetched.

What that changes:
- **ST-5 must be amended.** `package_graph.py` gets an allowlist of exactly one remote package, `https://github.com/getsentry/sentry-apple-binaries` with `exact:`, in `UsoolPlatform` only. Any other `.package(url:)`, and any `.binaryTarget(url:)`, still fails; `test_remote_package_fails` keeps passing and a new test covers the one allowed URL. This is a gate amendment under CONSTRAINTS §4 (owner `test-runner`, an ADR like 021, 022 and 024; Josh merges it by hand because `frozen-gates` fails).
- **CI needs the network when it resolves packages** (github.com and its release downloads), about 133 MB on a cold cache. `make ios`, `make test-ios` and `make test-ui` pass `-onlyUsePackageVersionsFromResolvedFile` and a fixed `-clonedSourcePackagesDirPath` (both listed by `xcodebuild -help` in Xcode 27.2 on this Mac; not checked on Xcode 26.6) [X2], and `ios.yml` caches that folder keyed on `Package.resolved` (a new pinned action; `test-runner`). The `Package.resolved` to commit is the Xcode project's, `ios/Usool.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved`.
- **Dependabot** gets a `swift` entry (supported for version and security updates; "Non-declarative manifests are not supported", which our manifests are not) [G1]. A Dependabot PR is a proposal: each upgrade still needs an ADR line, a re-read of the privacy manifest and of every option default in §3.2, and `code-reviewer`'s privacy gate.
- **Supply-chain risk accepted:** Sentry's GitHub releases and the `sentry-apple-binaries` repository become part of every build. The checksum and the signature narrow that to "Sentry itself publishes a bad release"; the exact pin and reviewed upgrades narrow it further.

**Analytics: no PostHog SDK. A typed client in `UsoolPlatform` posts events to PostHog's documented capture API. Recommended.** ADR 008 is met as written (it chose PostHog, the service). Nothing is added and ST-5 is untouched. The reasons are in PostHog 4.5.7's own source:
1. `setup` always fetches `/array/<project token>/config` from PostHog, opted out or not ("Remote config is always loaded") [P5, P8]. The SDK could only be set up after the user says yes.
2. Reset cannot fully rotate the identity (H-32). `reset()` makes a new anonymous id, but the SDK keeps `posthog.deviceId` ("persists across `identify()` and `reset()` calls", seeded from the first anonymous id), and `reset()` itself reloads feature flags, sending the new `distinct_id` and the old `$device_id` in one request [P6, P7, P8].
3. Opting out does not stop queued events. PostHog's page: events already queued "can still be sent to PostHog after the user opts out"; `close()` "Starts sending queued events" [P10, P6].
4. Ten features that collect or send something, or make that possible, are on by default and would each have to be turned off, and re-checked at every upgrade: application lifecycle events, screen views, rage clicks, surveys, registering the APNs token with PostHog, push-open capture, feature-flag preload, `$feature_flag_called` events, default person properties for flags, and method swizzling [P4, P14].
5. Every event carries device context that `beforeSend` would have to strip: `$timezone` (for example `America/Toronto`), `$locale`, `$app_language`, `$network_wifi`, `$network_cellular`, screen size, device model, OS, TestFlight and sideload flags, bundle id, SDK name and version [P11].
6. It would still need the ST-5 amendment or about 190 vendored files [P2].

The client (§3.1, Option A) is a `URLSession` POST of typed events to PostHog's batch endpoint with the public project token, a random `distinct_id`, `$process_person_profile: false` and `$geoip_disable: true` [P10, P12]. If Josh prefers the SDK, §3.1 Option B gives its pin and configuration.

### 3. Privacy configuration

#### 3.1 Analytics

**Option A (recommended): the typed client.** As built (`PostHogAnalyticsClient`, `Analytics/`), it builds the batch body and hands it to a `RequestSending`; it makes no network call itself, and no live sender exists yet (H-41 (12)).

| Requirement | How |
|---|---|
| Opted out until the user says yes | The client starts `.optedOut`. No request, no file and no id exist until `setConsent(.optedIn)`; `track(_:)` drops events until then. It stores no consent of its own: the app reads `SettingsRepository.analyticsOptIn` (UsoolData, default false) at launch and passes it and every later change |
| Opting out | Deletes the in-memory queue and the anonymous id at once. Nothing queued is sent afterwards. Opting in again starts with an empty queue and a new id |
| Never identified, no person profiles | There is no identify, alias, group or register call. Every event carries `$process_person_profile: false` [P12] |
| No IP, no GeoIP | Every event carries `$geoip_disable: true` [P10]. PostHog's project setting "IP data capture configuration" (Settings, Project, General) is set to discard (H-11) [P10] |
| No session replay, no autocapture of screen names or text, no advertising id | The client captures nothing by itself; only `track(_:)` sends. No IDFA, no ATT prompt |
| What is still sent | Per event: the name and exactly its 10 Onboarding §6 properties (§6 below), `distinct_id`, `timestamp` (ISO 8601 in UTC, with fractional seconds), `$process_person_profile`, `$geoip_disable`. Per request: a JSON body with `api_key` (the project token), `historical_migration: false` and `batch` [P12, P16], and the headers iOS adds itself (`User-Agent` with app name and build, CFNetwork and Darwin versions; `Accept-Language`), as for the Usool API (`docs/privacy.md` §1.3). No library name, OS, device model, locale or time zone. PostHog still sees the connection's IP address at the network level |
| Anonymous id | A random UUID (`UUID().uuidString`) made at opt-in and **kept in memory only, so each launch is a new anonymous id**. This is H-41 (10)'s default, as built; the earlier text here ("kept in the app's settings while opted in") waits on Josh's answer to H-41 (10). Opting in twice keeps the same id. `resetAnonymousID()` (Reset progress, DB-5) makes a new one and drops the queue; consent is kept (H-32). While opted out it creates nothing |
| Queue | In memory only, at most 100 events (the oldest go first), sent in batches of at most 20: by itself when 20 are waiting, and on `flush()` (`AnalyticsFlushing`, kept apart from `AnalyticsClient` so features cannot call it), which the app is to call when the scene goes to the background (not wired in the app target yet). There is no flush at opt-in: the queue is empty then. A request that fails is dropped, not retried, and the batches after it in that flush are dropped too. Opting out or resetting the id during a flush stops the batches not yet handed to the sender; a request already handed over cannot be recalled and may still go out, under the old id. Events not sent before the app ends are lost; nothing is written to disk |
| Transport | `RequestSending` (`send(_ request: AnalyticsRequest) async throws`): the URL and the JSON body, nothing else. Tests use `RecordingRequestSender`. The live sender is not built (H-41 (12)); when it is, it is an `actor` with an ephemeral `URLSession` (no cookie store, URL cache or credential store) and no headers beyond the content type, as `UsoolAPIClient` does (`docs/privacy.md` §1.3) |
| Host | `AnalyticsRegion` (`europe`, `unitedStates`) has no default: the build passes the one Josh picks when he creates the project (H-11, H-41 (4)). EU `https://eu.i.posthog.com/batch/` or US `https://us.i.posthog.com/batch/` [P12, P16]. Recommended: EU (ARCHITECTURE §7 aims at GDPR-grade practice). `/batch/` is a legacy route that PostHog still supports and will retire at a date to be announced; moving to capture v1 is an ADR line and a privacy gate (H-41 (9), (12)) [P16] |
| No key | `AnalyticsConfiguration(projectToken:region:)` is nil for a missing or blank token, and `AnalyticsClients.make(configuration:sender:appVersion:)` then returns `NoOpAnalyticsClient`, which never makes a request (§3.3). The configuration's description never prints the token |

**Option B (only if Josh prefers the SDK): posthog-ios 4.5.7.** `.package(url: "https://github.com/PostHog/posthog-ios", exact: "4.5.7", traits: [])` in `UsoolPlatform` (needs the same ST-5 allowlist; an empty trait set turns off the default traits [SPM3], so session replay, PostHog's crash reporting and surveys are not compiled at all). Revision `bbdafdaadeb9374c0d8ffe704362eaf1e93e0c59` [X1]. Option names from `PostHogConfig.swift` at 4.5.7 [P4] unless noted:
- `PostHogSDK.shared.setup(_:)` is called only after consent, never before (reason 1 above), then `optIn()` (a persisted opt-out from an earlier session wins over `optOut`, lines 251 to 258). On opt-out: `optOut()`, then `close()`. Residual: up to `flushAt` queued events may still go [P10, P6]; set `flushAt = 1`.
- `personProfiles = .never` ("All events are sent with the `process_person_profile: false` option") [P15]; never call `identify`, `alias`, `group` or `register`.
- `disableGeoIp = true` (default false); IP as in Option A (project setting).
- `enableSwizzling = false`, `captureScreenViews = false`, `captureApplicationLifecycleEvents = false`, `captureElementInteractions = false`, `captureSwiftUIElementInteractions = false`, `captureAutocaptureElementText = false`, `rageClickConfig.enabled = false` [P14], `surveys = false`, `sessionReplay = false`, `errorTrackingConfig.autoCapture = false` (default false) [P14], `capturePushNotificationSubscriptions = false`, `capturePushNotificationOpened = false`, `preloadFeatureFlags = false`, `sendFeatureFlagEvent = false`, `setDefaultPersonProperties = false`, `reuseAnonymousId = false` (default), `debug = false`. Never set `tracingHeaders`: it adds `X-POSTHOG-DISTINCT-ID` to requests to the hosts listed.
- `setBeforeSend` with an allowlist: drop any event whose name is not one of §6's, and strip every property not in that event's schema except the control fields. `beforeSend` runs after the device context is merged (`PostHogSDK.swift` line 2145), so it can remove `$timezone` and the rest [P6].
- Advertising id: "The SDK doesn't collect the IDFA" [P9].
- Still sent: the request's `User-Agent` is `posthog-ios/4.5.7` [P8]; `reset()` sends the kept `$device_id` (reason 2), so H-32 is only partly met.

#### 3.2 Crash reporting: Sentry 9.37.0 options

Names and defaults are from `Sources/Swift/Options.swift` at 9.37.0 (line numbers in brackets) [S6] unless noted; Sentry's options page gives the same defaults for the ones it lists [S13].

| Option | Default | Usool | Why |
|---|---|---|---|
| `dsn` | none | From the build setting (H-11); without it `SentrySDK.start` is never called | §3.3 |
| `sendDefaultPii` (339) | false | false | With false the SDK reports `infer_ip: never` [S7]. The option's own comment says Sentry may still use the connection IP unless the project setting "Prevent Storing of IP Addresses" is on, so that setting is on too (H-11). Sentry's data page: "By default, the Sentry SDK doesn't send the user's IP address" [S14] |
| `enableCrashHandler` (82) | true | true | The point of the SDK |
| `enableMemoryIntrospection` (148) | false | false, set explicitly | When on, strings near the stack pointer go into the crash report: "may include sensitive data in memory" (note text, SP-5) |
| `attachScreenshot` (398), `attachViewHierarchy` (416) | false, false | false, false | Screens and view trees can show notes |
| `reportAccessibilityIdentifier` (423) | true | false | |
| `sessionReplay.sessionSampleRate`, `sessionReplay.onErrorSampleRate` | 0, 0 [S16] | 0, 0 | No replay |
| `enableSwizzling` (614) | true | false | Turns off touch and navigation breadcrumbs, UIViewController, HTTP and file I/O instrumentation, and the `sentry-trace` header on outgoing requests |
| `enableAutoBreadcrumbTracking` (711), `enableNetworkBreadcrumbs` (169) | true, true | false, false | |
| `maxBreadcrumbs` | 100 | 0 | No breadcrumbs at all. `docs/privacy.md` §3's "Breadcrumbs (screen names, no text input)" row goes |
| `beforeBreadcrumb` (222) | none | returns nil | Belt and braces |
| `enableCaptureFailedRequests` (745) | true | false | Would report the Usool API's 5xx responses |
| `tracePropagationTargets` (732) | every URL | empty | Would add `sentry-trace` and `baggage` headers to Usool API requests |
| `tracesSampleRate` (552) | 0 | 0 | No tracing. Also false: `enableAutoPerformanceTracing` (354), `enableUIViewControllerTracing` (390), `enableUserInteractionTracing` (430), `enableNetworkTracking` (506), `enableFileIOTracing` (527), `enableCoreDataTracing` (626). `configureProfiling` is not set |
| `enableAppHangTracking` (687) | true, deprecated | false | Fewer events; deprecated in favour of MetricKit |
| `enableWatchdogTerminationTracking` (312) | true | true | Out-of-memory and watchdog kills are crashes to the user |
| `enableMetricKit` (783) | false | false | |
| `enableAutoSessionTracking` (302) | true | Josh, §3.4 | A session carries the installation id |
| `enableLogs` (214), `enableMetrics` (918), `sendClientReports` (662) | false, true, true | false, false, false | |
| `enableScopePersistence` (370) | false in v9 | false | |
| `cacheDirectoryPath` (818) | the Caches folder | A folder of our own inside Caches | So `forgetInstallation()` can delete it, and with it the `INSTALLATION` file (H-32) [S10] |
| `beforeSend` (176) | none | `CrashScrubber.scrub`, below | SP-5 |
| `beforeSendTransaction`, `beforeSendSpan`, `beforeSendLog`, `beforeSendMetric` | none | Drop everything | Only crashes and §6 diagnostics leave the phone |
| `beforeCaptureScreenshot`, `beforeCaptureViewHierarchy` | none | Return false | Belt and braces |
| `environment`, `releaseName` | "production"; bundle id, version and build | Per build configuration; default release | Grouping |

**The scrubber (SP-5) keeps a field only when the value has the field's declared shape** (`CrashScrubber.scrub(_:build:)`, `CrashTextShape`, `CrashContextShape`, `CrashPath`). It cannot know what a note says, so it never asks whether a value looks like a note. It keeps a value only when it is the kind of value the field is for, and it builds a new event, so a field it does not name is never copied. Every shape is ASCII only and matched against the whole string. A coordinate check (`holdsCoordinates`) then runs on every kept string as a backstop. What it keeps:
- event id (32 lower-case hex digits), timestamp (a date from 2017 to 2100, cut to whole seconds), level (`fatal`, `error`, `warning`, `info`, `debug`), platform `cocoa`
- release (`<this build's bundle id>@<version>`, with an optional `+<build>` of up to 10 digits; the bundle id is passed in as `CrashBuildIdentity`, and the version may be an earlier one of this app), dist (up to 10 digits), environment (`production`, `staging`, `development`, `testflight`, `debug`)
- SDK name `sentry.cocoa` and the pinned version `9.37.0`
- exception type (an identifier of up to 100 characters with no run of more than 4 digits, or one of the SDK's fixed titles `C++ Exception`, `Mach Exception`, `Signal Exception`, `Unknown Exception`; else "Unknown")
- mechanism type, from the closed list `mach`, `signal`, `nsexception`, `cpp_exception`, `watchdog_termination`, and the mechanism's `handled` and `synthetic` flags
- each frame's instruction address (`0x` and 1 to 16 lower-case hex digits; a frame without one is dropped) and `in_app` flag
- thread id (0 to 1,000,000) and crashed flag
- the debug images that a kept frame points into (type `macho`, UUID, address, size), so the list of every loaded image does not leave the phone
- `code_file` only as `Usool.app/...` (cut to start at the bundle), `/System/Library/...` or `/usr/lib/...`, with letters, digits and `_ . + -` in each part
- context `os`: name (`iOS`, `iPadOS`), version (iOS 26 or later) and build
- context `device`: model, model id, arch, simulator, memory figures, thermal state, low-power mode
- context `app`: version, build, build type (`simulator`, `debug`, `enterprise`, `adhoc`, `test`, `app store`, `unknown`), start time (UTC, `Z` only, whole seconds), in foreground
- for a §6 `Diagnostic`: its fixed message and tags

It drops everything else, including:
- `user`: when no user is set, Sentry 9.x sets `user.id` to its random installation id, unconditionally and before `beforeSend` runs (`SentryClient+EventContext.m` line 28; `SentryClient.m` lines 442 and 492) [S8].
- `contexts.app.device_app_hash`: a SHA-1 of `identifierForVendor`, the hardware model and the bundle id (`SentryScopeContextEnricher.swift` line 383; `SentryCrashMonitor_System.m` lines 385 to 425) [S9].
- `os.kernel_version`, because `os.build` carries the same.
- Frame function, module, package, file and line, frame variables and source lines, and thread names. Sentry symbolicates on the server from the debug image and the address once the dSYM is uploaded (H-41 (15)).
- `message` and exception `value` text, mechanism data and meta, `extra`, other `tags`, `breadcrumbs`, `request`, `modules`, `transaction`, `server_name`, `fingerprint`, the device name, locale and time zone, battery, connection type, and every other context key.

The SP-5 tests (`UsoolPlatformTests`, `Crash/`) plant note text and coordinates in every field, and a near miss in every registered context key that holds text (note text in the number and flag keys and in unregistered keys). They check that nothing survives, and they are red when either the backstop or the registry (`CrashScrubber.contextShapes`) is removed (`CrashScrubberBackstopTests`). Crash titles show the exception type and stack, not the message (a cost, under "What Josh is accepting"). `CFBundleVersion` must stay plain digits, at most 10, or the release and dist are dropped; `CFBundleShortVersionString` must stay one to four groups of one to three digits, or the release is dropped.

**What a crash report still contains:** the kept fields above. **What a session contains, if sessions stay on:** a random session id, the installation id as `did`, start time, duration, status, error count, release and environment (`SentryHub.m` lines 130 to 134; `SentrySession.swift` line 259) [S10].

#### 3.3 Both: no key, no traffic
The PostHog project token and the Sentry DSN come from a git-ignored `.xcconfig` and CI secrets (H-11), reach the app through Info.plist build settings and are read once at launch. If a value is empty or absent: `start()` returns without calling `SentrySDK.start` (no handler, no file, no request), and the analytics client becomes a no-op that never makes a request whatever the consent. Tests prove both with an empty value. A build with no keys sends nothing. Both values are client keys that PostHog and Sentry design to be public; they are still not committed and never logged. SP-1's `.ipa` scan will find them in a release build and needs an exception for exactly those two values (`test-runner`).

#### 3.4 Is crash reporting gated by consent? Josh decides
The documents assume crash reporting is always on, but none decides it. `docs/privacy.md` §4.1 lists Crash Data as "Yes" with no condition, where Product Interaction says "Yes, only if the user opts in"; §3 lists Sentry's fields with no consent condition. ADR 008 covers analytics only and says nothing about Sentry. PRD §8 and ARCHITECTURE §9 say "Sentry for app crashes" with no condition. The consent sentence in 10 Onboarding §6 offers to share "anonymous usage" only. CONSTRAINTS measures crash-free sessions (≥ 99.5%) with a Sentry alert, which presumes sessions from the whole user base.
- **(a) Always on, sessions on.** Every launch sends a session with the random installation id to Sentry, from every user, whether or not they opted into anything. The crash-free rate works as CONSTRAINTS describes.
- **(b) Behind the same switch as analytics.** Nothing reaches Sentry without consent. The crash-free rate covers opted-in users only. The consent sentence (founder gate) would need to mention crash reports.
- **(c) Always on for crashes, sessions off.** Sentry hears from a phone only after it crashes; a normal launch sends nothing. The crash-free rate comes from App Store Connect and Xcode's Crashes organizer instead, through a CONSTRAINTS amendment.

Until Josh answers, the most conservative reading (AGENTS.md §3.5) is (b). Moving to (a) or (c) later changes only when the app calls `start()` and the value of `enableAutoSessionTracking`.

### 4. Apple requirements
- **Privacy manifests.** Sentry's XCFramework ships `PrivacyInfo.xcprivacy` in every slice; the iOS device slice's copy is identical to the source tree's. It declares collected Crash Data, Performance Data and Other Diagnostic Data, each not linked, not tracking, purpose App Functionality, and the required-reason APIs UserDefaults `CA92.1`, SystemBootTime `35F9.1` and FileTimestamp `C617.1` [S5, S11]. PostHog 4.5.7's manifest declares Product Interaction and Other Usage Data (Analytics, not linked) and the same three API reasons; `PHPLCrashReporter`'s declares Crash Data and Other Diagnostic Data, and is not compiled with `traits: []` [P13]. Option A adds no third-party manifest.
- **Apple's list of SDKs that need a privacy manifest and a signature** names none of Sentry, PostHog, PLCrashReporter, libwebp or OHHTTPStubs [A1]. ("Protobuf" is on the list; PostHog's bundled `protobuf-c` is a different C library, compiled under PostHog-prefixed names [P1], and is not compiled with `traits: []`.) Sentry signs its XCFramework anyway (§2).
- **What this adds to `docs/privacy.md` (code-reviewer, G4-07).** §4.1's label rows already list Crash Data, Performance Data, Other Diagnostic Data and Product Interaction; none is added. Performance Data stays only if sessions or watchdog tracking stay on (§3.4). Sentry's manifest does not declare DiskSpace, so §5's draft `E174.1` row goes unless our own code calls it. Identifiers: after the scrubber, crash events carry no id; sessions (if on) carry Sentry's random installation id, and analytics events a random id that Reset replaces; whether either counts as Apple's "Device ID" (not linked) is §4.2's existing open question.
- **The app's own `PrivacyInfo.xcprivacy`** (G4-07) repeats Sentry's three API reasons and three data types itself. Whether Xcode's privacy report picks up a manifest inside a static framework linked through SwiftPM was not checked; G4-07 checks it with Xcode's privacy report.

### 5. What it costs
- **Size.** Neither vendor publishes an added-size figure for these versions (searched both READMEs and changelogs, Sentry's overhead page and PostHog's iOS page [S1, S12, S17, P1, P9]): unverified. The iOS device slice of Sentry's static library is 31.6 MB before linking and dead-stripping [S5]; that is not what the app grows by. G2-24 measures the App Store thinned size with and without Sentry against CONSTRAINTS' 40 MB download size. Option A adds a few hundred lines of Swift.
- **Launch.** Sentry's README: call `start` "as early in your application life cycle as possible" [S17]; the SDK reads its installation id off the main thread (`SentryClient.m`, its initialiser) [S8]. With §3.2 (no swizzling, no tracing) what remains at start is installing the crash handler, reading stored reports and envelopes, and a session if on. Sentry publishes overhead only for tracing (under 3%) and profiling (under 5%) [S12]: unverified for start-up. The perf job (CONSTRAINTS: Opening's first frame within 0.8 s on an iPhone 11 class phone; Opening to Today within 3.0 s) measures it. Under (a) or (c), `start()` runs in the app's initialiser so a crash during launch is caught; if that breaks the first-frame budget it moves after the first frame and loses only crashes before it. Under (b), it runs after the consent value is read, which is a settings read.
- **Analytics.** Nothing runs before consent. After consent, nothing at launch but reading it; the first request goes after the first frame.

### 6. The `UsoolPlatform` protocols
All six live in the `UsoolPlatform` target, one folder each under `ios/Packages/UsoolPlatform/Sources/UsoolPlatform/` (`Analytics/`, `Crash/`, `Haptics/`, `Network/`, `Biometrics/`, `IdleTimer/`), each with a public mock (`Recording…` or `Scripted…`, as `ScriptedLocationProvider` is) for previews and for tests in `UsoolFeatures`. As merged in `b79af24` (17 Dec 2026), four have a live implementation (`LiveHaptics`, `LiveNetworkMonitor`, `LiveBiometrics`, `IdleTimerController`). Analytics has the live client but no live sender, and crash reporting has no live reporter: both wait for H-41 and H-11, and until then each factory returns a no-op. Swift signatures only, public unless marked; the app target does not use any of them yet.

```swift
// MARK: Analytics/AnalyticsClient.swift

/// The answer to "Help improve Usool by sharing anonymous usage" (10 Onboarding §6, ADR 008). Not asked is `.optedOut`.
public enum AnalyticsConsent: Hashable, Sendable {
    case optedOut
    case optedIn
}

/// Opt-in, anonymous product analytics (ADR 008, ADR 026 §3.1). A caller can send only an `AnalyticsEvent`:
/// there is no string, dictionary or property parameter anywhere.
@MainActor
public protocol AnalyticsClient: AnyObject {
    /// `.optedOut` until `setConsent(.optedIn)`. Stores no consent of its own (`SettingsRepository.analyticsOptIn` does).
    var consent: AnalyticsConsent { get }
    /// `.optedIn` allows sending. `.optedOut` deletes the queue and the anonymous id; nothing queued is sent after it.
    func setConsent(_ consent: AnalyticsConsent)
    /// Queues one event. While opted out the event is dropped, not kept.
    func track(_ event: AnalyticsEvent)
    /// Reset progress (DB-5, H-32): a new random anonymous id for future events, and the queue emptied. Consent stays.
    func resetAnonymousID()
}

/// Sends what is queued now; the app calls it when the scene goes to the background (§3.1). Kept apart from
/// `AnalyticsClient` so features cannot call it.
@MainActor
public protocol AnalyticsFlushing: AnyObject {
    func flush() async
}

/// No project token: every call does nothing and no request can be made, whatever the consent (§3.3).
/// It remembers the consent value so a settings switch reads back.
@MainActor public final class NoOpAnalyticsClient: AnalyticsClient, AnalyticsFlushing { public init() }

/// For tests and previews in `UsoolFeatures`: keeps events only while opted in. An event the real client would drop
/// (an integer out of range) goes to `rejected`, not `tracked`. Opting out or resetting empties both.
@MainActor
public final class RecordingAnalyticsClient: AnalyticsClient {
    public private(set) var tracked: [AnalyticsEvent]
    public private(set) var rejected: [AnalyticsEvent]
    public private(set) var resetCount: Int
    public init()
}

@MainActor
public enum AnalyticsClients {
    /// `PostHogAnalyticsClient` when there is a configuration, otherwise `NoOpAnalyticsClient`.
    public static func make(
        configuration: AnalyticsConfiguration?, sender: any RequestSending, appVersion: String
    ) -> any AnalyticsClient & AnalyticsFlushing
}

// MARK: Analytics/AnalyticsTransport.swift

/// No default: the build passes the region Josh picks (H-11, H-41 (4)).
public enum AnalyticsRegion: Hashable, Sendable { case europe, unitedStates }

/// Nil when the token is missing or blank. Its description never prints the token.
public struct AnalyticsConfiguration: Sendable, CustomStringConvertible {
    public init?(projectToken: String?, region: AnalyticsRegion)   // batch URL: https://<region host>/batch/
}

/// One POST: the URL and the JSON body. No headers beyond the content type, no cookies, no credentials.
public struct AnalyticsRequest: Sendable, Equatable {
    public let url: URL
    public let body: Data
}

/// The seam between the client and the network. No live sender exists yet (H-41 (12)).
public protocol RequestSending: Sendable {
    func send(_ request: AnalyticsRequest) async throws
}

/// Keeps every request instead of sending it; `failing: true` throws on every send.
public actor RecordingRequestSender: RequestSending {
    public private(set) var requests: [AnalyticsRequest]
    public private(set) var attempts: Int
    public init(failing: Bool = false)
}

// MARK: Analytics/PostHogAnalyticsClient.swift

/// The typed client (§3.1, Option A). Builds batch bodies and hands them to `sender`; no network call of its own.
/// `appVersion` that is not one to four groups of one to four ASCII digits is sent as "unknown".
@MainActor
public final class PostHogAnalyticsClient: AnalyticsClient, AnalyticsFlushing {
    public init(
        configuration: AnalyticsConfiguration,
        sender: any RequestSending,
        appVersion: String,
        makeID: @escaping @Sendable () -> String = { UUID().uuidString },
        now: @escaping @Sendable () -> Date = { Date() }
    )
}

// MARK: Analytics/AnalyticsEvent.swift

/// Every event in 10 Onboarding §6 with exactly its properties, as typed values. Wire names are in the table below.
public enum AnalyticsEvent: Hashable, Sendable {
    case appOpened(isFirstOpen: Bool)                        // the client adds app_version from the bundle
    case openingShown(durationMilliseconds: Int)
    case welcomeStepCompleted(step: WelcomeStep, startPoint: StartPoint, intentionWritten: Bool)
    case tourStepViewed(step: Int, profile: StartPoint)      // step 1 to 8
    case tourSkipped(atStep: Int)                            // 1 to 8
    case tourCompleted(atStep: Int)                          // 1 to 8
    case permissionPrompted(PermissionKind)
    case permissionResult(PermissionKind, granted: Bool)
    case lessonOpened(LessonRef, isEssential: Bool, source: LessonSource)
    case lessonCompleted(LessonRef, isEssential: Bool, source: LessonSource)
    case checkinCompleted(LessonRef, score: Int, attempt: Int)
    case guideStepReached(Guide, step: Int)                  // wudu 1 to 9, prayer 1 to 12
    case guideCompleted(Guide)
    case prayNowBridgeShown(Prayer)
    case prayNowAccepted(Prayer)
    case prayerMarked(Prayer, minutesAfterStart: MinutesAfterStart)
    case qiblahAligned(source: QiblahSource)
    case dhikrCompleted(DhikrKind)
    case heartStateSelected(HeartState)
    case circleHandoff(target: CircleTarget)

    public enum WelcomeStep: Int, CaseIterable, Sendable { case one = 1, two, three }
    public enum StartPoint: String, CaseIterable, Sendable { case new, months, refresh }
    public enum PermissionKind: String, CaseIterable, Sendable { case location, notifications, faceID = "face_id" }
    public enum LessonSource: String, CaseIterable, Sendable { case today, path, tour, link }
    public enum Guide: String, CaseIterable, Sendable { case wudu, prayer }
    public enum Prayer: String, CaseIterable, Sendable { case fajr, zuhr, asr, maghrib, isha }
    /// Proposed buckets, H-41 (5) open.
    public enum MinutesAfterStart: String, CaseIterable, Sendable {
        case under15 = "0-14", under30 = "15-29", under60 = "30-59", under120 = "60-119", later = "120+"
        /// Whole minutes after the prayer's start; a negative number (marked early) is the first bucket.
        public init(minutes: Int)
    }
    public enum QiblahSource: String, CaseIterable, Sendable { case sensor, manual }
    public enum DhikrKind: String, CaseIterable, Sendable { case salawat }
    public enum HeartState: String, CaseIterable, Sendable { case obey, slip, ease, hardship }
    public enum CircleTarget: String, CaseIterable, Sendable { case masjid, circle }

    /// A lesson id in the pack's shape, `^[0-9]{1,2}\.[0-9]{1,2}$` (the shape `content_reports` accepts,
    /// `docs/privacy.md` §1.2), so `lesson_id` cannot carry text.
    public struct LessonRef: Hashable, Sendable {
        public let id: String
        public init?(_ id: String)
    }
}

// MARK: Crash/CrashReporter.swift

/// Crash reporting (ADR 026 §3.2). Without a DSN in the build every method does nothing. The live reporter over
/// Sentry is not built yet: it waits for Josh's answers (H-41) and for the package.
@MainActor
public protocol CrashReporter: AnyObject {
    /// Installs the crash handler with ADR 026's options. Does nothing without a DSN or when already started.
    /// When the app calls it is Josh's answer to §3.4.
    func start()
    /// Closes the SDK: for an opt-out, if §3.4 ties crash reports to consent.
    func stop()
    /// A non-fatal report the docs already promise. Only closed enums and integers: no text, no user data.
    func record(_ diagnostic: Diagnostic)
    /// Reset progress (H-32): the SDK's folder, with its random installation id, is deleted before the next `start()`.
    func forgetInstallation()
}

public enum Diagnostic: Hashable, Sendable {
    /// The store opened read-only (UsoolData `StoreOpenFailure`, ARCHITECTURE §10).
    case storeOpenedReadOnly(step: StoreOpenStep, domain: ErrorDomain, code: Int)
    /// Blocks of an unknown type left out of one pack load in a release build (UsoolContent `UnknownBlockPolicy.skip`).
    case contentBlocksSkipped(count: Int)

    public enum StoreOpenStep: String, CaseIterable, Sendable {
        case restoreEarlierBackup, discardUnfinishedBackup, backUp, openAndMigrate, restoreAfterFailure, discardBackup
    }
    public enum ErrorDomain: String, CaseIterable, Sendable { case cocoa, posix, other }
    // Internal: `isValid` (a negative count is not recorded), the fixed `message`
    // ("store_opened_read_only", "content_blocks_skipped") and `tags` (step, domain, code; count).
}

/// A Sentry DSN, never printed (`description` is "CrashDSN(redacted)"). Nil for a missing or blank value.
public struct CrashDSN: Sendable, CustomStringConvertible, CustomDebugStringConvertible {
    public init?(_ raw: String?)
}

/// No DSN: no handler, no file, no request (§3.3).
@MainActor public final class NoOpCrashReporter: CrashReporter { public init() }

/// For tests and previews: records a valid diagnostic only between `start()` and `stop()`, as the live one will.
@MainActor
public final class RecordingCrashReporter: CrashReporter {
    public private(set) var diagnostics: [Diagnostic]
    public private(set) var startCount: Int, stopCount: Int, forgetCount: Int
    public private(set) var isStarted: Bool
    public init()
}

@MainActor
public enum CrashReporters {
    /// `live(dsn)` when there is a DSN, otherwise `NoOpCrashReporter`; `live` is never called without one.
    public static func make(dsn: String?, live: (CrashDSN) -> any CrashReporter) -> any CrashReporter
}

// MARK: Crash/CrashScrubber.swift (internal; the live reporter's beforeSend)

/// This build's own bundle id; the live reporter will pass `Bundle.main.bundleIdentifier`.
struct CrashBuildIdentity: Equatable, Sendable { var bundleID: String }

enum CrashScrubber {
    /// SP-5, §3.2. Pure; safe on Sentry's queue. Builds a new event from declared shapes only.
    static func scrub(_ event: CrashEvent, build: CrashBuildIdentity) -> CrashEvent
    static let sdkVersion = "9.37.0"                         // raised with the pin
    static let mechanismTypes: Set<String>                   // mach, signal, nsexception, cpp_exception, watchdog_termination
    static let contextShapes: [String: [String: CrashContextShape]]   // the context registry: os, device, app
    static func holdsCoordinates(_ text: String) -> Bool     // the backstop
}
// Also internal: `CrashEvent` (Crash/CrashEvent.swift), our own plain model of the parts of a Sentry event the
// scrubber reads, and `CrashTextShape`, `CrashContextShape` and `CrashPath` (Crash/CrashShape.swift).

// MARK: Haptics/Haptics.swift

/// The two haptic moments 03 §6 allows ("nothing else").
public enum HapticMoment: Hashable, CaseIterable, Sendable {
    case qiblahAligned   // SensoryFeedback.success, once on entering the aligned state
    case dhikrTap        // SensoryFeedback.increase, on each tap
    public var feedback: SensoryFeedback { get }   // .success, .increase
}

/// Nothing calls `play` in the MVP (see "Haptics, and who plays them" below).
@MainActor
public protocol Haptics: AnyObject {
    func play(_ moment: HapticMoment)
}

/// Played by one `.sensoryFeedback(trigger:_:)` at the app's root: `playCount` is the trigger,
/// `lastMoment?.feedback` the feedback.
@MainActor @Observable
public final class LiveHaptics: Haptics {
    public private(set) var lastMoment: HapticMoment?
    public private(set) var playCount: Int   // changes on every play, the same moment twice included
    public init()
}

@MainActor public final class RecordingHaptics: Haptics { public private(set) var played: [HapticMoment]; public init() }

// MARK: Network/NetworkMonitor.swift

public enum NetworkStatus: Hashable, Sendable { case online, offline }   // only a satisfied path is online

/// Whether the phone has a usable network path (`NWPathMonitor`), for `OfflineBanner` and retry on reconnect.
/// It reads the path's status only. **Features never gate a request on it:** Usool is offline first, and the
/// status can be stale or wrong, so it drives only the banner and the retry on reconnect.
@MainActor
public protocol NetworkMonitor: AnyObject {
    /// `.online` until the first path arrives, so the offline banner never flashes at launch.
    var status: NetworkStatus { get }
    /// The current status, then every change. Ends when the reading task is cancelled.
    func statuses() -> AsyncStream<NetworkStatus>
}

/// Watches only while someone reads `statuses()`: the first reader starts a path monitor and the last one to end
/// cancels it. With nobody reading, `status` goes back to `.online`.
@MainActor public final class LiveNetworkMonitor: NetworkMonitor { public convenience init() }

/// Driven by hand: `setStatus` is the only way the status changes; the same status again tells no one.
@MainActor
public final class ScriptedNetworkMonitor: NetworkMonitor {
    public init(status: NetworkStatus = .online)
    public func setStatus(_ newStatus: NetworkStatus)
}

// MARK: Biometrics/Biometrics.swift

public enum BiometricsAvailability: Hashable, Sendable {
    /// A passcode is set; the case is what the system offers first.
    case faceID, touchID, opticID, passcodeOnly
    /// No passcode is set (`LAError.passcodeNotSet`). Nothing can unlock.
    case noPasscode
    /// The check cannot run for another reason (no interaction allowed, an invalid context, an unknown error).
    /// Nothing can unlock now; ask again next time.
    case unavailable
}

/// Only `.authenticated` may unlock; every other case stays locked.
public enum AuthenticationResult: Hashable, Sendable { case authenticated, cancelled, failed, unavailable }

/// The device-owner check behind `NotesLockGate` (G2-21, SP-9): biometrics first, the device passcode as fallback.
@MainActor
public protocol Biometrics: AnyObject {
    /// Asked every time; Apple says not to rely on the answer for long. `.noPasscode` or `.unavailable` with the
    /// lock off: the setting is not offered. With the lock on: the notes stay locked (H-41 (13) open).
    func availability() -> BiometricsAvailability
    /// `LAPolicy.deviceOwnerAuthentication`; `reason` is the catalog's `faceID.reason` ("Unlock your private notes.").
    func authenticate(reason: String) async -> AuthenticationResult
}

/// A new `LAContext` for every call. An empty or blank `reason` returns `.unavailable` without reaching `LAContext`.
@MainActor public final class LiveBiometrics: Biometrics { public convenience init() }

/// Answers from a script, in order; when the script runs out it answers `.failed`. Remembers every reason.
@MainActor
public final class ScriptedBiometrics: Biometrics {
    public var scriptedAvailability: BiometricsAvailability
    public private(set) var reasons: [String]
    public init(availability: BiometricsAvailability = .faceID, results: [AuthenticationResult] = [])
}

// MARK: IdleTimer/IdleTimerControlling.swift

public enum IdleTimerHolder: Hashable, Sendable { case guideMode, largeSteps }

/// Keeps the screen awake in guide and large-steps modes and puts back what it found (PRD §3, §6.7, §6.8; G2-23).
@MainActor
public protocol IdleTimerControlling: AnyObject {
    /// The first hold remembers `UIApplication.isIdleTimerDisabled` and sets it to true. Holds are counted per
    /// holder: holding twice is two holds, and each one is ended once. Features call `holding(_:)`, not this.
    func hold(_ holder: IdleTimerHolder)
    /// Ends one hold of that holder. When no hold is left, the remembered value is put back. A holder with no hold
    /// is ignored. Called by `IdleTimerHold`, not by features.
    func release(_ holder: IdleTimerHolder)
}

extension IdleTimerControlling {
    /// Holds, and returns the token that releases that hold.
    public func holding(_ holder: IdleTimerHolder) -> IdleTimerHold
}

/// One hold, released exactly once: by `end()` or when the last reference goes (`isolated deinit`). A feature keeps
/// the token and never pairs it with a raw `release`, which would end somebody else's hold.
@MainActor
public final class IdleTimerHold {
    public func end()
}

/// The live controller over `UIApplication.isIdleTimerDisabled`.
@MainActor public final class IdleTimerController: IdleTimerControlling { public convenience init() }

/// The same counting rules, in memory, for tests and previews.
@MainActor
public final class RecordingIdleTimer: IdleTimerControlling {
    public var activeHolders: Set<IdleTimerHolder> { get }
    public init()
}
```

**The crash reporter and Sentry's types.** `CrashEvent` is our own model, so the scrubber needs no Sentry type and stays pure. The live reporter, when it is built, converts a Sentry `Event` to `CrashEvent` and back. Sentry requires a type whenever a mechanism is present, so where the scrubber drops a mechanism's type, the reporter leaves the mechanism off rather than inventing a type.

**The events, against 10 Onboarding §6.** Wire names and property keys are exactly the table's. The client puts `distinct_id` and `timestamp` beside each event's properties and `$process_person_profile` and `$geoip_disable` inside them, and nothing else. It drops an event whose integer is outside its range; the recording client rejects the same events (`rejected`). The tour steps (1 to 8) and guide steps (wudu 1 to 9, prayer 1 to 12) come from docs/10 §6 and PRD §6.7 and §6.8. Three ranges are not in the docs and only keep a stray huge number off the wire: `duration_ms` 0 to 3,600,000, `score` 0 to 1,000, `attempt` 1 to 1,000. SP-4's test checks every case's wire name and exact key set.

| Event | Case | Properties (wire key: type) | Flag |
|---|---|---|---|
| `app_opened` | `appOpened` | `is_first_open`: Bool; `app_version`: from the bundle | `app_version` would be free text as a parameter, so the caller cannot pass it |
| `opening_shown` | `openingShown` | `duration_ms`: Int | |
| `welcome_step_completed` | `welcomeStepCompleted` | `step`: 1, 2, 3; `start_point`: new, months, refresh; `intention_written`: Bool | **`school` is left out**: `docs/privacy.md` §4.1's default ("drop it if in doubt", H-26) until Josh decides; docs/10 §6 then needs the same edit. `intention_written` is the Bool, never the text |
| `tour_step_viewed` | `tourStepViewed` | `step`: Int 1 to 8; `profile`: new, months, refresh | |
| `tour_skipped`, `tour_completed` | `tourSkipped`, `tourCompleted` | `at_step`: Int 1 to 8 | |
| `permission_prompted` | `permissionPrompted` | `type`: location, notifications, face_id | The table lists `type` and `granted` once for both events; read here as `granted` existing only on the result |
| `permission_result` | `permissionResult` | `type`; `granted`: Bool | |
| `lesson_opened`, `lesson_completed` | `lessonOpened`, `lessonCompleted` | `lesson_id`: `LessonRef`; `is_essential`: Bool; `source`: today, path, tour, link | `lesson_id` is a string on the wire; `LessonRef` admits only an id |
| `checkin_completed` | `checkinCompleted` | `lesson_id`; `score`: Int; `attempt`: Int | Never the answers (quiz answers are forbidden, CLAUDE.md rule 2) |
| `guide_step_reached` | `guideStepReached` | `guide`: wudu, prayer; `step`: Int | |
| `guide_completed` | `guideCompleted` | `guide` | |
| `pray_now_bridge_shown`, `pray_now_accepted` | `prayNowBridgeShown`, `prayNowAccepted` | `prayer`: fajr, zuhr, asr, maghrib, isha (`PrayerName`'s raw values) | |
| `prayer_marked` | `prayerMarked` | `prayer`; `minutes_after_start`: bucket | **The buckets are not in docs/10.** Proposed: 0-14, 15-29, 30-59, 60-119, 120+; confirm |
| `qiblah_aligned` | `qiblahAligned` | `source`: sensor, manual | |
| `dhikr_completed` | `dhikrCompleted` | `kind`: salawat (the only kind, PRD §5.2) | |
| `heart_state_selected` | `heartStateSelected` | `state`: obey, slip, ease, hardship | A sensitive wellbeing signal; `docs/privacy.md` §2 already schedules a second review at G4-07 |
| `circle_handoff` | `circleHandoff` | `target_type`: masjid, circle | |

Typed like this, none of the 20 events can carry free text, coordinates, intention text, reflection notes or quiz answers.

**Where they live and how features get them.** All six protocols and their value types are in `UsoolPlatform`, which depends only on `UsoolDesign` (ST-5), so their payload types are its own: `AnalyticsEvent.Prayer` mirrors `UsoolDomain.PrayerName`, `AnalyticsEvent.StartPoint` mirrors `PathProgress.StartPoint`, and `Diagnostic.StoreOpenStep` mirrors `StoreOpenFailure.Step`; the one-line mappings live in `UsoolFeatures`, which sees both. The app target builds each live instance once in its dependency container (ARCHITECTURE §4.1) and passes it to feature view models' initialisers as `any AnalyticsClient` and so on; previews and tests pass the mocks. `UsoolUI` never sees them: `NotesLockGate` takes a lock state and an `onUnlock` closure, and `OfflineBanner` a Bool (the G2-38 review moved `PlaceSuggesting` out of `UsoolUI` for the same reason). Backlog G2-21's `Authenticating` is `Biometrics`; G2-23's `NetworkMonitoring` is `NetworkMonitor`; G2-24's `Analytics` and `CrashReporting` are `AnalyticsClient` and `CrashReporter`.

**Swift 6 strict concurrency.** The six protocols are `@MainActor` and `AnyObject`: their callers are `@MainActor` view models (ARCHITECTURE §4.1); `SentrySDK.start` is to be called on the main thread [S6]; `UIApplication` is `@MainActor` [A4]; the live `Biometrics` makes a new `LAContext` for every call, since Apple says not to rely on `canEvaluatePolicy`'s answer for long [A2]; the live monitor gives `NWPathMonitor` its own queue (`org.usool.network-monitor`) and its `pathUpdateHandler`, and an `AsyncStream` carries each status to the main actor in order [A3]. Every public enum and struct above is `Sendable`. Two pieces run off the main actor and must be `Sendable`: the scrubber, which is also pure (Sentry calls `beforeSend` on its own queues), and the analytics sender. The client itself is `@MainActor`; it hands each request to a `RequestSending` (a `Sendable` protocol), so SP-3's tests count requests with `RecordingRequestSender`, an `actor`. The live sender, when built, is an `actor` that owns the `URLSession`.

**The gate.** Each protocol is declared on one line of the form `public protocol AnalyticsClient: AnyObject {` in a `.swift` file under `ios/Packages/UsoolPlatform/Sources/`, which `phase.swift_types` matches with `\b(struct|class|enum|protocol|actor)\s+\w+`, taking the first name on the line. The five names `AnalyticsClient`, `CrashReporter`, `Haptics`, `NetworkMonitor` and `Biometrics` are exact. `IdleTimerControlling` is not in the gate's list; G2-23 asks for it.

**Haptics, and who plays them.** G2-05's `DhikrCounter` and G2-10's `QiblahDial` already play exactly these two moments with `.sensoryFeedback` (`DhikrCounter.swift` line 53 and `QiblahDial.swift` line 145 on their branches, 14 Dec 2026). If a feature also called `Haptics.play` for the same moment, the phone would buzz twice. So in the MVP the two views stay the only players and nothing calls `Haptics.play`. `Haptics` is the seam the gate and ARCHITECTURE §3 ask for, with a live implementation (an observable object that records the moment and a counter, played by one `.sensoryFeedback(trigger:_:)` at the app's root [A5] as `.success` or `.increase`) and a recording mock. Its tests check that `HapticMoment` has exactly 03 §6's two cases and that the live mapping matches 03.

**Biometrics, live.** `availability()` uses `canEvaluatePolicy(.deviceOwnerAuthentication, error:)`; only `LAError.Code.passcodeNotSet` means `.noPasscode`, and any other failure is `.unavailable`, so the lock is never hidden for the wrong reason [A2]. `authenticate` uses the async `evaluatePolicy(_:localizedReason:)` with `.deviceOwnerAuthentication`, which tries biometrics first and falls back to the passcode [A2]. An empty or blank reason returns `.unavailable` without calling it, because `LAContext` raises an Objective-C exception for an empty reason, which Swift cannot catch. `userCancel`, `systemCancel`, `appCancel` and `userFallback` are `.cancelled`; `authenticationFailed` and `biometryLockout` are `.failed`; `passcodeNotSet`, `biometryNotAvailable`, `biometryNotEnrolled`, `notInteractive` and `invalidContext` are `.unavailable`; any other error is `.failed`. Nothing but a successful evaluation is `.authenticated`. Unlocking lasts until the app goes to the background (G2-21), which the feature's model handles.

**Idle timer, live.** Apple: set `isIdleTimerDisabled` "only if necessary" and reset it "when the need no longer exists" [A4]. Holds are counted per holder, so two holds of one kind need two ends, and a release for a holder with no hold is ignored. Features use tokens only: `holding(_:)` returns an `IdleTimerHold` that releases once, by `end()` or when the token goes away, so a view that disappears without releasing still puts the screen back. The first hold remembers the value it found and the last release restores it, so another part of the app that had turned the timer off is not undone.

## Consequences
- G2-24 can start now on the protocols, the mocks and the SP-3, SP-4 and SP-5 tests (the scrubber is a pure function over a Sentry `Event`). The live Sentry reporter waits for Josh's acceptance, the ST-5 amendment and the DSN (H-11). The analytics client (Option A) waits only for Josh's acceptance and the project token.
- The first remote Swift package enters the build. ADR 017's table gets the line (`sentry-apple-binaries` 9.37.0, MIT, `UsoolPlatform` only) in the PR that adds it. ARCHITECTURE §7's "`Package.resolved` committed; Dependabot weekly" becomes true for Swift.
- CI downloads about 133 MB when its package cache is cold, and needs github.com at resolve time.
- Every Sentry upgrade re-reads the option defaults in §3.2, the privacy manifest and the signer, because a new default can start collecting something.
- If Option A is accepted, these say "PostHog iOS SDK" and change to "PostHog capture API through a typed client (no SDK)": PRD §3 (Analytics row), ARCHITECTURE §2 (diagram footnote) and §9 (Product funnel), ARCHITECTURE-ESSENTIALS (Stack), `docs/threat-model.md` B5. `docs/privacy.md` §3 loses its breadcrumbs row and §5 its DiskSpace row (code-reviewer).
- ARCHITECTURE §5.1 says a drift between device and API times sends Sentry "a warning event with only the area key and method". The area key is a coordinate pair rounded to 2 dp, and SP-5 says Sentry events contain no coordinates. `Diagnostic` has no such case until Josh decides (open question 7).

## Alternatives considered
- **No crash SDK: MetricKit and Xcode Organizer only.** MetricKit's `MXCrashDiagnostic` (iOS 14) gives the app crash diagnostics, delivered immediately from iOS 15 [A6], and Xcode's Crashes organizer shows crash reports from the App Store and TestFlight [A7]. Gained: no third party, no dependency, no gate change, nothing sent by us. Lost: the diagnostics would have to be uploaded to a route of our own or stay in Xcode; no alert (ARCHITECTURE §9: crash-free sessions under 99.5% over 24 h); slower feedback in the closed beta; CONSTRAINTS names Sentry for the crash-free row. Which users' reports reach the Organizer was not confirmed today (unverified). It is the natural fallback if Josh wants no third-party crash service. Against ADR 008: neutral (ADR 008 is about analytics).
- **The PostHog iOS SDK (Option B).** Gained: PostHog maintains queueing, retries, compression and new features. Lost: the six points in §2 (remote config at setup, a device id that survives Reset, queued events after opt-out, ten features on by default, device context on every event, the ST-5 amendment). Against ADR 008: both options meet it; A meets H-32 and SP-3 more completely.
- **Analytics through our own API.** The app posts typed events to a new FastAPI route that forwards them to PostHog. Gained: PostHog never sees a phone's IP address or `User-Agent`, and the token stays on the server. Lost: a new public route (validation, rate limits, privacy gate), server work for `backend-builder`, and our API then sees which addresses send analytics. It can come later behind the same `AnalyticsClient`. Against ADR 008: also meets it.
- **No analytics.** Loses the activation measure the roadmap relies on (ADR 008).
- **TelemetryDeck** (Swift SDK 2.14.3, 11 Dec 2026). It hashes a per-install user identifier on the phone, hashes it again with a server-side salt, and sends a session id [T1]. Gained: privacy-first defaults. Lost: ADR 008's choice of PostHog and its funnels, a new vendor and a new dependency (with the same ST-5 amendment), and a per-install identifier by default. Its licence was not checked.
- **sentry-cocoa's own package**, binary or `SentrySPM` from source: 915 MB downloaded and 3.4 GB extracted per cold cache, measured; the source product also bundles no privacy manifest at 9.37.0 (§2).
- **Sentry's signed zip committed to the repository**: the fallback in §2 if ST-5 is not amended.
- **A remote `.binaryTarget(url:)` in `UsoolPlatform`**: rejected in §2.

## What Josh is accepting
If he accepts this ADR as proposed:
1. Sentry's binary, built and signed by Sentry, inside the app. It is checked by checksum and signature, not read as source.
2. Amending a frozen gate (ST-5) to allow exactly one remote package; CI needs the network to resolve it (about 133 MB per cold cache).
3. Plainer crash reports: no breadcrumbs, no screenshots, no exception message text. A crash shows its type and stack trace only.
4. Until he answers §3.4, crash reports only from people who opted in (option b).
5. Analytics code of our own, a few hundred lines, in place of PostHog's SDK: no automatic device or OS breakdowns in PostHog, events lost if the app ends before a batch goes, and our code to maintain.
6. PostHog and Sentry see the IP address of each phone that sends them anything. They are told not to store it (project settings, H-11); that is their promise, not something the app can enforce.
7. Two public client keys (the PostHog project token and the Sentry DSN) inside the shipped app, with an SP-1 exception for exactly those two.
8. Size and launch cost unknown until G2-24 measures them.

## Open questions (Josh)
1. Accept as proposed: Sentry 9.37.0 through `sentry-apple-binaries`, and analytics through the typed client (Option A), not the PostHog SDK (Option B)?
2. Amend ST-5 for that one package, or commit Sentry's signed 88 MB zip instead?
3. Crash reporting and consent: (a), (b) or (c) in §3.4? With it: keep sessions and the crash-free-sessions measure, or not?
4. Regions: EU or US for PostHog and Sentry (EU recommended), and switching on each project's IP-discarding setting (H-11).
5. The `minutes_after_start` buckets: 0-14, 15-29, 30-59, 60-119, 120+?
6. `school` on `welcome_step_completed`: keep it out, as H-26's default says, or send it and decide how the privacy label declares it?
7. ARCHITECTURE §5.1's drift warning with the area key, against SP-5: drop it, or send the method and the prayer without the area?

## Sources (read 14 Dec 2026 unless noted)
**PostHog**
- [P1] Releases 4.5.0 to 4.5.7 and their notes: https://github.com/PostHog/posthog-ios/releases (API: `https://api.github.com/repos/PostHog/posthog-ios/releases`); tag commits from `git ls-remote`.
- [P2] https://github.com/PostHog/posthog-ios/blob/4.5.7/Package.swift
- [P3] https://github.com/PostHog/posthog-ios/blob/4.5.7/LICENSE
- [P4] https://github.com/PostHog/posthog-ios/blob/4.5.7/PostHog/PostHogConfig.swift (lines 16, 68, 104 to 120, 122 to 154, 157 to 190, 215 to 243, 251 to 258, 284, 300, 335 to 363, 402 to 420, 432, 442, 464, 645, 654 to 686)
- [P5] https://github.com/PostHog/posthog-ios/blob/4.5.7/PostHog/PostHogRemoteConfig.swift (lines 180, 184, 252)
- [P6] https://github.com/PostHog/posthog-ios/blob/4.5.7/PostHog/PostHogSDK.swift (setup 214 to 452, device id 247 to 250, opt-out restore 330 to 336, reset 1084 to 1145, beforeSend order 2145, optIn 3816, optOut 3888, close 3929 to 3935)
- [P7] https://github.com/PostHog/posthog-ios/blob/4.5.7/PostHog/PostHogStorageManager.swift (lines 108 to 128)
- [P8] https://github.com/PostHog/posthog-ios/blob/4.5.7/PostHog/PostHogApi.swift (lines 98, 189, 586 to 623)
- [P9] https://posthog.com/docs/libraries/ios (no date on the page)
- [P10] https://posthog.com/docs/privacy/data-collection ("Controlling data collection"; no date on the page)
- [P11] https://github.com/PostHog/posthog-ios/blob/4.5.7/PostHog/PostHogContext.swift (lines 95 to 125, 280 to 305)
- [P12] https://posthog.com/docs/api/capture (no date on the page)
- [P13] https://github.com/PostHog/posthog-ios/blob/4.5.7/PostHog/Resources/PrivacyInfo.xcprivacy and https://github.com/PostHog/posthog-ios/blob/4.5.7/vendor/PHPLCrashReporter/Resources/PrivacyInfo.xcprivacy
- [P14] https://github.com/PostHog/posthog-ios/blob/4.5.7/PostHog/Autocapture/PostHogRageClickConfig.swift (line 14) and https://github.com/PostHog/posthog-ios/blob/4.5.7/PostHog/ErrorTracking/PostHogErrorTrackingConfig.swift (lines 38 to 41)
- [P15] https://github.com/PostHog/posthog-ios/blob/4.5.7/PostHog/PostHogPersonProfiles.swift
- [P16] https://posthog.com/docs/api/capture and https://posthog.com/docs/api/capture-v1 (no date on either page; read 15 Dec 2026 by code-reviewer, and again 17 Dec 2026 by schema-architect). `/batch/` is a legacy capture endpoint that "still work[s] and stay[s] supported"; PostHog plans to retire it at a date to be announced "well in advance". The `historical_migration` field "can be left out or set to `false`" for realtime events. Capture v1 (`POST /i/v1/analytics/events`) needs request headers on every request (`Authorization`, `Content-Type`, `User-Agent`, `PostHog-Sdk-Info`, `PostHog-Request-Id`, `PostHog-Attempt`, `PostHog-Request-Timestamp`) and a `uuid` on every event. Neither page mentions `$geoip_disable` (it is on [P10]); recheck it before any switch to v1 (H-41 (9), (12)).

**Sentry**
- [S1] https://github.com/getsentry/sentry-cocoa/releases/tag/9.37.0, the release list (API), asset sizes, and https://github.com/getsentry/sentry-cocoa/blob/9.37.0/CHANGELOG.md
- [S2] https://github.com/getsentry/sentry-apple-binaries at tag 9.37.0: `Package.swift`, `README.md`, `LICENSE.md`, `Sources/SentryCppHelper/SentryCppHelper.swift`
- [S3] https://github.com/getsentry/sentry-cocoa/blob/9.37.0/Package.swift and https://github.com/getsentry/sentry-cocoa/blob/9.37.0/Package@swift-6.2.swift; the tree at 9.37.0 (file counts under `Sources/`)
- [S4] https://github.com/getsentry/sentry-cocoa/blob/9.37.0/LICENSE.md
- [S5] The release asset https://github.com/getsentry/sentry-cocoa/releases/download/9.37.0/Sentry.xcframework.zip, inspected in a scratch folder: SHA-256 (`shasum -a 256`), `ios-arm64_arm64e/Sentry.framework/Info.plist`, the `arm64-apple-ios.swiftinterface` header, the slice's `PrivacyInfo.xcprivacy`, archive listing, and `codesign -dv` and `codesign --verify --deep --strict` on the XCFramework
- [S6] https://github.com/getsentry/sentry-cocoa/blob/9.37.0/Sources/Swift/Options.swift (line numbers in §3.2) and https://github.com/getsentry/sentry-cocoa/blob/9.37.0/Sources/Swift/Helper/SentrySDK.swift (lines 95 to 98)
- [S7] https://github.com/getsentry/sentry-cocoa/blob/9.37.0/Sources/Swift/Protocol/SentrySDKSettings.swift and https://github.com/getsentry/sentry-cocoa/blob/9.37.0/Sources/Swift/Helper/SentrySdkInfo.swift (lines 19 to 23)
- [S8] https://github.com/getsentry/sentry-cocoa/blob/9.37.0/Sources/Sentry/SentryClient+EventContext.m (lines 28 to 47) and https://github.com/getsentry/sentry-cocoa/blob/9.37.0/Sources/Sentry/SentryClient.m (lines 442, 492 to 508)
- [S9] https://github.com/getsentry/sentry-cocoa/blob/9.37.0/Sources/Swift/Helper/SentryScopeContextEnricher.swift (lines 358, 383) and https://github.com/getsentry/sentry-cocoa/blob/9.37.0/Sources/SentryCrash/Recording/Monitors/SentryCrashMonitor_System.m (lines 385 to 425)
- [S10] https://github.com/getsentry/sentry-cocoa/blob/9.37.0/Sources/Sentry/SentryHub.m (lines 130 to 134), https://github.com/getsentry/sentry-cocoa/blob/9.37.0/Sources/Swift/SentrySession.swift (line 259), https://github.com/getsentry/sentry-cocoa/blob/9.37.0/Sources/Swift/Helper/SentryInstallation.swift (lines 3 to 7, 73 to 75)
- [S11] https://github.com/getsentry/sentry-cocoa/blob/9.37.0/Sources/Resources/PrivacyInfo.xcprivacy
- [S12] https://docs.sentry.io/platforms/apple/guides/ios/overhead/ (last updated 1 Jul 2026)
- [S13] https://docs.sentry.io/platforms/apple/guides/ios/configuration/options/ (last updated 14 Dec 2026)
- [S14] https://docs.sentry.io/platforms/apple/guides/ios/data-management/data-collected/ (last updated 4 Dec 2026)
- [S15] https://docs.sentry.io/platforms/apple/guides/ios/install/swift-package-manager/ (last updated 20 Nov 2026)
- [S16] https://github.com/getsentry/sentry-cocoa/blob/9.37.0/Sources/Swift/Integrations/SessionReplay/SentryReplayOptions.swift (lines 12, 13, 123, 133)
- [S17] https://github.com/getsentry/sentry-cocoa/blob/9.37.0/README.md (line 70)

**Apple**
- [A1] https://developer.apple.com/support/third-party-SDK-requirements/ (no date on the page)
- [A2] LocalAuthentication: `LAPolicy.deviceOwnerAuthentication`, `LAContext.evaluatePolicy(_:localizedReason:reply:)` (with its async form), `canEvaluatePolicy(_:error:)`, `LAError.Code.passcodeNotSet` (https://developer.apple.com/documentation/localauthentication)
- [A3] Network: `NWPathMonitor` (conforms to `AsyncSequence` and `Sendable`; `NWPathMonitor.Iterator` iOS 17), `NWPath.status` (https://developer.apple.com/documentation/network/nwpathmonitor)
- [A4] UIKit: `UIApplication` (`@MainActor class UIApplication`), `isIdleTimerDisabled` (https://developer.apple.com/documentation/uikit/uiapplication/isidletimerdisabled)
- [A5] SwiftUI: `sensoryFeedback(trigger:_:)`, iOS 17 (https://developer.apple.com/documentation/swiftui/view/sensoryfeedback(trigger:_:))
- [A6] MetricKit and `MXCrashDiagnostic`, iOS 14 (https://developer.apple.com/documentation/metrickit)
- [A7] "Diagnosing issues using crash reports and device logs" (https://developer.apple.com/documentation/xcode/diagnosing-issues-using-crash-reports-and-device-logs)

**SwiftPM, GitHub, others**
- [SPM1] SE-0226, target-based dependency resolution: "There will be no `Package.resolved` entries and checkouts for such dependencies" (https://github.com/swiftlang/swift-evolution/blob/main/proposals/0226-package-manager-target-based-dep-resolution.md)
- [SPM2] PackageDescription at `swift-6.2-RELEASE`: `package(url:exact:traits:)` (introduced 6.1, default `[.defaults]`) and `binaryTarget(name:path:)` ("can point directly to a binary artifact or to an archive file") (https://github.com/swiftlang/swift-package-manager/blob/swift-6.2-RELEASE/Sources/PackageDescription/PackageDependency.swift and `Target.swift`)
- [SPM3] SE-0450, package traits, implemented in Swift 6.1: "To disable all traits including the default trait an empty set can be passed" (https://github.com/swiftlang/swift-evolution/blob/main/proposals/0450-swiftpm-package-traits.md)
- [G1] Dependabot supported ecosystems, Swift row (https://docs.github.com/en/code-security/dependabot/ecosystems-supported-by-dependabot/supported-ecosystems-and-repositories)
- [G2] About large files on GitHub (https://docs.github.com/en/repositories/working-with-files/managing-large-files/about-large-files-on-github)
- [T1] TelemetryDeck Swift SDK 2.14.3 release and README (https://github.com/TelemetryDeck/SwiftSDK)
- [X1] Probes run on this Mac with Swift 6.4.2: `swift package resolve` on a throwaway package depending on `sentry-cocoa` 9.37.0 (`Sentry`) and `posthog-ios` 4.5.7 (`traits: []`), and on a second depending on `sentry-apple-binaries` 9.37.0 (`Sentry-Static`); their logs, `Package.resolved` files and `.build` sizes. Deleted afterwards; nothing entered the repository
- [X2] `xcodebuild -help` and `xcodebuild -version` on this Mac: Xcode 27.2 (27B52)
