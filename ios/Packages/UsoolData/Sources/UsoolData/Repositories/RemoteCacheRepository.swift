import Foundation
import SwiftData

/// A place rounded to 2 decimal places. The only form of a location `UsoolData` stores or hands to a remote
/// source: the rounding happens in the initialiser and the values are `let`, so a full-precision coordinate
/// cannot be kept (CLAUDE.md rule 2).
public struct PrayerArea: Hashable, Sendable {
    public let latitude: Double
    public let longitude: Double

    public init(latitude: Double, longitude: Double) {
        self.latitude = Self.twoPlaces(latitude)
        self.longitude = Self.twoPlaces(longitude)
    }

    /// `"43.65,-79.38"`: `PrayerTimesCache.areaKey`, same format as `PrayerPlace.areaKey` in `UsoolDomain`.
    public var key: String {
        String(format: "%.2f,%.2f", latitude, longitude)
    }

    private static func twoPlaces(_ value: Double) -> Double {
        let rounded = (value * 100).rounded() / 100
        return rounded == 0 ? 0 : rounded // never "-0.00"
    }
}

/// The cached server routes other than prayer times, and how long each is fresh (PRD §7.1).
public enum RemoteRoute: Hashable, Sendable {
    case nisab(currency: String)
    case directory
    case config
    /// Fasting guidance for an area on the device's civil date. Fresh until local midnight.
    case fasting(area: PrayerArea, date: String)

    public var key: String {
        switch self {
        case .nisab(let currency): "nisab.\(currency)"
        case .directory: "directory"
        case .config: "config"
        case .fasting(let area, let date): "fasting.\(area.key).\(date)"
        }
    }

    /// Nil for `fasting`, which expires at the end of its civil date instead.
    public var timeToLive: Duration? {
        switch self {
        case .nisab: .seconds(12 * 3600)
        case .directory: .seconds(24 * 3600)
        case .config: .seconds(6 * 3600)
        case .fasting: nil
        }
    }
}

/// What the Features adapter is asked to fetch for fasting. `date` is the device's civil date: the single
/// place it enters the request. When `/fasting` gains its `date` parameter, the adapter passes `query.date`.
public struct FastingQuery: Sendable, Equatable {
    public let area: PrayerArea
    public let date: String
}

public struct RemoteCacheResult: Sendable, Equatable {
    public let data: Data
    /// Served past its expiry because the refresh failed.
    public let isStale: Bool
    public let fetchedFromNetwork: Bool
}

/// Cached server responses with an expiry. Cache first, then network, then the stale copy on failure.
public actor RemoteCacheRepository {
    private let context: ModelContext
    private let clock: LocalClock

    public init(container: ModelContainer, clock: LocalClock = .live) {
        context = ModelContext(container)
        self.clock = clock
    }

    public func data(
        for route: RemoteRoute,
        fetch: @Sendable () async throws -> Data
    ) async throws -> RemoteCacheResult {
        let key = route.key
        if case .fasting = route { try purgeFasting(keeping: key) }
        let existing = try entry(key)
        if let existing, existing.expiresAt > clock.now() {
            return RemoteCacheResult(data: existing.payload, isStale: false, fetchedFromNetwork: false)
        }
        do {
            let payload = try await fetch()
            let now = clock.now()
            let expiry = expiresAt(for: route, from: now)
            if let existing {
                existing.payload = payload
                existing.fetchedAt = now
                existing.expiresAt = expiry
            } else {
                context.insert(RemoteCache(key: key, payload: payload, fetchedAt: now, expiresAt: expiry))
            }
            try context.save()
            return RemoteCacheResult(data: payload, isStale: false, fetchedFromNetwork: true)
        } catch {
            if let existing {
                return RemoteCacheResult(data: existing.payload, isStale: true, fetchedFromNetwork: false)
            }
            throw error
        }
    }

    /// Fasting guidance for `area` on the device's civil date. The date is read here, once.
    public func fasting(
        area: PrayerArea,
        fetch: @escaping @Sendable (FastingQuery) async throws -> Data
    ) async throws -> RemoteCacheResult {
        let query = FastingQuery(area: area, date: clock.todayKey)
        return try await data(for: .fasting(area: area, date: query.date)) { try await fetch(query) }
    }

    /// Drops every fasting row except `key` (this area on this civil date). A row for a past date can never be
    /// read again and one for another area is no longer wanted, so neither is kept: otherwise `RemoteCache`
    /// would hold a dated list of the user's roughly 1 km areas until Reset (`docs/privacy.md` section 1.1).
    ///
    /// The other keys are bounded without this: `config` and `directory` are constants, `nisab.<currency>`
    /// has no area or date, and `PrayerTimesRepository` keeps one `prayerTimes.context` and one attempt marker.
    private func purgeFasting(keeping key: String) throws {
        let prefix = "fasting."
        let rows = try context.fetch(FetchDescriptor<RemoteCache>(predicate: #Predicate {
            $0.key.starts(with: prefix) && $0.key != key
        }))
        guard !rows.isEmpty else { return }
        for row in rows {
            context.delete(row)
        }
        try context.save()
    }

    private func expiresAt(for route: RemoteRoute, from now: Date) -> Date {
        if let ttl = route.timeToLive {
            return now.addingTimeInterval(Double(ttl.components.seconds))
        }
        return nextMidnight(after: now)
    }

    private func nextMidnight(after date: Date) -> Date {
        var calendar = clock.calendar
        calendar.timeZone = clock.timeZone
        let start = calendar.startOfDay(for: date)
        return calendar.date(byAdding: .day, value: 1, to: start) ?? date.addingTimeInterval(86_400)
    }

    private func entry(_ key: String) throws -> RemoteCache? {
        var descriptor = FetchDescriptor<RemoteCache>(predicate: #Predicate { $0.key == key })
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }
}
