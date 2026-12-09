import Foundation
import SwiftData

/// One day of prayer times as the API sends it: local `HH:MM` clocks in the place's own time zone. A plain
/// value `UsoolData` owns; `UsoolFeatures` maps it to and from `UsoolDomain.APIPrayerDay`.
public struct PrayerDayPayload: Codable, Sendable, Hashable {
    public struct Hijri: Codable, Sendable, Hashable {
        public var day: Int
        public var month: Int
        public var monthName: String
        public var year: Int

        public init(day: Int, month: Int, monthName: String, year: Int) {
            self.day = day
            self.month = month
            self.monthName = monthName
            self.year = year
        }
    }

    public struct Span: Codable, Sendable, Hashable {
        public var start: String
        public var end: String

        public init(start: String, end: String) {
            self.start = start
            self.end = end
        }
    }

    public struct Avoid: Codable, Sendable, Hashable {
        public var sunrise: Span
        public var beforeNoon: Span
        public var sunset: Span

        public init(sunrise: Span, beforeNoon: Span, sunset: Span) {
            self.sunrise = sunrise
            self.beforeNoon = beforeNoon
            self.sunset = sunset
        }
    }

    /// Local civil date, `YYYY-MM-DD`.
    public var date: String
    public var fajr: String
    public var sunrise: String
    public var zuhr: String
    public var asr: String
    public var maghrib: String
    public var isha: String
    public var hijri: Hijri?
    public var avoid: Avoid?

    public init(
        date: String, fajr: String, sunrise: String, zuhr: String, asr: String, maghrib: String, isha: String,
        hijri: Hijri? = nil, avoid: Avoid? = nil
    ) {
        self.date = date
        self.fajr = fajr
        self.sunrise = sunrise
        self.zuhr = zuhr
        self.asr = asr
        self.maghrib = maghrib
        self.isha = isha
        self.hijri = hijri
        self.avoid = avoid
    }
}

/// What the remote is asked for. The place is a `PrayerArea`, so only the rounded pair can be sent.
public struct PrayerTimesRequest: Sendable, Equatable {
    public let area: PrayerArea
    public let method: Int
    /// 1 = standard ʿAsr, 2 = Hanafi ʿAsr.
    public let school: Int
    /// First local civil date, `YYYY-MM-DD`.
    public let from: String
    public let days: Int
}

/// The remote source of prayer times. `UsoolFeatures` adapts the generated `UsoolAPI` client to this, because
/// the package graph does not let `UsoolData` depend on `UsoolAPI`.
public protocol PrayerTimesRemote: Sendable {
    func prayerTimes(_ request: PrayerTimesRequest) async throws -> [PrayerDayPayload]
}

public enum PrayerTimesSource: String, Sendable {
    /// Every day of the window came from the API (now or from the cache).
    case api
    /// Some or all days have no API times. The caller fills them with the on-device calculator.
    case device
}

/// The window `PrayerTimesRepository` hands back: API days for both ʿAsr schools, and the dates it has none for.
public struct PrayerTimesWindow: Sendable, Equatable {
    public let standard: [PrayerDayPayload]
    public let hanafi: [PrayerDayPayload]
    /// Dates in the window without API times for both schools: build these from the device calculator.
    public let missingDates: [String]
    public let source: PrayerTimesSource
    public let fetchedFromNetwork: Bool
    /// The area, method or time zone differs from the last window handed out (`PrayerContext.requiresRebuild`).
    public let requiresRebuild: Bool
}

