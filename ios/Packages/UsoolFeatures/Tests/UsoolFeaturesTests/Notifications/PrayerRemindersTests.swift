import Foundation
import Testing
import UsoolData
import UsoolDomain
import UsoolPlatform
@testable import UsoolFeatures

// G3-20 (PRD §7.2, QA NT-1 to NT-3): reminders follow the settings on every refresh, never more than 60, only
// with permission, and the refresh never asks for it. Toronto, 29 Nov 2026, 13:00, the fixed device times.
@Suite("Prayer reminders")
struct PrayerRemindersTests {
    private static let now = TodayFixture.at(13, 0)
    private static let toronto = ProfileRecord(
        school: "maliki", locationMode: "city", placeName: "Toronto", latitude: 43.6532, longitude: -79.3832,
        timeZoneId: "America/Toronto", calcMethod: 2, createdAt: now
    )

    private struct Fixture {
        let reminders: PrayerReminders
        let center: RecordingNotificationCenter
        let authorizer: ScriptedNotificationAuthorizer
        let settings: SettingsRepository
    }

    private func fixture(_ authorization: NotificationAuthorization = .allowed) throws -> Fixture {
        let center = RecordingNotificationCenter()
        let authorizer = ScriptedNotificationAuthorizer(current: authorization)
        let settings = SettingsRepository(defaults: UserDefaults(suiteName: UUID().uuidString)!)
        let reminders = PrayerReminders(
            scheduler: NotificationScheduler(center: center), authorizer: authorizer, settings: settings,
            loader: try TodayFixture.loader(UnreachableRemote(), now: Self.now), copy: try CatalogFixture.copy(),
            now: { Self.now }
        )
        return Fixture(reminders: reminders, center: center, authorizer: authorizer, settings: settings)
    }

    @Test("Without permission nothing is scheduled, and refreshing never asks")
    func noPermission() async throws {
        let fix = try fixture(.notDetermined)
        fix.settings.setNotifications(true, for: .fajr)
        await fix.reminders.refresh(profile: Self.toronto, school: .maliki)
        #expect(await fix.center.scheduled.isEmpty)
        #expect(await fix.authorizer.requests == 0)
    }

    @Test("Two prayers on: 12 days of each, titled and timed on the place's clock")
    func twoPrayers() async throws {
        let fix = try fixture()
        fix.settings.setNotifications(true, for: .fajr)
        fix.settings.setNotifications(true, for: .asr)
        await fix.reminders.refresh(profile: Self.toronto, school: .maliki)
        let scheduled = await fix.center.scheduled
        #expect(scheduled.count == 24)
        let first = try #require(scheduled.first)
        #expect(first.title == "ʿAsr has begun")
        #expect(first.body.replacingOccurrences(of: "\u{202F}", with: " ") == "3:00 PM")
        #expect(scheduled.filter { $0.title == "Fajr has begun" }.count == 12)
    }

    @Test("All five on stays within 60; Hanafi ʿAsr is reminded at the Hanafi time")
    func allFive() async throws {
        let fix = try fixture()
        for prayer in LoggedPrayer.allCases { fix.settings.setNotifications(true, for: prayer) }
        await fix.reminders.refresh(profile: Self.toronto, school: .hanafi)
        let scheduled = await fix.center.scheduled
        #expect(scheduled.count <= NotificationPlan.maxPending)
        let asr = try #require(scheduled.first { $0.title == "ʿAsr has begun" })
        #expect(asr.body.replacingOccurrences(of: "\u{202F}", with: " ") == "3:40 PM")
    }

    @Test("NT-2: Fajr off and quiet hours remove what they cover on the next refresh")
    func turnedOff() async throws {
        let fix = try fixture()
        for prayer in LoggedPrayer.allCases { fix.settings.setNotifications(true, for: prayer) }
        await fix.reminders.refresh(profile: Self.toronto, school: .maliki)
        fix.settings.setNotifications(false, for: .fajr)
        // 17:30 to 05:00 is quiet: ʿIshaʾ at 18:30 goes too.
        fix.settings.quietHours = QuietHours(startMinute: 17 * 60 + 30, endMinute: 5 * 60)
        await fix.reminders.refresh(profile: Self.toronto, school: .maliki)
        let titles = Set(await fix.center.scheduled.map(\.title))
        #expect(titles == ["Zuhr has begun", "ʿAsr has begun", "Maghrib has begun"])
    }

    @Test("No place, or Reset, removes every prayer reminder")
    func noPlace() async throws {
        let fix = try fixture()
        fix.settings.setNotifications(true, for: .zuhr)
        await fix.reminders.refresh(profile: Self.toronto, school: .maliki)
        #expect(await !fix.center.scheduled.isEmpty)
        await fix.reminders.refresh(profile: nil, school: .maliki)
        #expect(await fix.center.scheduled.isEmpty)
    }
}
