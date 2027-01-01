import Foundation
import SwiftData
import Testing
@testable import UsoolData

struct RepositoryTests {
    private let container: ModelContainer

    init() throws {
        container = try UsoolModelContainer.inMemory()
    }

    @Test("DB-1 fresh install: every repository starts empty on a new container")
    func db1FreshInstallRepositoriesAreEmpty() async throws {
        let clock = Fixture.clock(Fixture.date(2026, 11, 29, 12, 0))
        #expect(await ProfileRepository(container: container).profile() == nil)
        #expect(await LessonProgressRepository(container: container).all().isEmpty)
        #expect(await CheckinRepository(container: container).all().isEmpty)
        #expect(await ReflectionRepository(container: container).all().isEmpty)
        #expect(await PrayerLogRepository(container: container, clock: clock).prayedToday().isEmpty)
        #expect(await DhikrRepository(container: container, clock: clock).countToday() == 0)
        #expect(await HeartCheckinRepository(container: container).all().isEmpty)
        #expect(UsoolSchemaV1.models.count == 10)
    }

    // MARK: Profile

    @Test("Profile saves, reads back and updates the single row")
    func profileUpsert() async throws {
        let repo = ProfileRepository(container: container)
        let created = Fixture.date(2026, 11, 29, 9, 0)
        try await repo.save(ProfileRecord(school: "unsure", locationMode: "none", createdAt: created))
        var record = try #require(await repo.profile())
        #expect(record.school == "unsure")
        #expect(record.calcMethod == 2)
        record.school = "maliki"
        record.startPoint = "new"
        record.intention = "To pray"
        try await repo.save(record)
        let again = try #require(await repo.profile())
        #expect(again.school == "maliki")
        #expect(again.startPoint == "new")
        let count = try ModelContext(container).fetchCount(FetchDescriptor<Profile>())
        #expect(count == 1)
    }

    // MARK: Lesson progress

    @Test("Lesson progress starts, records the last block, completes, and never regresses")
    func lessonProgress() async throws {
        let repo = LessonProgressRepository(container: container)
        let early = Fixture.date(2026, 11, 29, 9, 0)
        let later = Fixture.date(2026, 11, 29, 9, 30)
        try await repo.start(lessonId: "1.1", contentVersion: "1", at: early)
        try await repo.setLastBlock("b3", lessonId: "1.1")
        var current = try #require(await repo.progress(for: "1.1"))
        #expect(current.status == .inProgress)
        #expect(current.startedAt == early)
        #expect(current.lastBlockId == "b3")
        try await repo.complete(lessonId: "1.1", contentVersion: "1", at: later)
        try await repo.start(lessonId: "1.1", contentVersion: "1", at: later)
        current = try #require(await repo.progress(for: "1.1"))
        #expect(current.status == .completed)
        #expect(current.completedAt == later)
        #expect(current.startedAt == early)
        #expect(await repo.completedLessonIds() == ["1.1"])
        #expect(await repo.progress(for: "9.9") == nil)
    }

    @Test("Completing a lesson that was never started records both dates")
    func completeWithoutStart() async throws {
        let repo = LessonProgressRepository(container: container)
        let stamp = Fixture.date(2026, 11, 29, 9, 0)
        try await repo.complete(lessonId: "1.2", contentVersion: "1", at: stamp)
        let current = try #require(await repo.progress(for: "1.2"))
        #expect(current.startedAt == stamp && current.completedAt == stamp)
    }

    // MARK: Check-ins

