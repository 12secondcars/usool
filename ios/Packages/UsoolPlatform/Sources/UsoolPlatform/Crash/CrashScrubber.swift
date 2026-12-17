import Foundation

/// SP-5: what leaves the phone in a crash report (ADR 026 §3.2). **Every kept field has a declared shape, and a
/// value that does not match its field's shape is dropped.** The scrubber cannot know what a note says, so it never
/// asks "does this look like a note or a coordinate"; it keeps a value only when it is the kind of value the field
/// is for. `holdsCoordinates` still runs on every kept string as a backstop. A pure function, safe to call from any
/// queue (Sentry calls `beforeSend` on its own). It builds a new event; a field it does not name is never copied.
///
/// The field-to-shape table (`CrashTextShape`, `CrashContextShape`; ASCII only, whole-string match):
///
///     eventID                  32 lower-case hex digits
///     timestamp                a date from 2017 to 2100, cut to whole seconds
///     level                    fatal | error | warning | info | debug
///     platform                 cocoa
///     release                  <this build's bundle id>@<version>[+<digits, up to 10>]
///     dist                     digits, up to 10
///     environment              production | staging | development | testflight | debug
///     sdk.name / sdk.version   sentry.cocoa / `sdkVersion` (the pinned one, 9.37.0)
///     message                  one of the two fixed diagnostic messages
///     tags                     the diagnostic's own keys, each with its closed values or an integer
///     exception.type           identifier, up to 100 (digit runs up to 4); else "Unknown"
///     exception.mechanismType  one of `mechanismTypes` (the SDK's own constants)
///     mechanism.handled/synthetic  a flag each (one bit, no text)
///     frame.inApp              a flag
///     frame.instructionAddress 0x + 1 to 16 lower-case hex digits (a frame without one is dropped)
///     thread.id, isCrashed     integer 0 to 1,000,000; flag
///     debugImage.type          macho (an image of another type is dropped); an image is kept only when a kept
///                              frame's address is in [imageAddress, imageAddress + imageSize)
///     debugImage.uuid          8-4-4-4-12 hex
///     debugImage.imageAddress  hex address
///     debugImage.imageSize     integer 1 to 2^36
///     debugImage.codeFile      see `CrashPath`: `Usool.app/...`, `/System/Library/...` or `/usr/lib/...`, with
///                              letters, digits and `_ . + -` in each part; any other path is dropped
///     contexts                 `contextShapes`: os (name, version, build), device (model, model_id, arch,
///                              simulator, memory_size, free_memory, usable_memory, thermal_state, low_power_mode),
///                              app (app_version, app_build, build_type, app_start_time (UTC, `Z` only), in_foreground)
///
/// Not kept at all: frame function, module, package, file name and line (Sentry symbolicates on the server from the
/// debug image's UUID, the image address and size, and the instruction address, once the dSYM is uploaded; a
/// free-text channel the app does not need is a channel it does not have), `user`, `contexts.app.device_app_hash`,
/// the device `name`, `os.kernel_version` (`os.build` says the same), message and exception text, frame variables
/// and source lines, thread names, `extra`, free `tags`, breadcrumbs, `request`, `modules`, `transaction`,
/// `server_name`, `fingerprint` and every other context.
/// The build this process is: its own bundle id, which starts every release string Sentry makes
/// (`<app_identifier>@<app_version>+<app_build>`). The live reporter passes `Bundle.main.bundleIdentifier`.
struct CrashBuildIdentity: Equatable, Sendable {
    var bundleID: String
}

enum CrashScrubber {
    // MARK: Shapes

    private static let imageSizes = 1...(1 << 36)
    private static let memory = 0...(1 << 40)

    /// The `build_type` values Sentry 9.37.0 writes (`SentryScopeContextEnricher.swift:190-215`, read 16 Dec 2026).
    /// A TestFlight build reports "test"; "testflight" is never produced.
    private static let buildTypes: Set<String> = [
        "simulator", "debug", "enterprise", "adhoc", "test", "app store", "unknown",
    ]

