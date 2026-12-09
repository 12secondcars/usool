import Foundation
import Testing
@testable import UsoolPlatform

extension AdhanAngleGuardTests {
    /// The sweep's judge on times it must not let through, made from a real day by moving its unnoted times: Fajr 40
    /// min early and ʿIshaʾ 40 min late (the sun well past the angle), and ʿIshaʾ an hour before Maghrib.
    @Test("The sweep's judge fails an unnoted early Fajr, late ʿIshaʾ, or ʿIshaʾ on the wrong night")
    func judgeFailsPastTheAngleAndTheWrongNight() throws {
        let place = Place(
            name: "Toronto, ISNA, 21 Mar 2027", latitude: 43.6532, longitude: -79.3832, zone: "America/Toronto",
            date: DateComponents(year: 2027, month: 3, day: 21), method: .isna
        )
        let adhan = try #require(Calculator.adhanRun(try place.request()))
        #expect(adhan.highLatitude == nil)
        func problems(_ shown: Date, morning: Bool) -> [String] {
            let prayer = Judged(
                label: morning ? "Fajr" : "ʿIshaʾ", adhan: shown, shown: shown, adhanNoted: false, shownNoted: false,
                angle: 15, morning: morning
            )
            var sweep = Sweep()
            Self.judgeKept(prayer, place: place, limits: nil, from: adhan, into: &sweep)
            return sweep.problems
        }
        #expect(problems(adhan.fajr, morning: true).isEmpty)
        #expect(problems(adhan.isha, morning: false).isEmpty)
        #expect(problems(adhan.fajr.addingTimeInterval(-40 * 60), morning: true).first?.contains("past") == true)
        #expect(problems(adhan.isha.addingTimeInterval(40 * 60), morning: false).first?.contains("past") == true)
        #expect(problems(adhan.maghrib.addingTimeInterval(-3_600), morning: false).first?.contains("wrong") == true)
    }
}
