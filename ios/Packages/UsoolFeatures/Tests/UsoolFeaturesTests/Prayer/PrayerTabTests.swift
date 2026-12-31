import Foundation
import Testing
import UsoolContent
import UsoolData
import UsoolDomain
import UsoolUI
@testable import UsoolFeatures

// G3-11, the Prayer tab (PRD 6.10, frame 07): the day's five prayers with the next one outlined, the qiblah, the
// fast, the times to avoid, lesson 3.7's checklist, the method footnote and "Mark this lesson as learned".

@MainActor
@Suite("Prayer tab")
struct PrayerTabTests {
    private let zone = TodayFixture.toronto

    private func day(at hour: Int, _ minute: Int = 0, school: SchoolOfLaw = .maliki) throws -> PrayerTabDay {
        try #require(PrayerTabDay.build(
            schedule: TodayFixture.schedule(), school: school, now: TodayFixture.at(hour, minute)
        ))
    }

    private func content() throws -> PrayerTabContent { PrayerTabContent(copy: try CatalogFixture.copy()) }

    // MARK: The day

    @Test func theDayHasFivePrayersWithTheirUnitsAndWhetherTheFirstTwoAreAloud() throws {
        let prayers = try day(at: 13).prayers
        #expect(prayers.map(\.name) == [.fajr, .zuhr, .asr, .maghrib, .isha])
        #expect(prayers.map(\.units) == [2, 4, 4, 3, 4])
        #expect(prayers.map(\.firstTwoAloud) == [true, false, false, true, true])
    }

    @Test func theNextPrayerIsTheOneOutlined() throws {
        #expect(try day(at: 13).prayers.filter(\.isNext).map(\.name) == [.asr])
        #expect(try day(at: 4).prayers.filter(\.isNext).map(\.name) == [.fajr])
    }

    @Test func afterIshaNoneOfTodaysPrayersIsNext() throws {
        #expect(try day(at: 23, 59).prayers.allSatisfy { !$0.isNext })
    }

    @Test func aHanafiReaderSeesTheHanafiAsrAsTheMainTime() throws {
        let asr = try #require(try day(at: 13, school: .hanafi).prayers.first { $0.name == .asr })
        #expect(asr.time == TodayFixture.at(15, 40))
        let standard = try #require(try day(at: 13).prayers.first { $0.name == .asr })
        #expect(standard.time == TodayFixture.at(15, 0))
    }

    @Test func theFastRunsFromFajrToMaghrib() throws {
        let today = try day(at: 13)
        #expect(today.suhurEnds == TodayFixture.at(5, 0))
        #expect(today.iftar == TodayFixture.at(17, 0))
        #expect(today.fastLength == 12 * 3600)
    }

    @Test func aDayWithoutItsTimesBuildsNothing() {
        let empty = PrayerSchedule(days: [], calendar: TodayFixture.calendar)
        #expect(PrayerTabDay.build(schedule: empty, school: .maliki, now: TodayFixture.at(13, 0)) == nil)
    }

    // MARK: The words

    @Test func theWindowsFillInTheirTimes() throws {
        let words = try content()
        let today = try day(at: 13)
        let fajr = words.window(.fajr, on: today, in: zone)
        #expect(fajr == CatalogFixture.value(of: "prayerTab.window.fajr")?
            .replacingOccurrences(of: "{sunrise}", with: words.time(TodayFixture.at(6, 30), in: zone)))
        let asr = words.window(.asr, on: today, in: zone)
        #expect(asr.hasSuffix("\(words.time(TodayFixture.at(15, 40), in: zone)) today."))
        let hanafi = words.window(.asr, on: try day(at: 13, school: .hanafi), in: zone)
        #expect(hanafi.hasSuffix("\(words.time(TodayFixture.at(15, 0), in: zone)) today."))
        #expect(words.window(.isha, on: today, in: zone) == CatalogFixture.value(of: "prayerTab.window.isha"))
    }

    @Test func theFootnoteNamesTheMethodAndTheOtherAsr() throws {
        let words = try content()
        let note = words.footnote(method: .isna, on: try day(at: 13), in: zone)
        #expect(note.hasPrefix("Times: ISNA method."))
        #expect(note.hasSuffix("Hanafi ʿAsr \(words.time(TodayFixture.at(15, 40), in: zone))."))
        let hanafi = words.footnote(method: .isna, on: try day(at: 13, school: .hanafi), in: zone)
        #expect(hanafi.hasSuffix("ʿAsr \(words.time(TodayFixture.at(15, 0), in: zone))."))
        for method in PrayerCalculationMethod.allCases {
            #expect(!words.methodName(method).isEmpty)
        }
    }

    @Test func thePlaceAndDateAreJoinedWithAMiddleDot() throws {
        let words = try content()
        let date = TodayFixture.at(13, 0)
        #expect(words.placeDate(place: "Toronto", date: date, in: zone) == "Toronto · Sun 29 Nov 2026")
        #expect(words.placeDate(place: nil, date: date, in: zone) == "Sun 29 Nov 2026")
    }

    @Test func theHijriLineNeedsTheAPIsMonthName() throws {
        let words = try content()
        let named = HijriDate(day: 19, month: 6, year: 1448, monthName: "Jumada al-Thani", source: .api)
        #expect(words.hijri(named) == "19 Jumada al-Thani 1448 AH")
        #expect(words.hijri(HijriDate(day: 19, month: 6, year: 1448, monthName: nil, source: .device)) == nil)
    }

    @Test func theFastAndAvoidSpansAreShownAsTheFramePrintsThem() throws {
        let words = PrayerTabContent(copy: try CatalogFixture.copy(), locale: Locale(identifier: "en_US"))
        let today = try day(at: 13)
        #expect(words.length(12 * 3600 + 39 * 60).value == "12h 39m")
        let spans = words.avoid(today.avoid, in: zone)
        #expect(spans.map(\.label) == ["Sunrise", "Before noon", "Sunset"])
        #expect(spans.allSatisfy { $0.span.contains("–") && !$0.spokenSpan.isEmpty })
    }

    @Test func theScreensWordsAreTheCatalogs() throws {
        let words = try content()
        #expect(words.title == CatalogFixture.value(of: "prayerTab.title"))
        #expect(words.howToPray == CatalogFixture.value(of: "prayerTab.howToPray"))
        #expect(words.markLearned == CatalogFixture.value(of: "prayerTab.markLearned"))
        #expect(words.deviceNote == CatalogFixture.value(of: "error.timesOffline.body"))
        #expect(words.englishName(.fajr) == CatalogFixture.value(of: "prayerTab.en.fajr"))
    }

    // MARK: The lesson

    @Test func theTabIsThePacksPrayerTimesLessonAndLinksToTheWalkthrough() throws {
        let store = try PackFixture.store()
        let model = PrayerTabModel(store: store, school: .maliki)
        #expect(model.lesson?.template == .prayerTimes)
        #expect(store.lesson(id: try #require(model.walkthroughLessonId))?.template == .prayerSteps)
    }

    @Test func markingTheLessonLearnedCompletesItAndOpensItsCheckIn() async throws {
        let store = try PackFixture.store()
        let progress = LessonProgressRepository(container: try UsoolModelContainer.inMemory())
        let model = PrayerTabModel(store: store, school: .maliki)
        let lesson = try #require(model.lesson)
        await model.reload(progress: progress)
        #expect(!model.isLearned)
        let exit = await model.markLearned(in: progress, at: TodayFixture.at(13, 0))
        #expect(await progress.completedLessonIds().contains(lesson.id))
        #expect(model.isLearned)
        #expect(exit == lesson.checkInId.map { _ in AppRoute.checkIn(lessonId: lesson.id) })
    }
}
