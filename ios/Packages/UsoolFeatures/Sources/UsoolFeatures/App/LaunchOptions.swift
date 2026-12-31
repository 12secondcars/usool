import Foundation

/// Launch arguments the UI tests use to swap live services for fixed ones (QA §4.8). The app target passes the
/// process arguments only in debug builds, so a release build always runs as `LaunchOptions()`.
///
/// - `-usool-in-memory-store`: a fresh, throwaway SwiftData store (a first launch).
/// - `-usool-seed returning`: that store starts with a profile that has finished Welcome and the tour.
/// - `-usool-now <ISO 8601>`: the wall clock is fixed at that instant.
///
/// More switches (mock location, heading, notification centre, authenticator, local API) arrive with the screens
/// that need them.
public struct LaunchOptions: Equatable, Sendable {
    public enum Seed: String, Sendable {
        case returning
    }

    public var storeInMemory = false
    public var seed: Seed?
    public var fixedNow: Date?

    public init() {}

    public init(arguments: [String]) {
        storeInMemory = arguments.contains(Switch.inMemoryStore)
        seed = Self.value(after: Switch.seed, in: arguments).flatMap(Seed.init(rawValue:))
        fixedNow = Self.value(after: Switch.now, in: arguments).flatMap { try? Date($0, strategy: .iso8601) }
    }

    enum Switch {
        static let inMemoryStore = "-usool-in-memory-store"
        static let seed = "-usool-seed"
        static let now = "-usool-now"
    }

    private static func value(after name: String, in arguments: [String]) -> String? {
        guard let index = arguments.firstIndex(of: name), arguments.indices.contains(index + 1) else { return nil }
        return arguments[index + 1]
    }
}
