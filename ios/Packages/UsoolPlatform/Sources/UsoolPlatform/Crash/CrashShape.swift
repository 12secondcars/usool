import Foundation

/// The declared shape of one kept string (G2-54). `accept` returns the value to send, or nil when the text is not
/// in the shape. Every pattern is ASCII only, matched against the whole string: no digit, letter or mark from
/// another script, no trailing text, no line break.
indirect enum CrashTextShape: Sendable {
    /// One of a fixed set of words.
    case oneOf(Set<String>)
    /// Lower-case hex digits, exactly `length` of them (the event id).
    case lowerHex(length: Int)
    /// `8-4-4-4-12` hex digits.
    case uuid
    /// `0x` and 1 to 16 lower-case hex digits.
    case hexAddress
    /// Decimal digits only, 1 to `maxLength`.
    case digits(maxLength: Int)
    /// A type or mechanism name: starts with a letter, `_` or `$`; then letters, `_`, `.`, `$` and (when
    /// `allowDigits`) digits, no run of digits longer than 4; up to `maxLength` characters.
    case identifier(maxLength: Int, allowDigits: Bool)
    /// 1 to 4 groups of 1 to 3 digits (`26.1`, `9.37.0`).
    case version
    /// The build's own bundle id (from `CrashBuildIdentity`), `@`, a version, and optionally `+` and a build of 1 to
    /// 10 digits: what Sentry writes, `<app_identifier>@<app_version>+<app_build>`. The version need not be this
    /// build's: a crash report keeps the version of the app that crashed, which may be just before an update.
    case release(bundleID: String)
    /// An OS version, iOS 26 or later (ADR 011): `26`, `26.1`, `26.1.1`; also up to `39`.
    case osVersion
    /// An OS build whose first two digits are 23 to 29 (iOS 26 builds start with 23): `23B85`, `23A5287g`.
    case osBuild
    /// A hardware model: `iPhone17,1`.
    case deviceModel
    /// A board id: `D93AP`.
    case boardID
    /// A whole ISO 8601 time in UTC, with `Z` (Sentry 9.37.0 always writes that); the fraction of a second is cut
    /// off. An offset such as `-05:00` would reveal the time zone, so it is not accepted.
    case isoTime
    /// An image path under `Usool.app/`, `/System/Library/` or `/usr/lib/`: see `CrashPath`.
    case path
    /// The first shape that accepts.
    case anyOf([CrashTextShape])

    func accept(_ text: String) -> String? {
        guard !text.isEmpty, text.utf8.count <= 400, text.utf8.allSatisfy({ $0 < 0x80 }) else { return nil }
        switch self {
        case .oneOf(let words): return words.contains(text) ? text : nil
        case .lowerHex(let length): return isLowerHex(text, length: length) ? text : nil
        case .digits(let maxLength):
            return text.utf8.count <= maxLength && text.utf8.allSatisfy({ (0x30...0x39).contains($0) }) ? text : nil
        case .identifier(let maxLength, let allowDigits): return Self.identifier(text, maxLength, allowDigits)
        case .isoTime: return Self.wholeSeconds(text)
        case .path: return CrashPath.scrubbed(text)
        case .release(let bundleID): return Self.release(text, bundleID: bundleID)
        case .anyOf(let shapes): return shapes.lazy.compactMap { $0.accept(text) }.first
        case .uuid, .hexAddress, .version, .osVersion, .osBuild, .deviceModel, .boardID:
            return matchesPattern(text) ? text : nil
        }
    }

    /// The shapes that are one fixed pattern, matched against the whole string.
    private func matchesPattern(_ text: String) -> Bool {
        switch self {
        case .uuid: text.wholeMatch(of: /[0-9A-Fa-f]{8}(-[0-9A-Fa-f]{4}){3}-[0-9A-Fa-f]{12}/) != nil
        case .hexAddress: text.wholeMatch(of: /0x[0-9a-f]{1,16}/) != nil
        case .version: text.wholeMatch(of: /[0-9]{1,3}(\.[0-9]{1,3}){0,3}/) != nil
        case .osVersion: text.wholeMatch(of: /(2[6-9]|3[0-9])(\.[0-9]{1,2}){0,2}/) != nil
        case .osBuild: text.wholeMatch(of: /2[3-9][A-Z][0-9]{1,5}[a-z]?/) != nil
        case .deviceModel: text.wholeMatch(of: /(iPhone|iPad|iPod)[0-9]{1,2},[0-9]{1,2}/) != nil
        case .boardID: text.wholeMatch(of: /[A-Z]{1,4}[0-9]{1,3}[A-Z]{1,3}/) != nil
        default: false
        }
    }

    private func isLowerHex(_ text: String, length: Int) -> Bool {
        text.utf8.count == length && text.utf8.allSatisfy { (0x30...0x39).contains($0) || (0x61...0x66).contains($0) }
    }

    private static func identifier(_ text: String, _ maxLength: Int, _ allowDigits: Bool) -> String? {
        let bytes = Array(text.utf8)
        guard bytes.count <= maxLength, let first = bytes.first,
              isLetter(first) || first == 0x5F || first == 0x24 else { return nil }
        var digitRun = 0
        for byte in bytes {
            if (0x30...0x39).contains(byte) {
                digitRun += 1
                guard allowDigits, digitRun <= 4 else { return nil }
            } else {
                digitRun = 0
                guard isLetter(byte) || byte == 0x5F || byte == 0x24 || byte == 0x2E else { return nil }
            }
        }
        return text
    }

    private static func release(_ text: String, bundleID: String) -> String? {
        let prefix = bundleID + "@"
        guard !bundleID.isEmpty, text.hasPrefix(prefix) else { return nil }
        let tail = String(text.dropFirst(prefix.count))
        return tail.wholeMatch(of: /[0-9]{1,3}(\.[0-9]{1,3}){0,3}(\+[0-9]{1,10})?/) != nil ? text : nil
    }

    private static func isLetter(_ byte: UInt8) -> Bool {
        (0x41...0x5A).contains(byte) || (0x61...0x7A).contains(byte)
    }

    /// `2026-11-30T00:50:00.123Z` becomes `2026-11-30T00:50:00Z`. The date and time ranges are real ones. `Z` only.
    private static func wholeSeconds(_ text: String) -> String? {
        let pattern = #/
            (20[0-9]{2}-(?:0[1-9]|1[0-2])-(?:0[1-9]|[12][0-9]|3[01])
             T(?:[01][0-9]|2[0-3]):[0-5][0-9]:[0-5][0-9])
            (?:\.[0-9]{1,6})?
            Z
        /#
        guard let match = text.wholeMatch(of: pattern) else { return nil }
        return String(match.output.1) + "Z"
    }
}

