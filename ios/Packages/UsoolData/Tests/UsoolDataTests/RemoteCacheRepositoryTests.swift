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
}
