import Foundation
import Testing
import UsoolData
import UsoolDomain
import UsoolUI
@testable import UsoolFeatures

// G3-05, prayer times: the schedule comes from the cache and API through PrayerTimesRepository, with the device
// calculator for any day the API has not given; Today reads the next prayer and the day's ticks from it.

/// Fixed Toronto times on every date: Fajr 5:00, sunrise 6:30, Zuhr 12:00, ʿAsr 15:00 (Hanafi 15:40), Maghrib 17:00,
/// ʿIshaʾ 18:30.
struct FixedCalculator: DeviceCalculator {
    func times(
        on date: CivilDate, at place: PrayerPlace, in timeZone: TimeZone, method: PrayerCalculationMethod
    ) -> DeviceDayTimes? {
        func local(_ hour: Int, _ minute: Int) -> Date {
            date.instant(at: ClockTime(hour: hour, minute: minute)!, in: TodayFixture.calendar)!
        }
        return DeviceDayTimes(
            fajr: local(5, 0), sunrise: local(6, 30), zuhr: local(12, 0), asr: local(15, 0),
            asrHanafi: local(15, 40), maghrib: local(17, 0), isha: local(18, 30)
        )
    }
}

/// A remote that is never reached (no API address in the build, or offline).
struct UnreachableRemote: PrayerTimesRemote {
    func prayerTimes(_ request: PrayerTimesRequest) async throws -> [PrayerDayPayload] {
        throw URLError(.notConnectedToInternet)
    }
}

/// A remote that gives one day, the request's first date, ʿAsr an hour apart by school, and the Hijri date.
struct OneDayRemote: PrayerTimesRemote {
    func prayerTimes(_ request: PrayerTimesRequest) async throws -> [PrayerDayPayload] {
        let day = PrayerDayPayload(
            date: request.from, fajr: "05:10", sunrise: "06:40", zuhr: "12:05",
            asr: request.school == 2 ? "15:45" : "15:05", maghrib: "17:05", isha: "18:35",
            hijri: .init(day: 19, month: 6, monthName: "Jumada al-Thani", year: 1448)
        )
        return [day]
    }
}

enum TodayFixture {
    static let toronto = TimeZone(identifier: "America/Toronto")!
    static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = toronto
        return calendar
    }
    static let day = CivilDate(year: 2026, month: 11, day: 29)

    static func at(_ hour: Int, _ minute: Int, on date: CivilDate = day) -> Date {
        date.instant(at: ClockTime(hour: hour, minute: minute)!, in: calendar)!
    }

    static let place = PrayerSettings(
        latitude: 43.6532, longitude: -79.3832, timeZone: toronto, method: .isna
    )

    static func schedule() -> PrayerSchedule {
        PrayerSchedule.build(
            api: APIPrayerTimes(), device: FixedCalculator(), dates: CivilDate.window(from: day, days: 2),
            context: place.context
        )
    }

    static func loader(_ remote: some PrayerTimesRemote, now: Date) throws -> PrayerScheduleLoader {
        let clock = LocalClock(now: { now }, calendar: calendar, timeZone: toronto)
        let repository = PrayerTimesRepository(
            container: try UsoolModelContainer.inMemory(), remote: remote, clock: clock
        )
        return PrayerScheduleLoader(repository: repository, device: FixedCalculator())
    }
}

@Suite("PrayerScheduleLoader")
struct PrayerScheduleLoaderTests {
    @Test func aProfileWithAPlaceHasPrayerSettings() throws {
        let profile = ProfileRecord(
            school: "hanafi", locationMode: "city", latitude: 43.6532, longitude: -79.3832,
            timeZoneId: "America/Toronto", calcMethod: 2, createdAt: Date()
        )
        let settings = try #require(PrayerSettings(profile: profile))
        #expect(settings.method == .isna)
        #expect(settings.timeZone == TodayFixture.toronto)
        let none = ProfileRecord(school: "unsure", locationMode: "none", createdAt: Date())
        #expect(PrayerSettings(profile: none) == nil)
    }

    @Test func offlineEveryDayComesFromTheDevice() async throws {
        let now = TodayFixture.at(13, 0)
        let loader = try TodayFixture.loader(UnreachableRemote(), now: now)
        let schedule = await loader.schedule(for: TodayFixture.place, now: now)
        let today = try #require(schedule.day(for: TodayFixture.day))
        #expect(today.source == .device)
        #expect(today.zuhr == TodayFixture.at(12, 0))
        #expect(schedule.day(for: TodayFixture.day.adding(days: PrayerTimesRepository.windowDays - 1)) != nil)
    }

