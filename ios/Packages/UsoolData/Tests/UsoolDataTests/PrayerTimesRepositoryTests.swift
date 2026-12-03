import Foundation
import SwiftData
import Testing
@testable import UsoolData

/// A fake remote that records every request and can fail or hang.
actor FakeRemote: PrayerTimesRemote {
    enum Mode { case full, fail, hang, partial }
    private(set) var requests: [PrayerTimesRequest] = []
    var mode: Mode = .full

    func setMode(_ mode: Mode) { self.mode = mode }

    func prayerTimes(_ request: PrayerTimesRequest) async throws -> [PrayerDayPayload] {
        requests.append(request)
        switch mode {
        case .fail: throw URLError(.notConnectedToInternet)
        case .hang: try await Task.sleep(for: .seconds(30))
        case .full, .partial: break
        }
        let count = mode == .partial ? min(request.days, 3) : request.days
        return (0..<count).map { offset in
            PrayerDayPayload(
                date: Self.key(request.from, plus: offset), fajr: "05:00", sunrise: "06:30", zuhr: "12:00",
                asr: request.school == 2 ? "16:00" : "15:00", maghrib: "17:00", isha: "18:30"
            )
        }
    }

    static func key(_ start: String, plus days: Int) -> String {
        var cal = Fixture.calendar
        cal.timeZone = Fixture.toronto
        let parts = start.split(separator: "-").compactMap { Int($0) }
        let base = cal.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2], hour: 12))!
        return LocalDay.key(
            for: cal.date(byAdding: .day, value: days, to: base)!, calendar: cal, timeZone: Fixture.toronto
        )
    }
}

/// Mutable clock for tests that move time forward.
final class TickingClock: @unchecked Sendable {
    private let lock = NSLock()
    private var current: Date
    init(_ date: Date) { current = date }
    var now: Date { lock.withLock { current } }
    func set(_ date: Date) { lock.withLock { current = date } }
    var clock: LocalClock {
        LocalClock(now: { self.now }, calendar: Fixture.calendar, timeZone: Fixture.toronto)
    }
}

struct PrayerTimesRepositoryTests {
    private let container: ModelContainer
    private let time = TickingClock(Fixture.date(2026, 11, 29, 9, 0))
    private let remote = FakeRemote()
    // Full precision, as the device reports it.
    private let latitude = 43.653226
    private let longitude = -79.383184

    init() throws {
        container = try UsoolModelContainer.inMemory()
    }

    private func repository(timeout: Duration = .milliseconds(2500)) -> PrayerTimesRepository {
        PrayerTimesRepository(container: container, remote: remote, clock: time.clock, timeout: timeout)
    }

    private func rows() throws -> [PrayerTimesCache] {
        try ModelContext(container).fetch(FetchDescriptor<PrayerTimesCache>())
    }

    @Test("PR-9 miss: fetches both schools for a 30 day window and stores them with source api")
    func missFetchesBothSchools() async throws {
        let window = try await repository().times(latitude: latitude, longitude: longitude, method: 2)
        let requests = await remote.requests
        #expect(Set(requests.map(\.school)) == [1, 2])
        #expect(requests.allSatisfy { $0.days == 30 && $0.from == "2026-11-29" && $0.method == 2 })
        #expect(window.standard.count == 30 && window.hanafi.count == 30)
        #expect(window.standard.first?.asr == "15:00" && window.hanafi.first?.asr == "16:00")
        #expect(window.source == .api && window.missingDates.isEmpty)
        let stored = try rows()
        #expect(stored.count == 60 && stored.allSatisfy { $0.source == "api" })
        #expect(Set(stored.map(\.school)) == [1, 2])
    }

