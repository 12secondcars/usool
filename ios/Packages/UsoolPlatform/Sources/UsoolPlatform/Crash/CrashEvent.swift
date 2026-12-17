import Foundation

/// The parts of a Sentry event the scrubber looks at, in a plain model of our own. Sentry's types are not used
/// here: the package is not added, and `CrashScrubber` has to be a pure function that runs on whatever queue Sentry
/// calls `beforeSend` on. The live reporter (later) converts a Sentry `Event` to this and back.
struct CrashEvent: Equatable, Sendable {
    enum ContextValue: Equatable, Sendable {
        case string(String)
        case int(Int)
        case double(Double)
        case bool(Bool)

        var text: String? {
            if case .string(let value) = self { value } else { nil }
        }
    }

    typealias Contexts = [String: [String: ContextValue]]

    struct SDKInfo: Equatable, Sendable {
        var name: String
        var version: String
    }

    struct Frame: Equatable, Sendable {
        var function: String?
        var module: String?
        var package: String?
        var filename: String?
        var lineNumber: Int?
        var instructionAddress: String?
        /// One bit: whether the frame is the app's own code. No text.
        var inApp: Bool?
        /// Local variables: could hold anything, always dropped.
        var variables: [String: String] = [:]
        var contextLine: String?
        var contextBefore: [String] = []
        var contextAfter: [String] = []
    }

    /// Sentry requires `mechanism.type` whenever a mechanism is present. If the scrubber drops the type, the live
    /// reporter leaves the mechanism off rather than inventing a type.
    struct Exception: Equatable, Sendable {
        var type: String
        /// The message text: always dropped.
        var value: String?
        var mechanismType: String?
        /// The mechanism's two flags, one bit each.
        var mechanismHandled: Bool?
        var mechanismSynthetic: Bool?
        var frames: [Frame] = []
    }

    struct Thread: Equatable, Sendable {
        var id: Int
        var isCrashed: Bool = false
        var name: String?
        var frames: [Frame] = []
    }

    struct DebugImage: Equatable, Sendable {
        var type: String
        var uuid: String?
        var imageAddress: String?
        var imageSize: Int?
        var codeFile: String?
    }

    struct Breadcrumb: Equatable, Sendable {
        var category: String?
        var message: String?
        var data: [String: String] = [:]
    }

    struct User: Equatable, Sendable {
        var id: String?
        var email: String?
        var username: String?
        var ipAddress: String?
    }

    struct Request: Equatable, Sendable {
        var url: String?
        var method: String?
        var queryString: String?
        var cookies: String?
        var headers: [String: String] = [:]
        var data: String?
    }

    var eventID: String?
    var timestamp: Date?
    var level: String?
    var platform: String?
    var release: String?
    var dist: String?
    var environment: String?
    var sdk: SDKInfo?
    var message: String?
    var transaction: String?
    var serverName: String?
    var fingerprint: [String] = []
    var exceptions: [Exception] = []
    var threads: [Thread] = []
    var debugImages: [DebugImage] = []
    var contexts = Contexts()
    var tags: [String: String] = [:]
    var extra: [String: String] = [:]
    var breadcrumbs: [Breadcrumb] = []
    var user: User?
    var request: Request?
    var modules: [String: String] = [:]
}
