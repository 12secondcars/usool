import Foundation

/// SP-5: what leaves the phone in a crash report (ADR 026 §3.2). **An allowlist, not a search for note text**: it
/// cannot know the text, so it keeps named fields and builds a new event from them; anything it does not name is
/// never copied. A pure function, safe to call from any queue (Sentry calls `beforeSend` on its own).
///
/// Kept: event id, timestamp, level, platform, release, dist, environment, SDK info; each exception's type and
/// mechanism; stack frames (function, module, package, file, line, address) of exceptions and threads; thread id
/// and crashed flag; debug images; the listed keys of the `os`, `device` and `app` contexts; and, for a
/// `Diagnostic`, its fixed message and tags.
///
/// Dropped, among everything else: `user` (Sentry sets its random installation id there before `beforeSend`),
/// `contexts.app.device_app_hash`, the device's `name` (a hostname that can hold a person's name), message and
/// exception text, frame variables and source lines, thread names, `extra`, free `tags`, breadcrumbs, `request`,
/// `modules`, `transaction`, `server_name`, `fingerprint` and every other context.
///
/// Even a kept value is checked: one that could hold a location is dropped, an exception type, mechanism type,
/// release, dist or environment that is not shaped like a name is dropped, and a file path loses its install-specific
/// directories.
enum CrashScrubber {
    /// Context key names are Sentry's documented ones
    /// (https://develop.sentry.dev/sdk/data-model/event-payloads/contexts/, read 15 Dec 2026), except
    /// `thermal_state` and `low_power_mode`, which ADR 026 §3.2 lists for Sentry Cocoa and which are checked when
    /// the live reporter is built.
    static let allowedContextKeys: [String: Set<String>] = [
        "os": ["name", "version", "build", "kernel_version"],
        "device": [
            "model", "model_id", "arch", "simulator", "memory_size", "free_memory", "usable_memory",
            "thermal_state", "low_power_mode",
        ],
        "app": ["app_version", "app_build", "build_type", "app_start_time", "in_foreground"],
    ]

    static func scrub(_ event: CrashEvent) -> CrashEvent {
        var clean = CrashEvent()
        clean.eventID = safe(event.eventID)
        clean.timestamp = event.timestamp
        clean.level = safe(event.level)
        clean.platform = safe(event.platform)
        clean.release = releaseIdentifier(event.release)
        clean.dist = releaseIdentifier(event.dist)
        clean.environment = releaseIdentifier(event.environment)
        if let sdk = event.sdk, let name = safe(sdk.name), let version = safe(sdk.version) {
            clean.sdk = CrashEvent.SDKInfo(name: name, version: version)
        }
        clean.exceptions = event.exceptions.map(scrub(exception:))
        clean.threads = event.threads.map(scrub(thread:))
        clean.debugImages = event.debugImages.map(scrub(image:))
        clean.contexts = scrub(contexts: event.contexts)
        clean.message = event.message.flatMap { fixedMessages.contains($0) ? $0 : nil }
        clean.tags = event.tags.filter { diagnosticTagIsValid(key: $0.key, value: $0.value) }
        return clean
    }

    // MARK: Kept values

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

    /// A kept string, or nil when it could hold a location (see `holdsCoordinates`).
    private static func safe(_ text: String?) -> String? {
        guard let text else { return nil }
        return holdsCoordinates(text) ? nil : text
    }

    /// True when the text holds a single number with 3 or more decimals (`43.65321`), or 2 or more numbers with 2
    /// or more decimals (`43.65,-79.38`, the shape of the app's own 2 dp area key). A decimal mark is `.`, `,` or
    /// the Arabic decimal separator, between digits; Arabic-Indic and Eastern Arabic-Indic digits count as digits.
    /// The seconds of a clock time (`00:50:00.123`) are not a decimal number, so an ISO 8601 time is kept. A version
    /// (`9.37.0`, `25.6.0`, `xnu-12377.41.6`) has at most one number with 2 decimals, so it is kept.
    /// Known cost: a thousands-grouped number such as `1,234` reads as 3 decimals and is dropped.
    static func holdsCoordinates(_ text: String) -> Bool {
        let chars = Array(text.unicodeScalars.map(asciiDigitOrSelf))
        var twoDecimals = 0
        var index = 0
        while index < chars.count {
            guard isDigit(chars[index]) else {
                index += 1
                continue
            }
            let start = index
            while index < chars.count, isDigit(chars[index]) { index += 1 }
            var decimals = 0
            if index + 1 < chars.count, isDecimalMark(chars[index]), isDigit(chars[index + 1]) {
                let integerEnd = index
                index += 1
                while index < chars.count, isDigit(chars[index]) {
                    decimals += 1
                    index += 1
                }
                if isClockSeconds(chars, integerStart: start, integerEnd: integerEnd) {
                    decimals = 0
                }
            }
            if decimals >= 3 { return true }
            if decimals == 2 { twoDecimals += 1 }
        }
        return twoDecimals >= 2
    }