    @Test func theAPIsDayWinsAndKeepsItsHijriDate() async throws {
        let now = TodayFixture.at(13, 0)
        let loader = try TodayFixture.loader(OneDayRemote(), now: now)
        let schedule = await loader.schedule(for: TodayFixture.place, now: now)
        let today = try #require(schedule.day(for: TodayFixture.day))
        #expect(today.source == .api)
        #expect(today.zuhr == TodayFixture.at(12, 5))
        #expect(today.asrHanafi == TodayFixture.at(15, 45))
        #expect(today.hijri.monthName == "Jumada al-Thani")
        #expect(schedule.day(for: TodayFixture.day.adding(days: 1))?.source == .device)
    }

    @Test func aPayloadMapsToTheDomainsAPIDayUnchanged() throws {
        let payload = PrayerDayPayload(
            date: "2026-11-29", fajr: "06:04", sunrise: "07:22", zuhr: "12:06", asr: "14:24", maghrib: "16:43",
            isha: "18:08", hijri: .init(day: 19, month: 6, monthName: "Jumada al-Thani", year: 1448),
            avoid: .init(
                sunrise: .init(start: "07:22", end: "07:37"), beforeNoon: .init(start: "11:56", end: "12:06"),
                sunset: .init(start: "16:28", end: "16:43")
            )
        )
        let day = try #require(APIPrayerDay(payload))
        #expect(day.date == TodayFixture.day)
        #expect([day.fajr, day.sunrise, day.zuhr, day.asr, day.maghrib, day.isha]
            == ["06:04", "07:22", "12:06", "14:24", "16:43", "18:08"])
        #expect(day.hijri == APIHijriDate(day: 19, month: 6, monthName: "Jumada al-Thani", year: 1448))
        #expect(day.avoid?.beforeNoon == APIClockSpan(start: "11:56", end: "12:06"))
    }
}

@Suite("TodayPrayers")
struct TodayPrayersTests {
    private func prayers(
        at now: Date, school: SchoolOfLaw = .maliki, prayed: Set<PrayerName> = []
    ) -> TodayPrayers {
        TodayPrayers.build(schedule: TodayFixture.schedule(), school: school, prayed: prayed, now: now)
    }

    @Test func prayersThatHaveBegunCanBeTickedAndLaterOnesHaveNotStarted() throws {
        let today = prayers(at: TodayFixture.at(15, 10), prayed: [.fajr])
        #expect(today.ticks.map(\.name) == PrayerName.allCases)
        #expect(today.ticks.map(\.state) == [.done, .todo, .todo, .notStarted, .notStarted])
        #expect(today.next?.name == .maghrib)
    }

    @Test func aHanafiSeesTheHanafiAsrAsTheTime() throws {
        let before = prayers(at: TodayFixture.at(15, 10), school: .hanafi)
        let asr = try #require(before.ticks.first { $0.name == .asr })
        #expect(asr.time == TodayFixture.at(15, 40))
        #expect(asr.state == .notStarted, "Hanafi ʿAsr has not begun at 15:10")
        #expect(before.next?.name == .asr)
        #expect(before.next?.description == .asrHanafi(standardAsr: TodayFixture.at(15, 0)))
    }

    @Test func afterIshaTheNextPrayerIsTomorrowsFajr() throws {
        let late = prayers(at: TodayFixture.at(23, 59), prayed: Set(PrayerName.allCases))
        #expect(late.next?.name == .fajr)
        #expect(late.next?.date == TodayFixture.day.adding(days: 1))
        #expect(late.ticks.allSatisfy { $0.state == .done })
    }

    @Test func atMidnightTheTicksAreTheNewDaysAndNoneHasBegun() throws {
        let midnight = TodayFixture.at(0, 0, on: TodayFixture.day.adding(days: 1))
        let today = prayers(at: midnight)
        #expect(today.day?.date == TodayFixture.day.adding(days: 1))
        #expect(today.ticks.allSatisfy { $0.state == .notStarted })
    }

    @Test func noScheduleMeansNoTicks() {
        let empty = PrayerSchedule(days: [], calendar: TodayFixture.calendar)
        let today = TodayPrayers.build(schedule: empty, school: .maliki, prayed: [], now: TodayFixture.at(12, 0))
        #expect(today.ticks.isEmpty)
        #expect(today.next == nil)
    }
}

