import Foundation

/// Launch arguments the UI tests use to swap live services for fixed ones (QA §4.8). The app target passes the
/// process arguments only in debug builds, so a release build always runs as `LaunchOptions()`.
///
/// - `-usool-in-memory-store`: a fresh, throwaway SwiftData store (a first launch).
/// - `-usool-seed returning`: that store starts with a profile that has finished Welcome and the tour;
///   `returning-toronto` adds Toronto as the chosen city.
/// - `-usool-now <ISO 8601>`: the wall clock is fixed at that instant.
/// - `-usool-opening-hold`: the Opening waits for a tap instead of moving on by itself, so a test can read it (a
///   launch under XCUITest returns only once the app is idle, often after the 2.0 s the Opening is shown for).
/// - `-usool-fail-first-startup`: the first startup fails as a broken content pack would, so a test can press Try
///   again (H-43 (a)); the next one runs normally.
///
/// More switches (mock location, heading, notification centre, authenticator, local API) arrive with the screens
/// that need them.
public struct LaunchOptions: Equatable, Sendable {
    public enum Seed: String, Sendable {
        case returning
        /// The same, with Toronto chosen as the city (ISNA), so Today and the Prayer tab have times.
        case returningToronto = "returning-toronto"
    }

    public var storeInMemory = false
    public var seed: Seed?
    public var fixedNow: Date?
    public var holdsOpening = false
    public var failsFirstStartup = false

    public init() {}

    public init(arguments: [String]) {
        storeInMemory = arguments.contains(Switch.inMemoryStore)
        holdsOpening = arguments.contains(Switch.openingHold)
        failsFirstStartup = arguments.contains(Switch.failFirstStartup)
        seed = Self.value(after: Switch.seed, in: arguments).flatMap(Seed.init(rawValue:))
        fixedNow = Self.value(after: Switch.now, in: arguments).flatMap { try? Date($0, strategy: .iso8601) }
    }

    enum Switch {
        static let inMemoryStore = "-usool-in-memory-store"
        static let seed = "-usool-seed"
        static let now = "-usool-now"
        static let openingHold = "-usool-opening-hold"
        static let failFirstStartup = "-usool-fail-first-startup"
    }

    private static func value(after name: String, in arguments: [String]) -> String? {
        guard let index = arguments.firstIndex(of: name), arguments.indices.contains(index + 1) else { return nil }
        return arguments[index + 1]
    }
}