/// Prayer times, cache first then network then stale cache (ARCHITECTURE §5.1). At most one refresh per day per
/// area, and only the 2 dp area ever leaves the repository.
public actor PrayerTimesRepository {
    public static let windowDays = 30
    static let failureBackoff: TimeInterval = 3600

    private struct Fingerprint: Codable, Equatable {
        var areaKey: String
        var method: Int
        var timeZoneId: String
    }

    private let context: ModelContext
    private let remote: any PrayerTimesRemote
    private let clock: LocalClock
    private let timeout: Duration

    public init(
        container: ModelContainer,
        remote: any PrayerTimesRemote,
        clock: LocalClock = .live,
        timeout: Duration = .milliseconds(2500)
    ) {
        context = ModelContext(container)
        self.remote = remote
        self.clock = clock
        self.timeout = timeout
    }

    /// The window starting today. Full-precision coordinates are rounded on entry and not kept.
    public func times(latitude: Double, longitude: Double, method: Int) async throws -> PrayerTimesWindow {
        let area = PrayerArea(latitude: latitude, longitude: longitude)
        let fingerprint = Fingerprint(areaKey: area.key, method: method, timeZoneId: clock.timeZone.identifier)
        let requiresRebuild = try adopt(fingerprint)
        try purgePast()

        let dates = windowDates()
        var cached = try cachedDays(area: area, method: method, dates: dates)
        var fetched = false
        let gap = firstGap(dates: dates, cached: cached)
        if let gap, try canTryNetwork(fingerprint) {
            let outcome = await refresh(area: area, method: method, from: gap, count: dates.count - gap.offset)
            try recordAttempt(fingerprint, succeeded: outcome != nil)
            if let outcome {
                try store(outcome, area: area, method: method)
                cached = try cachedDays(area: area, method: method, dates: dates)
                fetched = true
            }
        }
        return window(dates: dates, cached: cached, fetched: fetched, requiresRebuild: requiresRebuild)
    }

    // MARK: Network

    private func refresh(
        area: PrayerArea, method: Int, from gap: (date: String, offset: Int), count: Int
    ) async -> (standard: [PrayerDayPayload], hanafi: [PrayerDayPayload])? {
        let remote = remote
        let timeout = timeout
        func request(_ school: Int) -> PrayerTimesRequest {
            PrayerTimesRequest(area: area, method: method, school: school, from: gap.date, days: count)
        }
        let first = request(1)
        let second = request(2)
        do {
            return try await withThrowingTaskGroup(of: (Int, [PrayerDayPayload]).self) { group in
                group.addTask { (1, try await Self.withTimeout(timeout) { try await remote.prayerTimes(first) }) }
                group.addTask { (2, try await Self.withTimeout(timeout) { try await remote.prayerTimes(second) }) }
                var standard: [PrayerDayPayload] = []
                var hanafi: [PrayerDayPayload] = []
                for try await (school, days) in group {
                    if school == 1 { standard = days } else { hanafi = days }
                }
                return (standard, hanafi)
            }
        } catch {
            return nil
        }
    }

    private static func withTimeout<T: Sendable>(
        _ limit: Duration, _ work: @escaping @Sendable () async throws -> T
    ) async throws -> T {
        try await withThrowingTaskGroup(of: T.self) { group in
            group.addTask { try await work() }
            group.addTask {
                try await Task.sleep(for: limit)
                throw URLError(.timedOut)
            }
            defer { group.cancelAll() }
            guard let first = try await group.next() else { throw URLError(.timedOut) }
            return first
        }
    }

    // MARK: Cache

    private func windowDates() -> [String] {
        var calendar = clock.calendar
        calendar.timeZone = clock.timeZone
        let today = calendar.startOfDay(for: clock.now())
        return (0..<Self.windowDays).compactMap { offset in
            calendar.date(byAdding: .day, value: offset, to: today).map {
                LocalDay.key(for: $0, calendar: calendar, timeZone: clock.timeZone)
            }
        }
    }

    private func cachedDays(
        area: PrayerArea, method: Int, dates: [String]
    ) throws -> (standard: [String: PrayerDayPayload], hanafi: [String: PrayerDayPayload]) {
        let key = area.key
        let first = dates.first ?? ""
        let rows = try context.fetch(FetchDescriptor<PrayerTimesCache>(predicate: #Predicate {
            $0.areaKey == key && $0.method == method && $0.date >= first && $0.source == "api"
        }))
        let wanted = Set(dates)
        var standard: [String: PrayerDayPayload] = [:]
        var hanafi: [String: PrayerDayPayload] = [:]
        for row in rows where wanted.contains(row.date) {
            guard let day = try? JSONDecoder().decode(PrayerDayPayload.self, from: row.payload) else { continue }
            if row.school == 2 { hanafi[row.date] = day } else { standard[row.date] = day }
        }
        return (standard, hanafi)
    }

    private func firstGap(
        dates: [String], cached: (standard: [String: PrayerDayPayload], hanafi: [String: PrayerDayPayload])
    ) -> (date: String, offset: Int)? {
        for (offset, date) in dates.enumerated() where cached.standard[date] == nil || cached.hanafi[date] == nil {
            return (date, offset)
        }
        return nil
    }

    private func store(
        _ result: (standard: [PrayerDayPayload], hanafi: [PrayerDayPayload]), area: PrayerArea, method: Int
    ) throws {
        let now = clock.now()
        for (school, days) in [(1, result.standard), (2, result.hanafi)] {
            for day in days {
                let payload = try JSONEncoder().encode(day)
                let key = area.key
                let date = day.date
                let existing = try context.fetch(FetchDescriptor<PrayerTimesCache>(predicate: #Predicate {
                    $0.date == date && $0.areaKey == key && $0.method == method && $0.school == school
                })).first
                if let existing {
                    existing.payload = payload
                    existing.source = "api"
                    existing.fetchedAt = now
                } else {
                    context.insert(PrayerTimesCache(
                        date: date, areaKey: key, method: method, school: school,
                        payload: payload, source: "api", fetchedAt: now
                    ))
                }
            }
        }
        try context.save()
    }

    private func purgePast() throws {
        let today = clock.todayKey
        for row in try context.fetch(FetchDescriptor<PrayerTimesCache>(predicate: #Predicate { $0.date < today })) {
            context.delete(row)
        }
        try context.save()
    }

    private func window(
        dates: [String],
        cached: (standard: [String: PrayerDayPayload], hanafi: [String: PrayerDayPayload]),
        fetched: Bool,
        requiresRebuild: Bool
    ) -> PrayerTimesWindow {
        let missing = dates.filter { cached.standard[$0] == nil || cached.hanafi[$0] == nil }
        return PrayerTimesWindow(
            standard: dates.compactMap { cached.standard[$0] },
            hanafi: dates.compactMap { cached.hanafi[$0] },
            missingDates: missing,
            source: missing.isEmpty ? .api : .device,
            fetchedFromNetwork: fetched,
            requiresRebuild: requiresRebuild
        )
    }

    // MARK: Context, attempts

    private static let contextKey = "prayerTimes.context"

    /// Records the area, method and zone in use. Returns whether they differ from the last window (true on the
    /// first). A change drops the old area's rows and attempt markers.
    private func adopt(_ fingerprint: Fingerprint) throws -> Bool {
        let previous = try remoteEntry(Self.contextKey)
            .flatMap { try? JSONDecoder().decode(Fingerprint.self, from: $0.payload) }
        guard previous != fingerprint else { return false }
        let key = fingerprint.areaKey
        let method = fingerprint.method
        let zoneChanged = previous?.timeZoneId != fingerprint.timeZoneId
        for row in try context.fetch(FetchDescriptor<PrayerTimesCache>())
        where zoneChanged || row.areaKey != key || row.method != method {
            context.delete(row)
        }
        let attemptPrefix = "prayerTimes.attempt."
        let markers = try context.fetch(FetchDescriptor<RemoteCache>(predicate: #Predicate {
            $0.key.starts(with: attemptPrefix)
        }))
        for marker in markers {
            context.delete(marker)
        }
        try write(Self.contextKey, payload: try JSONEncoder().encode(fingerprint), expiresAt: .distantFuture)
        return true
    }

    private func attemptKey(_ fingerprint: Fingerprint) -> String {
        "prayerTimes.attempt.\(fingerprint.areaKey).\(fingerprint.method).\(fingerprint.timeZoneId)"
    }

    private func canTryNetwork(_ fingerprint: Fingerprint) throws -> Bool {
        guard let marker = try remoteEntry(attemptKey(fingerprint)) else { return true }
        return marker.expiresAt <= clock.now()
    }

    /// A success holds off the network until local midnight (one refresh per day per area); a failure, for an hour.
    private func recordAttempt(_ fingerprint: Fingerprint, succeeded: Bool) throws {
        let now = clock.now()
        var calendar = clock.calendar
        calendar.timeZone = clock.timeZone
        let midnight = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now))
            ?? now.addingTimeInterval(86_400)
        try write(
            attemptKey(fingerprint), payload: Data(),
            expiresAt: succeeded ? midnight : now.addingTimeInterval(Self.failureBackoff)
        )
    }

    private func remoteEntry(_ key: String) throws -> RemoteCache? {
        var descriptor = FetchDescriptor<RemoteCache>(predicate: #Predicate { $0.key == key })
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }

    private func write(_ key: String, payload: Data, expiresAt: Date) throws {
        let now = clock.now()
        if let existing = try remoteEntry(key) {
            existing.payload = payload
            existing.fetchedAt = now
            existing.expiresAt = expiresAt
        } else {
            context.insert(RemoteCache(key: key, payload: payload, fetchedAt: now, expiresAt: expiresAt))
        }
        try context.save()
    }
}