    /// Context key names are Sentry's documented ones
    /// (https://develop.sentry.dev/sdk/data-model/event-payloads/contexts/, read 15 Dec 2026), except
    /// `thermal_state` and `low_power_mode`, which ADR 026 §3.2 lists for Sentry Cocoa and which are checked when
    /// the live reporter is built.
    static let contextShapes: [String: [String: CrashContextShape]] = [
        "os": [
            "name": .text(.oneOf(["iOS", "iPadOS"])),
            "version": .text(.osVersion),
            "build": .text(.osBuild),
        ],
        "device": [
            "model": .text(.anyOf([.deviceModel, .oneOf(["arm64", "arm64e", "x86_64"])])),
            "model_id": .text(.anyOf([.boardID, .deviceModel])),
            "arch": .text(.oneOf(["arm64", "arm64e", "x86_64"])),
            "simulator": .flag,
            "memory_size": .integer(memory),
            "free_memory": .integer(memory),
            "usable_memory": .integer(memory),
            "thermal_state": .text(.oneOf(["nominal", "fair", "serious", "critical"])),
            "low_power_mode": .flag,
        ],
        "app": [
            "app_version": .text(.version),
            "app_build": .text(.digits(maxLength: 10)),
            "build_type": .text(.oneOf(buildTypes)),
            "app_start_time": .text(.isoTime),
            "in_foreground": .flag,
        ],
    ]

    /// The one Sentry Cocoa version this app pins (Package.resolved when the SDK is added). Raise it with the pin.
    static let sdkVersion = "9.37.0"

    /// The mechanism types Sentry Cocoa 9.37.0 can produce with the features ADR 026 §3.2 leaves on. The crash
    /// writer writes only `mach`, `cpp_exception`, `nsexception` (lower case) and `signal`
    /// (`SentryCrashReportFields.h:48-51`, `SentryCrashReport.c:1316-1353`), and the converter passes the report's
    /// type into the mechanism (`SentryCrashReportConverter.m:429`, `:499`, `:731`). `watchdog_termination` comes
    /// from `SentryWatchdogTerminationConstants.swift:8`. Read at tag 9.37.0 on 16 Dec 2026.
    /// `NSException` (capitalised), `user` and `generic` are never produced in 9.37.0. `AppHang`, `NSError`,
    /// `HTTPClientError` and the MetricKit types come only from features ADR 026 §3.2 turns off, so they are not
    /// listed. A missing type only costs the type; it never leaks.
    static let mechanismTypes: Set<String> = [
        "mach", "signal", "nsexception", "cpp_exception", "watchdog_termination",
    ]

    private static let eventID = CrashTextShape.lowerHex(length: 32)
    private static let level = CrashTextShape.oneOf(["fatal", "error", "warning", "info", "debug"])
    private static let platform = CrashTextShape.oneOf(["cocoa"])
    private static let dist = CrashTextShape.digits(maxLength: 10)
    private static let environment = CrashTextShape.oneOf([
        "production", "staging", "development", "testflight", "debug",
    ])
    private static let sdkVersionShape = CrashTextShape.oneOf([sdkVersion])
    private static let sdkName = CrashTextShape.oneOf(["sentry.cocoa"])
    /// An identifier, or one of the converter's four fixed titles (`SentryCrashReportConverter.m:441`, `:450`,
    /// `:458`, `:481`). Anything appended to a title (a number, say) is not accepted.
    private static let exceptionType = CrashTextShape.anyOf([
        .identifier(maxLength: 100, allowDigits: true),
        .oneOf(["C++ Exception", "Mach Exception", "Signal Exception", "Unknown Exception"]),
    ])
    private static let mechanismType = CrashTextShape.oneOf(mechanismTypes)
    private static let imageType = CrashTextShape.oneOf(["macho"])
    private static let validDates = 1_500_000_000.0...4_102_444_800.0

    // MARK: Scrub

