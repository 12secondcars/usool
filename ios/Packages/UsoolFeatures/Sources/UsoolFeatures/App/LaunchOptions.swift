import Foundation
import UsoolPlatform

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
/// - `-usool-heading 30,45,54`: the compass sends these headings (degrees from true north), then stops.
/// - `-usool-no-compass`: the phone has no compass.
/// - `-usool-nisab 14223.36,1192.01`: the zakah lesson's nisab is these gold and silver values in CAD, updated now.
/// - `-usool-directory near`: `/directory` answers with two TEST partners in Toronto (a Friday prayer and a circle);
///   `-usool-directory none` answers with none.
///
/// More switches (mock location, notification centre, authenticator, local API) arrive with the screens that need
/// them.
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
    /// The scripted compass headings; nil for the real compass.
    public var headings: [Double]?
    public var hasNoCompass = false
    /// The scripted nisab; nil for the API's.
    public var nisab: Nisab?
    /// The scripted directory; nil for the API's.
    public var directory: Directory?
    /// A fixed city search (Ottawa and Oslo) in place of MapKit's.
    public var scriptedPlaces = false
    /// The phone's position is downtown Toronto, given once the scripted permission says yes (`-usool-location`).
    public var scriptedLocation = false
    /// A fixed notification permission, with reminders recorded in memory instead of scheduled; nil for the system.
    public var notifications: Notifications?

    /// What the notification permission answers in the UI tests (`-usool-notifications`).
    public enum Notifications: String, Sendable {
        case allowed, denied, ask

        var authorization: NotificationAuthorization {
            switch self {
            case .allowed: .allowed
            case .denied: .denied
            case .ask: .notDetermined
            }
        }
    }

    /// Which fixed `/directory` answer the UI tests get.
    public enum Directory: String, Sendable {
        case near
        case none
    }

    /// Gold and silver nisab values in CAD.
    public struct Nisab: Equatable, Sendable {
        public let gold: Decimal
        public let silver: Decimal

        public init(gold: Decimal, silver: Decimal) {
            self.gold = gold
            self.silver = silver
        }
    }

    public init() {}

    public init(arguments: [String]) {
        storeInMemory = arguments.contains(Switch.inMemoryStore)
        holdsOpening = arguments.contains(Switch.openingHold)
        failsFirstStartup = arguments.contains(Switch.failFirstStartup)
        seed = Self.value(after: Switch.seed, in: arguments).flatMap(Seed.init(rawValue:))
        fixedNow = Self.value(after: Switch.now, in: arguments).flatMap { try? Date($0, strategy: .iso8601) }
        hasNoCompass = arguments.contains(Switch.noCompass)
        headings = Self.value(after: Switch.heading, in: arguments).flatMap { list in
            let values = list.split(separator: ",").map { Double($0) }
            return values.contains(nil) || values.isEmpty ? nil : values.compactMap(\.self)
        }
        directory = Self.value(after: Switch.directory, in: arguments).flatMap(Directory.init(rawValue:))
        scriptedPlaces = arguments.contains(Switch.places)
        scriptedLocation = Self.value(after: Switch.location, in: arguments) == "toronto"
        notifications = Self.value(after: Switch.notifications, in: arguments).flatMap(Notifications.init(rawValue:))
        nisab = Self.value(after: Switch.nisab, in: arguments).flatMap { pair in
            let posix = Locale(identifier: "en_US_POSIX")
            let values = pair.split(separator: ",").map { Decimal(string: String($0), locale: posix) }
            guard values.count == 2, let gold = values[0], let silver = values[1] else { return nil }
            return Nisab(gold: gold, silver: silver)
        }
    }

    enum Switch {
        static let inMemoryStore = "-usool-in-memory-store"
        static let seed = "-usool-seed"
        static let now = "-usool-now"
        static let openingHold = "-usool-opening-hold"
        static let failFirstStartup = "-usool-fail-first-startup"
        static let heading = "-usool-heading"
        static let noCompass = "-usool-no-compass"
        static let nisab = "-usool-nisab"
        static let directory = "-usool-directory"
        static let places = "-usool-places"
        static let location = "-usool-location"
        static let notifications = "-usool-notifications"
    }

    private static func value(after name: String, in arguments: [String]) -> String? {
        guard let index = arguments.firstIndex(of: name), arguments.indices.contains(index + 1) else { return nil }
        return arguments[index + 1]
    }
}
