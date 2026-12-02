import Foundation
import SwiftData
import Testing
@testable import UsoolData

@MainActor
struct SchemaV1Tests {
    private let now = Date(timeIntervalSince1970: 1_796_000_000)

    @Test func schemaV1ListsTheTenModels() {
        let names = Set(UsoolSchemaV1.models.map { String(describing: $0) })
        #expect(names == [
            "Profile", "LessonProgress", "CheckinAttempt", "ReflectionNote", "PrayerLogEntry",
            "DhikrLog", "HeartCheckin", "PrayerTimesCache", "RemoteCache", "NotificationSchedule",
        ])
        #expect(UsoolSchemaV1.versionIdentifier == Schema.Version(1, 0, 0))
        #expect(UsoolMigrationPlan.schemas.count == 1)
        #expect(UsoolMigrationPlan.stages.isEmpty)
    }

    /// DB-1: a fresh in-memory container stores and reads back every model.
    @Test func freshContainerHoldsAllTenModels() throws {
        let container = try UsoolModelContainer.inMemory()
        let context = container.mainContext
        context.insert(Profile(school: "unsure", locationMode: "none", createdAt: now))
        context.insert(LessonProgress(lessonId: "1.1", status: "inProgress", startedAt: now, contentVersion: "1"))
        context.insert(CheckinAttempt(
            lessonId: "1.4", attemptNo: 1, score: 2, total: 3, answers: [0, 2, 1], createdAt: now
        ))
        context.insert(ReflectionNote(lessonId: "1.1", text: "note", updatedAt: now))
        context.insert(PrayerLogEntry(date: "2026-11-29", prayer: "fajr", markedAt: now))
        context.insert(DhikrLog(date: "2026-11-29", kind: "salawat", count: 3))
        context.insert(HeartCheckin(state: "ease", createdAt: now))
        context.insert(PrayerTimesCache(
            date: "2026-11-29", areaKey: "43.65,-79.38", method: 2, school: 1,
            payload: Data("{}".utf8), source: "api", fetchedAt: now
        ))
        context.insert(RemoteCache(key: "nisab.CAD", payload: Data("{}".utf8), fetchedAt: now, expiresAt: now))
        context.insert(NotificationSchedule(prayer: "fajr", fireAt: now, requestId: "fajr-2026-11-29"))
        try context.save()

        #expect(try context.fetchCount(FetchDescriptor<Profile>()) == 1)
        #expect(try context.fetchCount(FetchDescriptor<LessonProgress>()) == 1)
        #expect(try context.fetchCount(FetchDescriptor<CheckinAttempt>()) == 1)
        #expect(try context.fetchCount(FetchDescriptor<ReflectionNote>()) == 1)
        #expect(try context.fetchCount(FetchDescriptor<PrayerLogEntry>()) == 1)
        #expect(try context.fetchCount(FetchDescriptor<DhikrLog>()) == 1)
        #expect(try context.fetchCount(FetchDescriptor<HeartCheckin>()) == 1)
        #expect(try context.fetchCount(FetchDescriptor<PrayerTimesCache>()) == 1)
        #expect(try context.fetchCount(FetchDescriptor<RemoteCache>()) == 1)
        #expect(try context.fetchCount(FetchDescriptor<NotificationSchedule>()) == 1)
    }

    @Test func profileDefaultsToISNAMethod() throws {
        let profile = Profile(school: "hanafi", locationMode: "device", createdAt: now)
        #expect(profile.calcMethod == 2)
        #expect(profile.latitude == nil)
        #expect(profile.longitude == nil)
    }

    @Test func prayerLogEntryIsUniqueOnDateAndPrayer() throws {
        let container = try UsoolModelContainer.inMemory()
        let context = container.mainContext
        context.insert(PrayerLogEntry(date: "2026-11-29", prayer: "fajr", markedAt: now))
        try context.save()
        context.insert(PrayerLogEntry(date: "2026-11-29", prayer: "fajr", markedAt: now.addingTimeInterval(60)))
        context.insert(PrayerLogEntry(date: "2026-11-29", prayer: "zuhr", markedAt: now))
        context.insert(PrayerLogEntry(date: "2026-11-30", prayer: "fajr", markedAt: now))
        try context.save()

        let entries = try context.fetch(FetchDescriptor<PrayerLogEntry>())
        #expect(entries.count == 3)
        let fajr = entries.filter { $0.date == "2026-11-29" && $0.prayer == "fajr" }
        #expect(fajr.count == 1)
    }

    @Test func prayerTimesCacheIsUniqueOnDateAreaMethodAndSchool() throws {
        let container = try UsoolModelContainer.inMemory()
        let context = container.mainContext
        func entry(_ date: String, _ area: String, _ method: Int, _ school: Int) -> PrayerTimesCache {
            PrayerTimesCache(
                date: date, areaKey: area, method: method, school: school,
                payload: Data("{}".utf8), source: "api", fetchedAt: now
            )
        }
        context.insert(entry("2026-11-29", "43.65,-79.38", 2, 1))
        try context.save()
        context.insert(entry("2026-11-29", "43.65,-79.38", 2, 1))
        context.insert(entry("2026-11-29", "43.65,-79.38", 2, 2))
        context.insert(entry("2026-11-29", "43.65,-79.38", 3, 1))
        context.insert(entry("2026-11-29", "53.55,-113.49", 2, 1))
        context.insert(entry("2026-11-30", "43.65,-79.38", 2, 1))
        try context.save()

        #expect(try context.fetchCount(FetchDescriptor<PrayerTimesCache>()) == 5)
    }

    @Test func onDiskContainerWritesTheStoreWithCompleteProtection() throws {
        let directory = FileManager.default.temporaryDirectory
            .appending(path: "UsoolDataTests-\(UUID().uuidString)", directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "Usool.store")

        let container = try UsoolModelContainer.onDisk(url: url)
        container.mainContext.insert(HeartCheckin(state: "obey", createdAt: now))
        try container.mainContext.save()

        #expect(FileManager.default.fileExists(atPath: url.path()))
        #expect(UsoolModelContainer.storeProtection == .complete)
        #if !targetEnvironment(simulator)
        // The simulator has no Data Protection and reports no protection class; devices do.
        let attributes = try FileManager.default.attributesOfItem(atPath: directory.path())
        #expect(attributes[.protectionKey] as? FileProtectionType == .complete)
        #endif

        let reopened = try UsoolModelContainer.onDisk(url: url)
        #expect(try reopened.mainContext.fetchCount(FetchDescriptor<HeartCheckin>()) == 1)
    }
}
