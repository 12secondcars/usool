import Foundation
import SwiftData

/// Which prayers are ticked, keyed by local civil date. A new local day starts empty.
public actor PrayerLogRepository {
    private let context: ModelContext
    private let clock: LocalClock

    public init(container: ModelContainer, clock: LocalClock = .live) {
        context = ModelContext(container)
        self.clock = clock
    }

    public func prayedToday() -> Set<LoggedPrayer> {
        prayed(on: clock.todayKey)
    }

    public func prayed(onDayOf date: Date) -> Set<LoggedPrayer> {
        prayed(on: LocalDay.key(for: date, calendar: clock.calendar, timeZone: clock.timeZone))
    }

    /// Marks the prayer for today, or unmarks it (deleting the row). Returns whether it is now marked.
    @discardableResult
    public func toggle(_ prayer: LoggedPrayer) throws -> Bool {
        let day = clock.todayKey
        let name = prayer.rawValue
        var descriptor = FetchDescriptor<PrayerLogEntry>(predicate: #Predicate { $0.date == day && $0.prayer == name })
        descriptor.fetchLimit = 1
        if let existing = try context.fetch(descriptor).first {
            context.delete(existing)
            try context.save()
            return false
        }
        context.insert(PrayerLogEntry(date: day, prayer: name, markedAt: clock.now()))
        try context.save()
        return true
    }

    private func prayed(on day: String) -> Set<LoggedPrayer> {
        let descriptor = FetchDescriptor<PrayerLogEntry>(predicate: #Predicate { $0.date == day })
        let rows = (try? context.fetch(descriptor)) ?? []
        return Set(rows.compactMap { LoggedPrayer(rawValue: $0.prayer) })
    }
}

/// The salawat counter, one row per local civil date.
public actor DhikrRepository {
    public static let salawat = "salawat"

    private let context: ModelContext
    private let clock: LocalClock

    public init(container: ModelContainer, clock: LocalClock = .live) {
        context = ModelContext(container)
        self.clock = clock
    }

    public func countToday() -> Int {
        (try? row(day: clock.todayKey))?.count ?? 0
    }

    /// Adds one to today's count and returns it.
    @discardableResult
    public func increment() throws -> Int {
        let day = clock.todayKey
        if let existing = try row(day: day) {
            existing.count += 1
            try context.save()
            return existing.count
        }
        context.insert(DhikrLog(date: day, kind: Self.salawat, count: 1))
        try context.save()
        return 1
    }

    private func row(day: String) throws -> DhikrLog? {
        let kind = Self.salawat
        var descriptor = FetchDescriptor<DhikrLog>(predicate: #Predicate { $0.date == day && $0.kind == kind })
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }
}

public struct HeartCheckinRecord: Sendable, Equatable {
    public let state: HeartState
    public let createdAt: Date
}

public actor HeartCheckinRepository {
    private let context: ModelContext

    public init(container: ModelContainer) {
        context = ModelContext(container)
    }

    /// Newest first.
    public func all() -> [HeartCheckinRecord] {
        let descriptor = FetchDescriptor<HeartCheckin>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
        return ((try? context.fetch(descriptor)) ?? []).compactMap { model in
            HeartState(rawValue: model.state).map { HeartCheckinRecord(state: $0, createdAt: model.createdAt) }
        }
    }

    public func latest() -> HeartCheckinRecord? {
        all().first
    }

    public func record(_ state: HeartState, at date: Date) throws {
        context.insert(HeartCheckin(state: state.rawValue, createdAt: date))
        try context.save()
    }
}