    @Test("Check-in attempts number themselves per lesson, oldest first")
    func checkinAttempts() async throws {
        let repo = CheckinRepository(container: container)
        let stamp = Fixture.date(2026, 11, 29, 9, 0)
        let one = try await repo.record(lessonId: "2.1", score: 1, total: 3, answers: [0, 1, 2], at: stamp)
        let two = try await repo.record(
            lessonId: "2.1", score: 3, total: 3, answers: [1, 1, 1], at: stamp.addingTimeInterval(60)
        )
        let other = try await repo.record(lessonId: "2.2", score: 2, total: 3, answers: [0, 0, 0], at: stamp)
        #expect(one.attemptNo == 1 && two.attemptNo == 2 && other.attemptNo == 1)
        let attempts = await repo.attempts(for: "2.1")
        #expect(attempts.map(\.score) == [1, 3])
        #expect(attempts.last?.answers == [1, 1, 1])
        #expect(await repo.all().count == 3)
    }

    // MARK: Reflection notes

    @Test("One reflection note per lesson: saving again replaces the text")
    func reflectionUnique() async throws {
        let repo = ReflectionRepository(container: container)
        let stamp = Fixture.date(2026, 11, 29, 9, 0)
        try await repo.save(lessonId: "1.1", text: "first", at: stamp)
        try await repo.save(lessonId: "1.1", text: "second", at: stamp.addingTimeInterval(5))
        try await repo.save(lessonId: "1.2", text: "other", at: stamp)
        let note = try #require(await repo.note(for: "1.1"))
        #expect(note.text == "second")
        #expect(note.updatedAt == stamp.addingTimeInterval(5))
        #expect(await repo.all().count == 2)
        try await repo.delete(lessonId: "1.1")
        #expect(await repo.note(for: "1.1") == nil)
    }

    @Test("Reflection notes live in a store that uses complete file protection")
    func reflectionProtection() {
        #expect(ReflectionRepository.fileProtection == .complete)
        #expect(UsoolModelContainer.storeProtection == .complete)
    }

    // MARK: Prayer log and PR-4

    @Test("Prayer toggle marks then unmarks (unmark deletes the row)")
    func prayerToggle() async throws {
        let repo = PrayerLogRepository(container: container, clock: Fixture.clock(Fixture.date(2026, 11, 29, 12, 30)))
        #expect(try await repo.toggle(.asr) == true)
        #expect(try await repo.toggle(.fajr) == true)
        #expect(await repo.prayedToday() == [.asr, .fajr])
        #expect(try await repo.toggle(.asr) == false)
        #expect(await repo.prayedToday() == [.fajr])
        #expect(try ModelContext(container).fetchCount(FetchDescriptor<PrayerLogEntry>()) == 1)
    }

    @Test("PR-4 ticks reset at local midnight 23:59:59 to 00:00:00, in Toronto")
    func pr4PrayerTicksResetAtLocalMidnight() async throws {
        let midnight = Fixture.date(2026, 11, 29, 23, 59, 59)
        let before = PrayerLogRepository(container: container, clock: Fixture.clock(midnight))
        let after = PrayerLogRepository(container: container, clock: Fixture.clock(Fixture.date(2026, 11, 30, 0, 0, 0)))
        _ = try await before.toggle(.isha)
        #expect(await before.prayedToday() == [.isha])
        #expect(await after.prayedToday().isEmpty)
        #expect(await after.prayed(onDayOf: Fixture.date(2026, 11, 29, 20, 0)) == [.isha])
    }

    @Test("PR-4 the day key follows the injected time zone, not UTC")
    func pr4DayKeyUsesInjectedTimeZone() {
        // 29 Nov 22:00 in Toronto is 30 Nov 03:00 UTC.
        let instant = Fixture.date(2026, 11, 29, 22, 0)
        #expect(LocalDay.key(for: instant, calendar: Fixture.calendar, timeZone: Fixture.toronto) == "2026-11-29")
        #expect(LocalDay.key(for: instant, calendar: Fixture.calendar, timeZone: Fixture.utc) == "2026-11-30")
    }