    @Test("PR-9 hit: a full cache makes no network call, and a second open the same day makes none either")
    func hitMakesNoCall() async throws {
        let repo = repository()
        _ = try await repo.times(latitude: latitude, longitude: longitude, method: 2)
        time.set(Fixture.date(2026, 11, 29, 21, 0))
        let again = try await repo.times(latitude: latitude, longitude: longitude, method: 2)
        #expect(await remote.requests.count == 2) // one refresh = school 1 and school 2
        #expect(again.fetchedFromNetwork == false && again.standard.count == 30)
    }

    @Test("PR-9 the window rolls forward the next day with one more refresh, not more")
    func rollsForward() async throws {
        let repo = repository()
        _ = try await repo.times(latitude: latitude, longitude: longitude, method: 2)
        time.set(Fixture.date(2026, 11, 30, 0, 5))
        let next = try await repo.times(latitude: latitude, longitude: longitude, method: 2)
        #expect(await remote.requests.count == 4)
        #expect(next.standard.count == 30 && next.standard.first?.date == "2026-11-30")
        _ = try await repo.times(latitude: latitude, longitude: longitude, method: 2)
        #expect(await remote.requests.count == 4)
        // Yesterday's rows are gone.
        #expect(try rows().allSatisfy { $0.date >= "2026-11-30" })
    }

    @Test("PR-9 only the missing tail of the window is requested when the cache is partly full")
    func partialCacheRequestsTheGap() async throws {
        _ = try await repository().times(latitude: latitude, longitude: longitude, method: 2)
        time.set(Fixture.date(2026, 12, 1, 9, 0))
        _ = try await repository().times(latitude: latitude, longitude: longitude, method: 2)
        let last = await remote.requests.suffix(2)
        #expect(last.allSatisfy { $0.from == "2026-12-29" && $0.days == 2 })
    }

    @Test("PR-9 offline with no cache: no api days, source device, and the failed call is not repeated at once")
    func offlineNoCache() async throws {
        await remote.setMode(.fail)
        let repo = repository()
        let window = try await repo.times(latitude: latitude, longitude: longitude, method: 2)
        #expect(window.source == .device && window.standard.isEmpty && window.hanafi.isEmpty)
        #expect(window.missingDates.count == 30 && window.fetchedFromNetwork == false)
        let calls = await remote.requests.count
        _ = try await repo.times(latitude: latitude, longitude: longitude, method: 2)
        #expect(await remote.requests.count == calls)
        // After the back-off a new try is made, and it can succeed.
        await remote.setMode(.full)
        time.set(Fixture.date(2026, 11, 29, 10, 30))
        let later = try await repo.times(latitude: latitude, longitude: longitude, method: 2)
        #expect(later.source == .api && later.standard.count == 30)
    }

    @Test("PR-9 the back-off after a failed refresh is exactly one hour: no call at 59:59, a call at 60:00")
    func failureBackoffIsOneHour() async throws {
        #expect(PrayerTimesRepository.failureBackoff == 3600)
        await remote.setMode(.fail)
        let repo = repository()
        _ = try await repo.times(latitude: latitude, longitude: longitude, method: 2)
        let first = await remote.requests.count
        time.set(Fixture.date(2026, 11, 29, 9, 59, 59))
        _ = try await repo.times(latitude: latitude, longitude: longitude, method: 2)
        #expect(await remote.requests.count == first)
        time.set(Fixture.date(2026, 11, 29, 10, 0, 0))
        _ = try await repo.times(latitude: latitude, longitude: longitude, method: 2)
        #expect(await remote.requests.count > first)
    }

    @Test("SP-7 attempt markers and the last-area record stay at one row each however often the area changes")
    func markersAreBounded() async throws {
        let repo = repository()
        for (lat, lon) in [(43.65, -79.38), (45.50, -73.57), (51.05, -114.07), (43.65, -79.38)] {
            _ = try await repo.times(latitude: lat, longitude: lon, method: 2)
        }
        let keys = try ModelContext(container).fetch(FetchDescriptor<RemoteCache>()).map(\.key)
        #expect(keys.filter { $0.hasPrefix("prayerTimes.attempt.") }.count == 1)
        #expect(keys.filter { $0 == "prayerTimes.context" }.count == 1)
        #expect(Set(try rows().map(\.areaKey)) == ["43.65,-79.38"])
    }

