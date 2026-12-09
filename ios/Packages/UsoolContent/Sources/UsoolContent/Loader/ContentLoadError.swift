import Foundation

/// Why a pack failed verification. Holds versions, ids and decoding paths only, never lesson text,
/// so it is safe for logs and crash reports.
public enum ContentVerificationFailure: Error, Equatable, Sendable, CustomStringConvertible {
    case manifestUnreadable(String)
    case packUnreadable(String)
    /// The SHA-256 of the pack's bytes is not the manifest's.
    case hashMismatch
    case unsupportedSchema(found: String)
    case versionUnreadable(String)
    /// The pack needs a newer app (`minAppVersion` is above the running app).
    case appTooOld(minAppVersion: String, appVersion: String)
    /// A downloaded pack must be newer than the bundled one.
    case notNewer(candidate: String, bundled: String)
    /// Manifest and pack disagree about `version` or `lessonCount`.
    case manifestDisagrees(field: String)
    case duplicateId(kind: String, id: String)
    /// A downloaded pack lacks an id the bundled pack has. A correction pack must hold every bundled id.
    case missingId(kind: String, id: String)

    public var description: String {
        switch self {
        case let .manifestUnreadable(detail): "manifest unreadable: \(detail)"
        case let .packUnreadable(detail): "pack unreadable: \(detail)"
        case .hashMismatch: "pack SHA-256 does not match the manifest"
        case let .unsupportedSchema(found): "schema version \(found) is not supported"
        case let .versionUnreadable(text): "version \"\(text)\" is not dotted digits"
        case let .appTooOld(min, app): "pack needs app \(min); this is \(app)"
        case let .notNewer(candidate, bundled): "pack \(candidate) is not newer than bundled \(bundled)"
        case let .manifestDisagrees(field): "manifest and pack disagree on \(field)"
        case let .duplicateId(kind, id): "duplicate \(kind) id \(id)"
        case let .missingId(kind, id): "pack lacks \(kind) id \(id) that the bundled pack has"
        }
    }
}

/// Loading failed with nothing safe to fall back to.
public enum ContentLoadError: Error, Equatable, Sendable, CustomStringConvertible {
    /// The pack shipped inside the app failed verification. A build or packaging fault; never an empty store.
    case bundledPackInvalid(ContentVerificationFailure)
    /// The bundle does not hold `content-pack.json` or `manifest.json`.
    case bundledFileMissing(String)

    public var description: String {
        switch self {
        case let .bundledPackInvalid(failure): "the bundled content pack is invalid: \(failure)"
        case let .bundledFileMissing(name): "the bundled \(name) is missing from the app"
        }
    }
}