    static func scrub(_ event: CrashEvent, build: CrashBuildIdentity) -> CrashEvent {
        var clean = CrashEvent()
        clean.eventID = keep(event.eventID, eventID)
        clean.timestamp = event.timestamp.flatMap(wholeSeconds)
        clean.level = keep(event.level, level)
        clean.platform = keep(event.platform, platform)
        clean.release = keep(event.release, .release(bundleID: build.bundleID))
        clean.dist = keep(event.dist, dist)
        clean.environment = keep(event.environment, environment)
        if let sdk = event.sdk, let name = keep(sdk.name, sdkName), let version = keep(sdk.version, sdkVersionShape) {
            clean.sdk = CrashEvent.SDKInfo(name: name, version: version)
        }
        clean.exceptions = event.exceptions.map(scrub(exception:))
        clean.threads = event.threads.compactMap(scrub(thread:))
        let addresses = (clean.exceptions.flatMap(\.frames) + clean.threads.flatMap(\.frames))
            .compactMap { $0.instructionAddress.flatMap(numericAddress) }
        clean.debugImages = event.debugImages.compactMap { scrub(image: $0, referencedBy: addresses) }
        clean.contexts = scrub(contexts: event.contexts)
        clean.message = event.message.flatMap { fixedMessages.contains($0) ? $0 : nil }
        clean.tags = event.tags.filter { diagnosticTagIsValid(key: $0.key, value: $0.value) }
        return clean
    }

    /// The value in its shape, and then through the coordinate backstop.
    private static func keep(_ text: String?, _ shape: CrashTextShape) -> String? {
        guard let text, let shaped = shape.accept(text), !holdsCoordinates(shaped) else { return nil }
        return shaped
    }

    private static func wholeSeconds(_ date: Date) -> Date? {
        let seconds = date.timeIntervalSince1970
        return validDates.contains(seconds) ? Date(timeIntervalSince1970: seconds.rounded(.down)) : nil
    }

    private static func scrub(exception: CrashEvent.Exception) -> CrashEvent.Exception {
        CrashEvent.Exception(
            type: keep(exception.type, exceptionType) ?? "Unknown",
            value: nil,
            mechanismType: keep(exception.mechanismType, mechanismType),
            mechanismHandled: exception.mechanismHandled,
            mechanismSynthetic: exception.mechanismSynthetic,
            frames: exception.frames.compactMap(scrub(frame:))
        )
    }

    private static func scrub(thread: CrashEvent.Thread) -> CrashEvent.Thread? {
        guard (0...1_000_000).contains(thread.id) else { return nil }
        return CrashEvent.Thread(
            id: thread.id, isCrashed: thread.isCrashed, name: nil, frames: thread.frames.compactMap(scrub(frame:))
        )
    }

    /// The instruction address and the in-app bit. A frame without a valid address has nothing to symbolicate and
    /// is dropped.
    private static func scrub(frame: CrashEvent.Frame) -> CrashEvent.Frame? {
        guard let address = keep(frame.instructionAddress, .hexAddress) else { return nil }
        return CrashEvent.Frame(instructionAddress: address, inApp: frame.inApp)
    }

    /// An image is kept only when a kept frame's instruction address lies in
    /// `[imageAddress, imageAddress + imageSize)`.
    /// The server needs no other image to symbolicate, and the list of every loaded image would show which system
    /// bundles are loaded (VoiceOver's, for one).
    private static func scrub(
        image: CrashEvent.DebugImage, referencedBy addresses: [UInt64]
    ) -> CrashEvent.DebugImage? {
        guard let type = keep(image.type, imageType),
              let imageAddress = keep(image.imageAddress, .hexAddress),
              let start = numericAddress(imageAddress),
              let size = image.imageSize, imageSizes.contains(size)
        else { return nil }
        guard addresses.contains(where: { $0 >= start && $0 - start < UInt64(size) }) else { return nil }
        return CrashEvent.DebugImage(
            type: type,
            uuid: keep(image.uuid, .uuid),
            imageAddress: imageAddress,
            imageSize: size,
            codeFile: keep(image.codeFile, .path)
        )
    }

