import Foundation
import SwiftData
import Testing
@testable import UsoolData

/// A defect found by the second G1 privacy gate (code-reviewer, 3 Dec 2026). Red until the owner fixes it.
///
/// `RemoteRoute.fasting` keys each row by area and civil date (`fasting.43.65,-79.38.2026-11-29`). A new row is
/// written every day fasting is looked up, and nothing deletes a past one: once its date has gone the row can
/// never be read again (the stale fallback looks up today's key), so it is only a dated list of the areas the
/// user was in. It is kept until Reset, and Export leaves `RemoteCache` out, so the user cannot see it.
/// `docs/privacy.md` §1.1 says `RemoteCache` rows are kept "until `expiresAt`".
struct PrivacyGate2FastingCacheTests {
    @Test("SP-7 fasting rows for past dates are removed, so RemoteCache keeps no dated list of areas")
    func pastFastingRowsDoNotAccumulate() async throws {
        let container = try UsoolModelContainer.inMemory()
        let time = TickingClock(Fixture.date(2026, 11, 29, 9, 0))
        let repo = RemoteCacheRepository(container: container, clock: time.clock)
        let toronto = PrayerArea(latitude: 43.65, longitude: -79.38)
        let montreal = PrayerArea(latitude: 45.50, longitude: -73.57)

        _ = try await repo.fasting(area: toronto) { _ in Data("29".utf8) }
        time.set(Fixture.date(2026, 11, 30, 9, 0))
        _ = try await repo.fasting(area: montreal) { _ in Data("30".utf8) }
        time.set(Fixture.date(2026, 12, 1, 9, 0))
        _ = try await repo.fasting(area: toronto) { _ in Data("1".utf8) }

        let keys = try ModelContext(container).fetch(FetchDescriptor<RemoteCache>())
            .map(\.key)
            .filter { $0.hasPrefix("fasting.") }
            .sorted()
        #expect(keys == ["fasting.43.65,-79.38.2026-12-01"])
    }
}