    @Test("PR-4 DST: a tick on the 23-hour spring-forward day resets at that day's local midnight")
    func pr4DaylightSaving() async throws {
        let late = PrayerLogRepository(container: container, clock: Fixture.clock(Fixture.date(2026, 3, 8, 23, 59, 59)))
        let next = PrayerLogRepository(container: container, clock: Fixture.clock(Fixture.date(2026, 3, 9, 0, 0, 0)))
        _ = try await late.toggle(.maghrib)
        #expect(await late.prayedToday() == [.maghrib])
        #expect(await next.prayedToday().isEmpty)
    }

    // MARK: Dhikr

    @Test("PR-4 dhikr counter increments per local date and resets at local midnight")
    func pr4DhikrResetsAtLocalMidnight() async throws {
        let before = DhikrRepository(container: container, clock: Fixture.clock(Fixture.date(2026, 11, 29, 23, 59, 59)))
        let after = DhikrRepository(container: container, clock: Fixture.clock(Fixture.date(2026, 11, 30, 0, 0, 0)))
        #expect(try await before.increment() == 1)
        #expect(try await before.increment() == 2)
        #expect(await before.countToday() == 2)
        #expect(await after.countToday() == 0)
        #expect(try await after.increment() == 1)
        #expect(await before.countToday() == 2)
        #expect(try ModelContext(container).fetchCount(FetchDescriptor<DhikrLog>()) == 2)
    }

    // MARK: Heart check-ins

    @Test("Heart check-ins are appended and listed newest first")
    func heartCheckins() async throws {
        let repo = HeartCheckinRepository(container: container)
        let stamp = Fixture.date(2026, 11, 29, 9, 0)
        try await repo.record(.ease, at: stamp)
        try await repo.record(.hardship, at: stamp.addingTimeInterval(60))
        let all = await repo.all()
        #expect(all.map(\.state) == [.hardship, .ease])
        #expect(await repo.latest()?.state == .hardship)
    }

    // MARK: Settings

    @Test("Settings defaults: showArabic on, analyticsOptIn off, notesLock off, notifications off")
    func settingsDefaults() {
        let prefs = SettingsRepository(defaults: Fixture.freshDefaults())
        #expect(prefs.showArabic == true)
        #expect(prefs.analyticsOptIn == false)
        #expect(prefs.notesLockEnabled == false)
        #expect(prefs.firstPrayerCelebrated == false)
        #expect(prefs.essentialsCardShown == false)
        #expect(prefs.pathFilter == "essentials")
        #expect(prefs.currency == nil)
        #expect(prefs.quietHours == nil)
        for prayer in LoggedPrayer.allCases { #expect(prefs.notificationsEnabled(for: prayer) == false) }
    }

    @Test("Settings round trip, including per-prayer switches and quiet hours")
    func settingsRoundTrip() {
        let prefs = SettingsRepository(defaults: Fixture.freshDefaults())
        prefs.showArabic = false
        prefs.analyticsOptIn = true
        prefs.pathFilter = "all"
        prefs.currency = "USD"
        prefs.setNotifications(true, for: .fajr)
        prefs.quietHours = QuietHours(startMinute: 22 * 60, endMinute: 4 * 60)
        #expect(prefs.showArabic == false && prefs.analyticsOptIn)
        #expect(prefs.pathFilter == "all" && prefs.currency == "USD")
        #expect(prefs.notificationsEnabled(for: .fajr) && !prefs.notificationsEnabled(for: .asr))
        #expect(prefs.quietHours == QuietHours(startMinute: 1320, endMinute: 240))
        prefs.quietHours = nil
        #expect(prefs.quietHours == nil)
        #expect(prefs.asrTime == nil)
        prefs.asrTime = "standard"
        #expect(prefs.asrTime == "standard")
        #expect(!prefs.remindersOffered)
        prefs.remindersOffered = true
        #expect(prefs.remindersOffered)
        #expect(prefs.partnerSlug == nil)
        prefs.partnerSlug = "masjid-al-noor"
        #expect(prefs.partnerSlug == "masjid-al-noor")
    }
}
