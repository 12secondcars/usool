import Foundation
import Testing
@testable import UsoolDomain

@Suite("Filling gaps in the API's times from the device")
struct DeviceFallbackTests {
    let dec1 = CivilDate(year: 2026, month: 12, day: 1)

    @Test("PR-9 a date missing from the API payload is calculated on the device and marked source = device")
    func missingDateComesFromTheDevice() throws {
        let schedule = PrayerSchedule.build(
            api: Toronto.api,
            device: StubCalculator(),
            dates: [Toronto.snapshotDay, Toronto.nextDay, dec1],
            context: Toronto.context
        )
        #expect(schedule.days.map(\.date) == [Toronto.snapshotDay, Toronto.nextDay, dec1])
        #expect(schedule.days.map(\.source) == [.api, .api, .device])
        #expect(schedule.unavailable.isEmpty)

        let filled = try #require(schedule.day(for: dec1))
        #expect(clockText(filled.fajr) == "5:00 AM")
        #expect(clockText(filled.asrHanafi) == "3:40 PM")
        #expect(filled.prayers(for: .hanafi).allSatisfy { $0.source == .device })

        let fromAPI = try #require(schedule.day(for: Toronto.snapshotDay))
        #expect(clockText(fromAPI.fajr) == "6:04 AM")
    }

    @Test("A date needs both ʿAsr payloads to count as the API's; otherwise the whole day is the device's")
    func halfAPayloadIsNotEnough() {
        let onlyStandard = APIPrayerTimes(standard: [Toronto.standard], hanafi: [])
        let onlyHanafi = APIPrayerTimes(standard: [], hanafi: [Toronto.hanafi])
        for api in [onlyStandard, onlyHanafi] {
            let schedule = PrayerSchedule.build(
                api: api, device: StubCalculator(), dates: [Toronto.snapshotDay], context: Toronto.context
            )
            #expect(schedule.days.map(\.source) == [.device])
        }
    }

    @Test("A payload that does not make sense is replaced by the device's day, not shown")
    func nonsenseIsReplaced() throws {
        var broken = Toronto.standard
        broken.asr = "25:00"
        let api = APIPrayerTimes(standard: [broken], hanafi: [Toronto.hanafi])
        let schedule = PrayerSchedule.build(
            api: api, device: StubCalculator(), dates: [Toronto.snapshotDay], context: Toronto.context
        )
        let day = try #require(schedule.day(for: Toronto.snapshotDay))
        #expect(day.source == .device)
        #expect(clockText(day.asr) == "3:00 PM")
    }

    @Test("Offline first launch: no API payload at all, every date from the device")
    func offlineFirstLaunch() {
        let dates = (0..<30).map { Toronto.snapshotDay.adding(days: $0) }
        let schedule = PrayerSchedule.build(
            api: APIPrayerTimes(), device: StubCalculator(), dates: dates, context: Toronto.context
        )
        #expect(schedule.days.count == 30)
        #expect(schedule.days.allSatisfy { $0.source == .device })
    }

    @Test("When neither the API nor the device has times, the date is listed as unavailable, never invented")
    func noTimesAnywhere() {
        let device = StubCalculator(noSun: [dec1], scrambled: [Toronto.nextDay])
        let api = APIPrayerTimes(standard: [Toronto.standard], hanafi: [Toronto.hanafi])
        let schedule = PrayerSchedule.build(
            api: api, device: device, dates: [dec1, Toronto.nextDay, Toronto.snapshotDay], context: Toronto.context
        )
        #expect(schedule.days.map(\.date) == [Toronto.snapshotDay])
        #expect(schedule.unavailable == [Toronto.nextDay, dec1])
    }

    @Test("Requested dates are read in order, once each")
    func datesInOrderOnce() {
        let schedule = PrayerSchedule.build(
            api: Toronto.api,
            device: StubCalculator(),
            dates: [Toronto.nextDay, Toronto.snapshotDay, Toronto.nextDay],
            context: Toronto.context
        )
        #expect(schedule.days.map(\.date) == [Toronto.snapshotDay, Toronto.nextDay])
    }

    @Test("If the API lists a date twice, the first entry for each school is used")
    func duplicateAPIDates() throws {
        var later = Toronto.standard
        later.fajr = "06:10"
        var laterHanafi = Toronto.hanafi
        laterHanafi.asr = "15:10"
        let api = APIPrayerTimes(standard: [Toronto.standard, later], hanafi: [Toronto.hanafi, laterHanafi])
        let schedule = PrayerSchedule.build(
            api: api, device: StubCalculator(), dates: [Toronto.snapshotDay], context: Toronto.context
        )
        let day = try #require(schedule.day(for: Toronto.snapshotDay))
        #expect(clockText(day.fajr) == "6:04 AM")
        #expect(clockText(day.asrHanafi) == "3:01 PM")
    }

    @Test("API days outside the requested dates are not used")
    func onlyRequestedDates() {
        let schedule = PrayerSchedule.build(
            api: Toronto.api, device: StubCalculator(), dates: [Toronto.nextDay], context: Toronto.context
        )
        #expect(schedule.days.map(\.date) == [Toronto.nextDay])
    }

    @Test("A window of dates is consecutive calendar days")
    func windowOfDates() {
        let window = CivilDate.window(from: Toronto.snapshotDay, days: 3)
        #expect(window.map(\.description) == ["2026-11-29", "2026-11-30", "2026-12-01"])
        #expect(CivilDate.window(from: Toronto.snapshotDay, days: 0).isEmpty)
    }

    @Test("Calculation methods keep islamicapi.com's numbers (Profile.calcMethod, API method)")
    func methodNumbers() {
        #expect(PrayerCalculationMethod.allCases.map(\.rawValue) == [1, 2, 3, 4, 5])
        #expect(PrayerCalculationMethod(rawValue: 2) == .isna)
        #expect(PrayerCalculationMethod(rawValue: 3) == .muslimWorldLeague)
    }
}
