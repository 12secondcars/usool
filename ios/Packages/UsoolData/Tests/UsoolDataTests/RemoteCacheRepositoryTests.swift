import Foundation
import SwiftData
import Testing
@testable import UsoolData

actor QueryBox {
    private(set) var value: FastingQuery?
    func set(_ query: FastingQuery) { value = query }
}

struct RemoteCacheRepositoryTests {
    private let container: ModelContainer
    private let time = TickingClock(Fixture.date(2026, 11, 29, 9, 0))

    init() throws {
        container = try UsoolModelContainer.inMemory()
    }

    private func repository() -> RemoteCacheRepository {
        RemoteCacheRepository(container: container, clock: time.clock)
    }

    private func data(_ text: String) -> Data { Data(text.utf8) }

    @Test("DB-1 TTLs: nisab 12 h, directory 24 h, config 6 h")
    func ttls() {
        #expect(RemoteRoute.nisab(currency: "CAD").timeToLive == .seconds(12 * 3600))
        #expect(RemoteRoute.directory.timeToLive == .seconds(24 * 3600))
        #expect(RemoteRoute.config.timeToLive == .seconds(6 * 3600))
    }

    @Test("DB-1 fresh entry is served without fetching; an expired one is fetched again")
    func freshAndExpired() async throws {
        let repo = repository()
        let first = try await repo.data(for: .config) { self.data("one") }
        #expect(first.data == data("one") && first.isStale == false && first.fetchedFromNetwork)
        time.set(Fixture.date(2026, 11, 29, 14, 59))
        let cached = try await repo.data(for: .config) { throw URLError(.badServerResponse) }
        #expect(cached.data == data("one") && cached.fetchedFromNetwork == false)
        time.set(Fixture.date(2026, 11, 29, 15, 1))
        let refreshed = try await repo.data(for: .config) { self.data("two") }
        #expect(refreshed.data == data("two") && refreshed.fetchedFromNetwork)
        #expect(try ModelContext(container).fetchCount(FetchDescriptor<RemoteCache>()) == 1)
    }

    @Test("DB-1 an expired entry is served stale when the refresh fails; nothing cached rethrows")
    func staleOnError() async throws {
        let repo = repository()
        await #expect(throws: URLError.self) {
            try await repo.data(for: .directory) { throw URLError(.notConnectedToInternet) }
        }
        _ = try await repo.data(for: .directory) { self.data("partners") }
        time.set(Fixture.date(2026, 11, 30, 10, 0))
        let stale = try await repo.data(for: .directory) { throw URLError(.notConnectedToInternet) }
        #expect(stale.data == data("partners") && stale.isStale)
    }

    @Test("PR-9 fasting: the query carries the rounded area and the device's civil date through one seam")
    func fastingSeam() async throws {
        let repo = repository()
        let area = PrayerArea(latitude: 43.653226, longitude: -79.383184)
        let seen = QueryBox()
        _ = try await repo.fasting(area: area) { query in
            await seen.set(query)
            return self.data("fast")
        }
        let query = try #require(await seen.value)
        #expect(query.area.key == "43.65,-79.38" && query.date == "2026-11-29")
        // Cached for the civil day, fetched again the next day.
        let hit = try await repo.fasting(area: area) { _ in throw URLError(.badServerResponse) }
        #expect(hit.fetchedFromNetwork == false)
        time.set(Fixture.date(2026, 11, 30, 0, 1))
        let next = try await repo.fasting(area: area) { query in
            await seen.set(query)
            return self.data("fast2")
        }
        #expect(next.data == data("fast2") && next.fetchedFromNetwork)
        #expect(await seen.value?.date == "2026-11-30")
        let keys = try ModelContext(container).fetch(FetchDescriptor<RemoteCache>()).map(\.key)
        #expect(keys.allSatisfy { !$0.contains("653226") })
    }

    @Test("SP-7 a change of area drops the fasting row of the old area, even on the same day")
    func areaChangeDropsOldFasting() async throws {
        let repo = repository()
        _ = try await repo.fasting(area: PrayerArea(latitude: 43.65, longitude: -79.38)) { _ in self.data("a") }
        _ = try await repo.fasting(area: PrayerArea(latitude: 45.50, longitude: -73.57)) { _ in self.data("b") }
        let keys = try ModelContext(container).fetch(FetchDescriptor<RemoteCache>()).map(\.key)
        #expect(keys.filter { $0.hasPrefix("fasting.") } == ["fasting.45.50,-73.57.2026-11-29"])
    }

    @Test("SP-7 purging fasting rows leaves nisab, directory and config alone, and a fresh fasting row is still served")
    func purgeIsScopedToFasting() async throws {
        let repo = repository()
        let toronto = PrayerArea(latitude: 43.65, longitude: -79.38)
        _ = try await repo.data(for: .nisab(currency: "CAD")) { self.data("n") }
        _ = try await repo.data(for: .directory) { self.data("d") }
        _ = try await repo.data(for: .config) { self.data("c") }
        _ = try await repo.fasting(area: toronto) { _ in self.data("f") }
        time.set(Fixture.date(2026, 11, 30, 9, 0))
        _ = try await repo.fasting(area: toronto) { _ in self.data("f2") }
        let again = try await repo.fasting(area: toronto) { _ in throw URLError(.notConnectedToInternet) }
        #expect(again.data == data("f2") && again.fetchedFromNetwork == false)
        let keys = try ModelContext(container).fetch(FetchDescriptor<RemoteCache>()).map(\.key).sorted()
        #expect(keys == ["config", "directory", "fasting.43.65,-79.38.2026-11-30", "nisab.CAD"])
    }
}