    private static func asciiDigitOrSelf(_ scalar: Unicode.Scalar) -> Unicode.Scalar {
        switch scalar.value {
        case 0x0660...0x0669: Unicode.Scalar(scalar.value - 0x0660 + 0x30) ?? scalar
        case 0x06F0...0x06F9: Unicode.Scalar(scalar.value - 0x06F0 + 0x30) ?? scalar
        default: scalar
        }
    }

    private static func isDigit(_ scalar: Unicode.Scalar) -> Bool {
        (0x30...0x39).contains(scalar.value)
    }

    private static func isDecimalMark(_ scalar: Unicode.Scalar) -> Bool {
        scalar == "." || scalar == "," || scalar.value == 0x066B
    }

    /// `hh:mm:ss.fff`: two digits and a `.` fraction, preceded by `hh:mm:`.
    private static func isClockSeconds(_ chars: [Unicode.Scalar], integerStart: Int, integerEnd: Int) -> Bool {
        guard chars[integerEnd] == ".", integerEnd - integerStart == 2, integerStart >= 6 else { return false }
        let shape = Array(chars[(integerStart - 6)..<integerStart])
        return isDigit(shape[0]) && isDigit(shape[1]) && shape[2] == ":" && isDigit(shape[3]) && isDigit(shape[4])
            && shape[5] == ":"
    }

    /// A name: letters, digits and `_ . $ : -`, up to 200 characters. A coordinate-like value is not a name.
    private static func name(_ text: String?) -> String? {
        identifier(safe(text), extra: [0x5F, 0x2E, 0x24, 0x3A, 0x2D])
    }

    /// A release, dist or environment: a name that may also hold `@` and `+` (`org.usool.app@1.0.0+42`).
    private static func releaseIdentifier(_ text: String?) -> String? {
        identifier(safe(text), extra: [0x5F, 0x2E, 0x24, 0x3A, 0x2D, 0x40, 0x2B])
    }

    private static func identifier(_ text: String?, extra: Set<UInt8>) -> String? {
        guard let text, (1...200).contains(text.utf8.count),
              text.utf8.allSatisfy({ byte in
                  (0x30...0x39).contains(byte) || (0x41...0x5A).contains(byte) || (0x61...0x7A).contains(byte)
                      || extra.contains(byte)
              })
        else { return nil }
        return text
    }

    /// An install-specific path is cut to start at its `<Name>.app` component, so the app's container UUID and any
    /// user directory go. `/usr/lib/` and `/System/` paths are the same on every device and stay. Any other path
    /// keeps only its last component. Text without a `/` is not a path and is kept as it is.
    static func scrubbed(path: String?) -> String? {
        guard let path = safe(path) else { return nil }
        guard path.contains("/") else { return path }
        let parts = path.split(separator: "/", omittingEmptySubsequences: true)
        if let app = parts.firstIndex(where: { $0.hasSuffix(".app") && !$0.hasPrefix(".") }) {
            return parts[app...].joined(separator: "/")
        }
        let isSystem = path.hasPrefix("/usr/lib/") || path.hasPrefix("/System/")
        if isSystem, !parts.contains("..") { return path }
        return parts.last.map(String.init)
    }

    private static func scrub(exception: CrashEvent.Exception) -> CrashEvent.Exception {
        CrashEvent.Exception(
            type: name(exception.type) ?? "Unknown",
            value: nil,
            mechanismType: name(exception.mechanismType),
            frames: exception.frames.map(scrub(frame:))
        )
    }

    private static func scrub(thread: CrashEvent.Thread) -> CrashEvent.Thread {
        CrashEvent.Thread(
            id: thread.id, isCrashed: thread.isCrashed, name: nil, frames: thread.frames.map(scrub(frame:))
        )
    }

    private static func scrub(frame: CrashEvent.Frame) -> CrashEvent.Frame {
        CrashEvent.Frame(
            function: safe(frame.function),
            module: safe(frame.module),
            package: scrubbed(path: frame.package),
            filename: scrubbed(path: frame.filename),
            lineNumber: frame.lineNumber,
            instructionAddress: safe(frame.instructionAddress)
        )
    }

    private static func scrub(image: CrashEvent.DebugImage) -> CrashEvent.DebugImage {
        CrashEvent.DebugImage(
            type: safe(image.type) ?? "unknown",
            uuid: safe(image.uuid),
            imageAddress: safe(image.imageAddress),
            imageSize: image.imageSize,
            codeFile: scrubbed(path: image.codeFile)
        )
    }

    private static func scrub(contexts: CrashEvent.Contexts) -> CrashEvent.Contexts {
        var clean = CrashEvent.Contexts()
        for (context, allowedKeys) in allowedContextKeys {
            guard let values = contexts[context] else { continue }
            let kept = values.compactMapValues { value -> CrashEvent.ContextValue? in
                guard let text = value.text else { return value }
                return safe(text).map(CrashEvent.ContextValue.string)
            }
            .filter { allowedKeys.contains($0.key) }
            if !kept.isEmpty { clean[context] = kept }
        }
        return clean
    }
}
