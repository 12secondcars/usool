import Foundation
import Testing
import UsoolContent
import UsoolData
@testable import UsoolFeatures

// G3-01 / ARCHITECTURE §4.4: the startup work the Opening waits for.

@Suite("AppStartup")
struct AppStartupTests {
    private let now = Date(timeIntervalSince1970: 1_796_000_000)

    private func startup(_ arguments: [String]) -> AppStartup {
        AppStartup(
            options: LaunchOptions(arguments: ["Usool"] + arguments),
            contentFiles: { try PackFixture.files() },
            appVersion: "1.0.0",
            now: { now }
        )
    }

    @Test func aFreshStoreIsAFirstLaunch() async throws {
        let session = try await startup(["-usool-in-memory-store"]).run()
        #expect(session.isFirstLaunch)
        #expect(session.profile == nil)
        #expect(session.content.lessons.count == PackFixture.lessonCount)
    }

    @Test func theReturningSeedHasFinishedWelcomeAndTheTour() async throws {
        let session = try await startup(["-usool-in-memory-store", "-usool-seed", "returning"]).run()
        #expect(!session.isFirstLaunch)
        let profile = try #require(session.profile)
        #expect(profile.welcomeCompletedAt == now)
        #expect(profile.tourCompletedAt == now)
        #expect(profile.startPoint == "new")
        #expect(profile.school == "unsure")
        // The seed stores no place: precise location is never invented.
        #expect(profile.latitude == nil)
        #expect(profile.longitude == nil)
    }

    /// G3-05: the same user with Toronto chosen as their city (a chosen city, never a device location), so Today has
    /// prayer times in a UI test.
    @Test func theTorontoSeedHasChosenACity() async throws {
        let session = try await startup(["-usool-in-memory-store", "-usool-seed", "returning-toronto"]).run()
        let profile = try #require(session.profile)
        #expect(profile.tourCompletedAt == now)
        #expect(profile.locationMode == "city")
        #expect(profile.latitude == 43.65)
        #expect(profile.longitude == -79.38)
        #expect(profile.timeZoneId == "America/Toronto")
        let settings = try #require(PrayerSettings(profile: profile))
        #expect(settings.method == .isna)
    }

    /// A seed only ever goes into a throwaway store.
    @Test func aSeedWithoutTheInMemoryStoreIsIgnored() {
        let options = LaunchOptions(arguments: ["Usool", "-usool-seed", "returning"])
        #expect(AppStartup.effectiveSeed(for: options) == nil)
    }

    @Test func aBrokenPackFailsStartup() async {
        let broken = AppStartup(
            options: LaunchOptions(arguments: ["Usool", "-usool-in-memory-store"]),
            contentFiles: { ContentPackFiles(pack: Data("{}".utf8), manifest: Data("{}".utf8)) },
            appVersion: "1.0.0",
            now: { now }
        )
        await #expect(throws: (any Error).self) { try await broken.run() }
    }
}

extension PackFixture {
    static func files() throws -> ContentPackFiles {
        let base = root.appending(path: "ios/Usool/Resources")
        return ContentPackFiles(
            pack: try Data(contentsOf: base.appending(path: "content-pack.json")),
            manifest: try Data(contentsOf: base.appending(path: "manifest.json"))
        )
    }

    /// Read from the pack, never typed.
    static var lessonCount: Int { (try? store().lessons.count) ?? -1 }
}
