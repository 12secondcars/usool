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
/// Even a kept value is checked: one that holds a pair of coordinates is dropped, and an exception type or
/// mechanism that is not shaped like a name is replaced.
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
        clean.release = safe(event.release)
        clean.dist = safe(event.dist)
        clean.environment = safe(event.environment)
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

    /// A kept string, or nil when it holds a coordinate pair: two or more numbers with at least three decimals
    /// (`43.65321, -79.38318`, `lat=43.65321&lon=-79.38318`). Versions and builds do not look like that.
    private static func safe(_ text: String?) -> String? {
        guard let text else { return nil }
        return holdsCoordinates(text) ? nil : text
    }

    private static func holdsCoordinates(_ text: String) -> Bool {
        var found = 0
        var index = text.startIndex
        while index < text.endIndex {
            guard text[index].isASCIIDigit else {
                index = text.index(after: index)
                continue
            }
            var cursor = index
            while cursor < text.endIndex, text[cursor].isASCIIDigit { cursor = text.index(after: cursor) }
            if cursor < text.endIndex, text[cursor] == "." {
                var decimals = 0
                var after = text.index(after: cursor)
                while after < text.endIndex, text[after].isASCIIDigit {
                    decimals += 1
                    after = text.index(after: after)
                }
                if decimals >= 3 { found += 1 }
                cursor = after
            }
            index = cursor
        }
        return found >= 2
    }

    /// A name: letters, digits and `_ . $ : -`, up to 200 characters.
    private static func name(_ text: String?) -> String? {
        guard let text, (1...200).contains(text.utf8.count),
              text.utf8.allSatisfy({ byte in
                  (0x30...0x39).contains(byte) || (0x41...0x5A).contains(byte) || (0x61...0x7A).contains(byte)
                      || [0x5F, 0x2E, 0x24, 0x3A, 0x2D].contains(byte)
              })
        else { return nil }
        return text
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
            package: safe(frame.package),
            filename: safe(frame.filename),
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
            codeFile: safe(image.codeFile)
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

private extension Character {
    var isASCIIDigit: Bool { ("0"..."9").contains(self) }
}