    @Test("PR-9 stale on error: cached days are served when the refresh fails, the rest are missing")
    func staleOnError() async throws {
        _ = try await repository().times(latitude: latitude, longitude: longitude, method: 2)
        time.set(Fixture.date(2026, 12, 2, 9, 0))
        await remote.setMode(.fail)
        let window = try await repository().times(latitude: latitude, longitude: longitude, method: 2)
        #expect(window.standard.count == 27 && window.hanafi.count == 27)
        #expect(window.missingDates.count == 3 && window.source == .device)
    }

    @Test("PR-9 a slow server is cut off at the timeout and treated as offline")
    func timeout() async throws {
        await remote.setMode(.hang)
        let window = try await repository(timeout: .milliseconds(50))
            .times(latitude: latitude, longitude: longitude, method: 2)
        #expect(window.source == .device && window.standard.isEmpty)
    }

    @Test("PR-9 a short API answer is kept, the gap is missing, and it is not asked again today")
    func partialAnswer() async throws {
        await remote.setMode(.partial)
        let repo = repository()
        let window = try await repo.times(latitude: latitude, longitude: longitude, method: 2)
        #expect(window.standard.count == 3 && window.missingDates.count == 27)
        let calls = await remote.requests.count
        _ = try await repo.times(latitude: latitude, longitude: longitude, method: 2)
        #expect(await remote.requests.count == calls)
    }

    @Test("PR-7 a change of area, method or time zone requires a rebuild; jitter inside one area does not")
    func invalidation() async throws {
        let repo = repository()
        let first = try await repo.times(latitude: latitude, longitude: longitude, method: 2)
        #expect(first.requiresRebuild)
        let jitter = try await repo.times(latitude: 43.6549, longitude: -79.3849, method: 2)
        #expect(jitter.requiresRebuild == false)
        let method = try await repo.times(latitude: latitude, longitude: longitude, method: 3)
        #expect(method.requiresRebuild)
        let area = try await repo.times(latitude: 53.5461, longitude: -113.4938, method: 3)
        #expect(area.requiresRebuild)
        #expect(Set(try rows().map(\.areaKey)) == ["53.55,-113.49"])
        let current = time
        let zoneClock = LocalClock(now: { current.now }, calendar: Fixture.calendar, timeZone: Fixture.utc)
        let zoned = PrayerTimesRepository(container: container, remote: remote, clock: zoneClock)
        let moved = try await zoned.times(latitude: 53.5461, longitude: -113.4938, method: 3)
        #expect(moved.requiresRebuild)
    }

    @Test("PR-9 rounding: a full-precision coordinate reaches neither the request nor the store")
    func roundingProof() async throws {
        _ = try await repository().times(latitude: latitude, longitude: longitude, method: 2)
        let requests = await remote.requests
        #expect(requests.allSatisfy { $0.area.key == "43.65,-79.38" })
        #expect(requests.allSatisfy { $0.area.latitude == 43.65 && $0.area.longitude == -79.38 })
        let context = ModelContext(container)
        var haystack: [String] = try context.fetch(FetchDescriptor<PrayerTimesCache>()).flatMap {
            [$0.areaKey, $0.date, String(bytes: $0.payload, encoding: .utf8) ?? ""]
        }
        for entry in try context.fetch(FetchDescriptor<RemoteCache>()) {
            haystack += [entry.key, String(bytes: entry.payload, encoding: .utf8) ?? ""]
        }
        for text in haystack {
            #expect(!text.contains("653226") && !text.contains("383184"))
        }
        #expect(PrayerArea(latitude: -0.001, longitude: 0.004).key == "0.00,0.00")
    }
}