    /// The number in `0x` + hex digits. The text has already passed the `hexAddress` shape.
    private static func numericAddress(_ text: String) -> UInt64? {
        UInt64(text.dropFirst(2), radix: 16)
    }

    private static func scrub(contexts: CrashEvent.Contexts) -> CrashEvent.Contexts {
        var clean = CrashEvent.Contexts()
        for (context, shapes) in contextShapes {
            guard let values = contexts[context] else { continue }
            var kept: [String: CrashEvent.ContextValue] = [:]
            for (key, shape) in shapes {
                guard let value = values[key], let shaped = shape.accept(value) else { continue }
                if let text = shaped.text, holdsCoordinates(text) { continue }
                kept[key] = shaped
            }
            if !kept.isEmpty { clean[context] = kept }
        }
        return clean
    }

    // MARK: Diagnostics

    private static let fixedMessages: Set<String> = [Diagnostic.storeMessage, Diagnostic.contentMessage]

    /// The tag keys of `Diagnostic.tags`, each with the only values it may hold.
    private static func diagnosticTagIsValid(key: String, value: String) -> Bool {
        switch key {
        case "step": Diagnostic.StoreOpenStep(rawValue: value) != nil
        case "domain": Diagnostic.ErrorDomain(rawValue: value) != nil
        case "code": isInteger(value, allowNegative: true)
        case "count": isInteger(value, allowNegative: false)
        default: false
        }
    }

    private static func isInteger(_ value: String, allowNegative: Bool) -> Bool {
        let digits = allowNegative && value.hasPrefix("-") ? value.dropFirst() : Substring(value)
        return (1...11).contains(digits.utf8.count) && digits.utf8.allSatisfy { (0x30...0x39).contains($0) }
    }

    // MARK: Backstop

    /// True when the text holds a single number with 3 or more decimals (`43.65321`), or 2 or more numbers with 2
    /// or more decimals (`43.65,-79.38`, the shape of the app's own 2 dp area key). A decimal mark is `.`, `,`,
    /// the Arabic decimal separator or the fullwidth full stop and comma, between digits. Every scalar whose Unicode
    /// numeric type is decimal (Arabic-Indic, Bengali, Devanagari, fullwidth and the rest) counts as the digit its
    /// numeric value names. There is no clock-time exemption: a time with fractional seconds reads as a number.
    /// A version (`9.37.0`, `25.6.0`) has at most one number with 2 decimals, so it passes. Known cost: a
    /// thousands-grouped number such as `1,234` reads as 3 decimals. This is the second check, after the shape.
    static func holdsCoordinates(_ text: String) -> Bool {
        let chars = text.unicodeScalars.map(asciiDigitOrSelf)
        var twoDecimals = 0
        var index = 0
        while index < chars.count {
            guard isDigit(chars[index]) else {
                index += 1
                continue
            }
            while index < chars.count, isDigit(chars[index]) { index += 1 }
            var decimals = 0
            if index + 1 < chars.count, isDecimalMark(chars[index]), isDigit(chars[index + 1]) {
                index += 1
                while index < chars.count, isDigit(chars[index]) {
                    decimals += 1
                    index += 1
                }
            }
            if decimals >= 3 { return true }
            if decimals == 2 { twoDecimals += 1 }
        }
        return twoDecimals >= 2
    }

    private static func asciiDigitOrSelf(_ scalar: Unicode.Scalar) -> Unicode.Scalar {
        guard scalar.properties.numericType == .decimal, let value = scalar.properties.numericValue,
              (0...9).contains(value), let digit = Unicode.Scalar(0x30 + UInt32(value))
        else { return scalar }
        return digit
    }

    private static func isDigit(_ scalar: Unicode.Scalar) -> Bool {
        (0x30...0x39).contains(scalar.value)
    }

    private static func isDecimalMark(_ scalar: Unicode.Scalar) -> Bool {
        [0x2E, 0x2C, 0x66B, 0xFF0E, 0xFF0C].contains(scalar.value)
    }
}
