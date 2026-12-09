import Foundation
import Testing
@testable import UsoolPlatform

/// Red tests from the G1-01 to G1-08 doubt review, run against the vendored Adhan Swift 1.5.0. Each one is a defect
/// for the owner to fix; never skip or loosen it.
@Suite("Doubt review G1 prayer (device)")
struct DoubtG1PrayerPlatformTests {
    let calculator = AdhanPrayerCalculator()

    /// `day(on:)` says it gives "times for the civil date in `date`", but Adhan reads the date as a UTC day and puts
    /// solar noon on it by longitude. West of 180° in a UTC+13 zone that is the next local day: asking for 29 Nov in
    /// Apia gives Zuhr 12:17 on 30 Nov (Tonga, Kiritimati and Chatham do the same). Pago Pago, at almost the same
    /// longitude but UTC-11, really is on 29 Nov, so no answer that ignores the zone can be right for both. Offline,
    /// the schedule would label 30 Nov's times as 29 Nov and skip the rest of today's prayers.
    @Test("PR-9 doubt: device times for 29 Nov fall on 29 Nov on the place's own clock (Apia, UTC+13)")
    func apiaTimesFallOnTheRequestedDate() throws {
        let day = try #require(calculator.day(
            on: DateComponents(year: 2026, month: 11, day: 29), latitude: -13.8333, longitude: -171.7667,
            timeZone: TimeZone(identifier: "Pacific/Apia")!, method: .isna
        ))
        var apia = Calendar(identifier: .gregorian)
        apia.timeZone = try #require(TimeZone(identifier: "Pacific/Apia"))
        let zuhrDay = apia.dateComponents([.year, .month, .day], from: day.zuhr)
        #expect(zuhrDay == DateComponents(year: 2026, month: 11, day: 29), "Zuhr falls on \(zuhrDay)")
    }

    /// Adhan's recommended rule is a seventh of the night only for `latitude > 48`, so 48° south and beyond gets the
    /// middle of the night. Adhan bounds Fajr with the night after its own date, so each night's ʿIshaʾ and the next
    /// morning's Fajr both sit near the midpoint, and while nights lengthen ʿIshaʾ lands at or after the next Fajr:
    /// Punta Arenas, 2 Jan 2027, ʿIshaʾ (of 1 Jan) 01:48, Fajr 01:47. 28 such nights in 2027 there; the mirror
    /// latitude in the north has none.
    @Test("PR-8 doubt: each night's ʿIshaʾ begins before the next day's Fajr (Punta Arenas, 53°S, January 2027)")
    func ishaBeforeNextFajrSouthOf48() throws {
        var previous: AdhanPrayerCalculator.Day?
        var crossings: [String] = []
        for dayOfMonth in 1...31 {
            let day = try #require(calculator.day(
                on: DateComponents(year: 2027, month: 1, day: dayOfMonth), latitude: -53.1638, longitude: -70.9171,
                timeZone: TimeZone(identifier: "America/Punta_Arenas")!, method: .isna
            ))
            if let previous, previous.isha >= day.fajr {
                let isha = clockText(previous.isha, zone: "America/Punta_Arenas")
                let fajr = clockText(day.fajr, zone: "America/Punta_Arenas")
                crossings.append("\(dayOfMonth) Jan: ʿIshaʾ \(isha), Fajr \(fajr)")
            }
            previous = day
        }
        #expect(crossings.isEmpty, "\(crossings.count) nights, first: \(crossings.prefix(3))")
    }
}