/// A value in a context: a string in a shape, or an integer in a range, or a flag.
enum CrashContextShape: Sendable {
    case text(CrashTextShape)
    case integer(ClosedRange<Int>)
    case flag

    func accept(_ value: CrashEvent.ContextValue) -> CrashEvent.ContextValue? {
        switch (self, value) {
        case (.text(let shape), .string(let text)): shape.accept(text).map(CrashEvent.ContextValue.string)
        case (.integer(let range), .int(let number)): range.contains(number) ? value : nil
        case (.integer(let range), .double(let number)):
            // A whole number held as a double is an integer; anything with a fraction is not one.
            number.isFinite && number == number.rounded() && abs(number) < 9_007_199_254_740_992
                && range.contains(Int(number)) ? .int(Int(number)) : nil
        case (.flag, .bool): value
        default: nil
        }
    }
}

/// Paths in debug images. Only the bundle's own files and Apple's system libraries are kept; any other path is
/// dropped. Sentry's docs call `code_file` a hint for locating the image: symbolication uses the debug id.
enum CrashPath {
    static func scrubbed(_ path: String) -> String? {
        let parts = path.split(separator: "/", omittingEmptySubsequences: true).map(String.init)
        guard !parts.isEmpty, !parts.contains(where: { $0 == "." || $0 == ".." }) else { return nil }
        if let app = parts.firstIndex(of: "Usool.app") {
            let kept = parts[app...]
            return kept.allSatisfy({ component($0) != nil }) ? kept.joined(separator: "/") : nil
        }
        let normal = "/" + parts.joined(separator: "/")
        if normal.hasPrefix("/System/Library/") || normal.hasPrefix("/usr/lib/"),
           parts.allSatisfy({ component($0) != nil }) {
            return normal
        }
        return nil
    }

    /// A file or directory name: letters, digits, `_ . + -`, 1 to 100 characters.
    private static func component(_ name: String) -> String? {
        guard (1...100).contains(name.utf8.count), name != ".", name != "..",
              name.utf8.allSatisfy({ byte in
                  (0x30...0x39).contains(byte) || (0x41...0x5A).contains(byte) || (0x61...0x7A).contains(byte)
                      || byte == 0x5F || byte == 0x2E || byte == 0x2B || byte == 0x2D
              })
        else { return nil }
        return name
    }
}