@Suite("TodayPrayerWords")
struct TodayPrayerWordsTests {
    private func content() throws -> TodayContent {
        TodayContent(copy: try CatalogFixture.copy(), locale: Locale(identifier: "en_US"))
    }

    private func plain(_ text: String) -> String {
        text.replacingOccurrences(of: "\u{202F}", with: " ")
    }

    @Test func theNamesAreTheCatalogs() throws {
        let content = try content()
        for name in PrayerName.allCases {
            #expect(content.name(of: name) == CatalogFixture.value(of: "today.prayer.\(name.rawValue)"))
        }
    }

    @Test func timesAreOnThePlacesClockWithAndWithoutTheHalfOfTheDay() throws {
        let content = try content()
        let asr = TodayFixture.at(14, 24)
        #expect(plain(content.time(asr, in: TodayFixture.toronto)) == "2:24 PM")
        #expect(content.shortTime(asr, in: TodayFixture.toronto) == "2:24")
    }

    @Test func theDescriptionFillsItsTimes() throws {
        let content = try content()
        let asr = content.description(.asr(hanafiAsr: TodayFixture.at(15, 1)), in: TodayFixture.toronto)
        #expect(plain(asr).hasSuffix("(twice its length for Hanafis: 3:01 PM)."))
        #expect(!asr.contains("{"))
        let zuhr = content.description(.zuhr, in: TodayFixture.toronto)
        #expect(zuhr == CatalogFixture.value(of: "today.prayerDesc.zuhr"))
    }

    @Test func eachTickSaysItsState() throws {
        let content = try content()
        let time = TodayFixture.at(18, 8)
        #expect(plain(content.spoken(.isha, time: time, state: .done, in: TodayFixture.toronto))
            == "ʿIshaʾ, 6:08 PM, prayed")
        #expect(plain(content.spoken(.isha, time: time, state: .todo, in: TodayFixture.toronto))
            == "ʿIshaʾ, 6:08 PM, not marked yet. Double-tap to mark as prayed.")
        #expect(plain(content.spoken(.isha, time: time, state: .notStarted, in: TodayFixture.toronto))
            == "ʿIshaʾ starts at 6:08 PM.")
    }

    @Test func theUndoToastSplitsTheMessageFromItsButton() throws {
        let content = try content()
        let undo = content.undo(.asr)
        #expect(undo.message == "Marked ʿAsr as prayed.")
        #expect(undo.action == "Undo")
    }

    @Test func theGreetingAddsTheHijriDateWhenItHasAName() throws {
        let content = try content()
        let named = HijriDate(day: 19, month: 6, year: 1448, monthName: "Jumada al-Thani", source: .api)
        #expect(content.greeting(hijri: named) == "Assalamu alaykum · 19 Jumada al-Thani")
        let unnamed = HijriDate(day: 19, month: 6, year: 1448, monthName: nil, source: .device)
        #expect(content.greeting(hijri: unnamed) == "Assalamu alaykum")
        #expect(content.greeting(hijri: nil) == "Assalamu alaykum")
    }
}

@MainActor
@Suite("TodayModel prayers")
struct TodayModelPrayerTests {
    @Test func aTickIsSavedForTheDayAndUndoTakesItBack() async throws {
        let now = TodayFixture.at(15, 10)
        let clock = LocalClock(now: { now }, calendar: TodayFixture.calendar, timeZone: TodayFixture.toronto)
        let log = PrayerLogRepository(container: try UsoolModelContainer.inMemory(), clock: clock)
        let model = TodayModel(store: try PackFixture.store(), startPoint: .new, school: .maliki)
        model.show(TodayFixture.schedule())
        await model.reload(prayers: log)
        #expect(model.prayers(now: now)?.ticks.first { $0.name == .zuhr }?.state == .todo)
        await model.setPrayed(.zuhr, true, in: log)
        #expect(model.prayers(now: now)?.ticks.first { $0.name == .zuhr }?.state == .done)
        #expect(await log.prayedToday() == [.zuhr])
        await model.setPrayed(.zuhr, false, in: log)
        #expect(await log.prayedToday().isEmpty)
        #expect(model.prayers(now: now)?.ticks.first { $0.name == .zuhr }?.state == .todo)
    }

    @Test func withNoScheduleThereAreNoPrayers() throws {
        let model = TodayModel(store: try PackFixture.store(), startPoint: .new, school: .maliki)
        #expect(model.prayers(now: TodayFixture.at(12, 0)) == nil)
    }
}
