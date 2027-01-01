import Foundation
import SwiftData
import Testing
@testable import UsoolData

struct ExportResetTests {
    private let container: ModelContainer
    private let now = Fixture.date(2026, 11, 29, 12, 0)

    init() throws {
        container = try UsoolModelContainer.inMemory()
    }

    /// Fills every model, including caches that must stay out of the export.
    private func populate() throws {
        let context = ModelContext(container)
        context.insert(Profile(
            startPoint: "new", school: "hanafi", intention: "To pray", welcomeCompletedAt: now, tourCompletedAt: now,
            locationMode: "device", placeName: "Toronto", latitude: 43.653226, longitude: -79.383184,
            timeZoneId: "America/Toronto", calcMethod: 2, createdAt: now
        ))
        context.insert(LessonProgress(
            lessonId: "1.1", status: "completed", startedAt: now, completedAt: now,
            lastBlockId: "b2", contentVersion: "1"
        ))
        context.insert(CheckinAttempt(
            lessonId: "1.4", attemptNo: 1, score: 2, total: 3, answers: [0, 2, 1], createdAt: now
        ))
        context.insert(ReflectionNote(lessonId: "1.1", text: "private words", updatedAt: now))
        context.insert(PrayerLogEntry(date: "2026-11-29", prayer: "fajr", markedAt: now))
        context.insert(DhikrLog(date: "2026-11-29", kind: "salawat", count: 33))
        context.insert(HeartCheckin(state: "ease", createdAt: now))
        context.insert(PrayerTimesCache(
            date: "2026-11-29", areaKey: "43.65,-79.38", method: 2, school: 1,
            payload: Data("{}".utf8), source: "api", fetchedAt: now
        ))
        context.insert(RemoteCache(key: "nisab.CAD", payload: Data("{}".utf8), fetchedAt: now, expiresAt: now))
        context.insert(NotificationSchedule(prayer: "fajr", fireAt: now, requestId: "fajr-2026-11-29"))
        try context.save()
    }

    private func exportedData() async throws -> Data {
        let exportTime = now
        return try await DataExporter(container: container, now: { exportTime }).export()
    }

    private func exported() async throws -> [String: Any] {
        let data = try await exportedData()
        return try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    @Test("DB-4 export is valid JSON with exactly the user models and nothing else")
    func db4ExportKeySet() async throws {
        try populate()
        let json = try await exported()
        #expect(Set(json.keys) == [
            "formatVersion", "exportedAt", "profile", "lessonProgress", "checkinAttempts",
            "reflectionNotes", "prayerLog", "dhikr", "heartCheckins",
        ])
        let profile = try #require(json["profile"] as? [String: Any])
        #expect(Set(profile.keys) == [
            "startPoint", "school", "intention", "welcomeCompletedAt", "tourCompletedAt",
            "locationMode", "placeName", "timeZoneId", "calcMethod", "createdAt",
        ])
        func first(_ key: String) throws -> [String: Any] {
            let rows = try #require(json[key] as? [[String: Any]])
            #expect(rows.count == 1)
            return try #require(rows.first)
        }
        let progressKeys: Set<String> = [
            "lessonId", "status", "startedAt", "completedAt", "lastBlockId", "contentVersion",
        ]
        #expect(Set(try first("lessonProgress").keys) == progressKeys)
        let attemptKeys: Set<String> = ["lessonId", "attemptNo", "score", "total", "answers", "createdAt"]
        #expect(Set(try first("checkinAttempts").keys) == attemptKeys)
        #expect(Set(try first("reflectionNotes").keys) == ["lessonId", "text", "updatedAt"])
        #expect(Set(try first("prayerLog").keys) == ["date", "prayer", "markedAt"])
        #expect(Set(try first("dhikr").keys) == ["date", "kind", "count"])
        #expect(Set(try first("heartCheckins").keys) == ["state", "createdAt"])
        #expect(try first("reflectionNotes")["text"] as? String == "private words")
    }

    @Test("DB-4 export carries no coordinates, area keys, cache payloads or notification ids")
    func db4ExportLeaksNothing() async throws {
        try populate()
        let text = try #require(String(data: try await exportedData(), encoding: .utf8))
        for forbidden in ["43.65", "79.38", "latitude", "longitude", "areaKey", "nisab", "requestId", "fajr-2026"] {
            #expect(!text.contains(forbidden), "export contains \(forbidden)")
        }
    }

    @Test("DB-4 export of an empty store is valid JSON with empty collections")
    func db4EmptyExport() async throws {
        let json = try await exported()
        #expect(json["profile"] == nil || json["profile"] is NSNull)
        #expect((json["prayerLog"] as? [Any])?.isEmpty == true)
        #expect(json["formatVersion"] as? Int == 1)
    }

    @Test("DB-5 reset deletes every model and every setting except the analytics choice")
    func db5ResetKeepsOnlyAnalyticsChoice() async throws {
        try populate()
        let settings = SettingsRepository(defaults: Fixture.freshDefaults())
        settings.showArabic = false
        settings.analyticsOptIn = true
        settings.notesLockEnabled = true
        settings.firstPrayerCelebrated = true
        settings.essentialsCardShown = true
        settings.pathFilter = "all"
        settings.currency = "USD"
        settings.setNotifications(true, for: .isha)
        settings.quietHours = QuietHours(startMinute: 0, endMinute: 60)
        settings.asrTime = "hanafi"
        settings.remindersOffered = true
        settings.partnerSlug = "masjid-al-noor"

        try await DataResetter(container: container, settings: settings).resetProgress()

        let context = ModelContext(container)
        #expect(try context.fetchCount(FetchDescriptor<Profile>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<LessonProgress>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<CheckinAttempt>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<ReflectionNote>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<PrayerLogEntry>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<DhikrLog>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<HeartCheckin>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<PrayerTimesCache>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<RemoteCache>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<NotificationSchedule>()) == 0)

        #expect(settings.analyticsOptIn == true)
        #expect(settings.showArabic == true)
        #expect(settings.notesLockEnabled == false)
        #expect(settings.firstPrayerCelebrated == false)
        #expect(settings.essentialsCardShown == false)
        #expect(settings.pathFilter == "essentials")
        #expect(settings.currency == nil)
        #expect(settings.notificationsEnabled(for: .isha) == false)
        #expect(settings.quietHours == nil)
        #expect(settings.asrTime == nil)
        #expect(!settings.remindersOffered)
        #expect(settings.partnerSlug == nil)
    }

    @Test("DB-5 reset leaves an opted-out analytics choice opted out")
    func db5ResetKeepsOptOut() async throws {
        let settings = SettingsRepository(defaults: Fixture.freshDefaults())
        try await DataResetter(container: container, settings: settings).resetProgress()
        #expect(settings.analyticsOptIn == false)
    }
}
