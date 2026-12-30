import Foundation

/// Crash reporting (ADR 026 §3.2). Without a DSN in the build every method does nothing. The live reporter over
/// Sentry is not built yet: it waits for Josh's answers (H-41) and for the package.
@MainActor
public protocol CrashReporter: AnyObject {
    /// Installs the crash handler with ADR 026's options. Does nothing without a DSN or when already started.
    /// When the app calls it is Josh's answer to ADR 026 §3.4.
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

    /// False for a number that cannot be right (a negative count); such a diagnostic is not recorded.
    var isValid: Bool {
        switch self {
        case .storeOpenedReadOnly: true
        case .contentBlocksSkipped(let count): count >= 0
        }
    }

    /// The fixed message of the report. The scrubber keeps these words and no others.
    var message: String {
        switch self {
        case .storeOpenedReadOnly: Self.storeMessage
        case .contentBlocksSkipped: Self.contentMessage
        }
    }

    /// The report's tags: fixed keys, with a case name or an integer as the value.
    var tags: [String: String] {
        switch self {
        case .storeOpenedReadOnly(let step, let domain, let code):
            ["step": step.rawValue, "domain": domain.rawValue, "code": String(code)]
        case .contentBlocksSkipped(let count):
            ["count": String(count)]
        }
    }

    static let storeMessage = "store_opened_read_only"
    static let contentMessage = "content_blocks_skipped"
}

/// A Sentry DSN, never printed. Only a non-blank value makes one.
public struct CrashDSN: Sendable, CustomStringConvertible, CustomDebugStringConvertible {
    let value: String

    public init?(_ raw: String?) {
        guard let trimmed = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else { return nil }
        value = trimmed
    }

    public var description: String { "CrashDSN(redacted)" }
    public var debugDescription: String { description }
}

/// What the build gets when it has no DSN: no handler, no file, no request (ADR 026 §3.3).
@MainActor
public final class NoOpCrashReporter: CrashReporter {
    public init() {}

    public func start() {}
    public func stop() {}
    public func record(_ diagnostic: Diagnostic) {}
    public func forgetInstallation() {}
}

/// Keeps what it is told, for tests and previews. It records a diagnostic only between `start()` and `stop()`, and
/// never an invalid one, as the live reporter will.
@MainActor
public final class RecordingCrashReporter: CrashReporter {
    public private(set) var diagnostics: [Diagnostic] = []
    public private(set) var startCount = 0
    public private(set) var stopCount = 0
    public private(set) var forgetCount = 0
    public private(set) var isStarted = false

    public init() {}

    public func start() {
        guard !isStarted else { return }
        isStarted = true
        startCount += 1
    }

    public func stop() {
        guard isStarted else { return }
        isStarted = false
        stopCount += 1
    }

    public func record(_ diagnostic: Diagnostic) {
        guard isStarted, diagnostic.isValid else { return }
        diagnostics.append(diagnostic)
    }

    public func forgetInstallation() {
        forgetCount += 1
    }
}

@MainActor
public enum CrashReporters {
    /// The live reporter (built by `live`) when there is a DSN, otherwise the one that does nothing. `live` is not
    /// called without a DSN, so a build with no key never creates anything that could send.
    public static func make(
        dsn: String?,
        live: (CrashDSN) -> any CrashReporter
    ) -> any CrashReporter {
        guard let dsn = CrashDSN(dsn) else { return NoOpCrashReporter() }
        return live(dsn)
    }
}
