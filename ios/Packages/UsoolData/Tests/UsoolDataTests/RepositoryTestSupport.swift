import Foundation
import SwiftData
@testable import UsoolData

/// Fixed dates in Toronto (the project's test fixture city).
enum Fixture {
    static let toronto = TimeZone(identifier: "America/Toronto")!
    static let utc = TimeZone(identifier: "UTC")!
    static let calendar = Calendar(identifier: .gregorian)

    static func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int, _ second: Int = 0) -> Date {
        var cal = calendar
        cal.timeZone = toronto
        let parts = DateComponents(year: year, month: month, day: day, hour: hour, minute: minute, second: second)
        return cal.date(from: parts)!
    }

    static func clock(_ now: Date) -> LocalClock {
        LocalClock(now: { now }, calendar: calendar, timeZone: toronto)
    }

    static func freshDefaults() -> UserDefaults {
        let suite = "usool.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        return defaults
    }
}
