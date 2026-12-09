import Foundation
import Testing
@testable import UsoolDomain

/// Iqaluit, 2027-06-21, as Adhan Swift calculates it with ISNA (America/Iqaluit, EDT).
struct IqaluitStub: DeviceCalculator {
    static let calendar = Calendar.gregorian("America/Iqaluit")
    static let note = HighLatitudeNote(rule: .seventhOfTheNight, prayers: [.fajr, .isha])

    func times(
        on date: CivilDate, at place: PrayerPlace, in timeZone: TimeZone, method: PrayerCalculationMethod
    ) -> DeviceDayTimes? {
        func local(_ hour: Int, _ minute: Int) -> Date { Self.calendar.instant(date, hour, minute) }
        return DeviceDayTimes(
            fajr: local(1, 44), sunrise: local(2, 11), zuhr: local(12, 37), asr: local(17, 28),
            asrHanafi: local(18, 50), maghrib: local(23, 1), isha: local(23, 28), highLatitude: Self.note
        )
    }
}

@Suite("High-latitude rule")
struct HighLatitudeTests {
    let iqaluit = PrayerContext(
        place: PrayerPlace(latitude: 63.7467, longitude: -68.5170), method: .isna, calendar: IqaluitStub.calendar
    )
    let midsummer = CivilDate(year: 2027, month: 6, day: 21)

    @Test("PR-8 Iqaluit 2027-06-21: Fajr and ʿIshaʾ are defined and the day carries the rule note for the UI")
    func iqaluitCarriesTheNote() throws {
        let schedule = PrayerSchedule.build(
            api: APIPrayerTimes(), device: IqaluitStub(), dates: [midsummer], context: iqaluit
        )
        let day = try #require(schedule.day(for: midsummer))
        #expect(day.highLatitude == IqaluitStub.note)
        #expect(day.highLatitude?.rule == .seventhOfTheNight)
        #expect(day.highLatitude?.prayers == [.fajr, .isha])
        #expect(clockText(day.fajr, in: IqaluitStub.calendar) == "1:44 AM")
        #expect(clockText(day.isha, in: IqaluitStub.calendar) == "11:28 PM")
        #expect(day.prayers(for: .maliki).map(\.name) == PrayerName.allCases)
    }

    @Test("API days carry no note: what the API does at high latitudes is still to be confirmed (PRD §11 Q4)")
    func apiDaysHaveNoNote() throws {
        let day = try #require(Toronto.twoDaySchedule().day(for: Toronto.snapshotDay))
        #expect(day.highLatitude == nil)
    }

    @Test("Device days without the rule carry no note")
    func ordinaryDeviceDaysHaveNoNote() throws {
        let schedule = PrayerSchedule.build(
            api: APIPrayerTimes(), device: StubCalculator(), dates: [Toronto.snapshotDay], context: Toronto.context
        )
        #expect(try #require(schedule.day(for: Toronto.snapshotDay)).highLatitude == nil)
    }

    struct RegionCase: Sendable {
        let region: String?
        let method: PrayerCalculationMethod
    }

    @Test("Until H-04 is answered: ISNA in North America (and when unknown), Muslim World League elsewhere",
          arguments: [
              RegionCase(region: "CA", method: .isna),
              RegionCase(region: "US", method: .isna),
              RegionCase(region: "ca", method: .isna),
              RegionCase(region: nil, method: .isna),
              RegionCase(region: "GB", method: .muslimWorldLeague),
              RegionCase(region: "MX", method: .muslimWorldLeague),
              RegionCase(region: "SA", method: .muslimWorldLeague),
              RegionCase(region: "ID", method: .muslimWorldLeague),
          ])
    func conservativeDefaultMethod(_ testCase: RegionCase) {
        #expect(PrayerCalculationMethod.conservativeDefault(forRegion: testCase.region) == testCase.method)
    }
}
