import Foundation

/// A day on the wall calendar where the prayers are, with no time and no zone.
///
/// It keys a day of prayer times, and the prayer ticks and dhikr counter that reset at local midnight.
/// Civil dates are always Gregorian, whatever calendar the device shows.
public struct CivilDate: Hashable, Comparable, Sendable, CustomStringConvertible {
    public let year: Int
    public let month: Int
    public let day: Int

    /// Out-of-range parts roll over the way the Gregorian calendar does (30 Nov + 1 day is 1 Dec).
    public init(year: Int, month: Int, day: Int) {
        let months = year * 12 + (month - 1)
        let (wholeYears, monthIndex) = (months.floorDivided(by: 12), months.floorModulo(12))
        self.init(daysSinceEpoch: Gregorian.days(year: wholeYears, month: monthIndex + 1, day: day))
    }

    /// The civil date a whole number of days after 1970-01-01 (Hinnant's civil_from_days, see `Gregorian`).
    init(daysSinceEpoch: Int) {
        let shifted = daysSinceEpoch + 719_468
        let era = shifted.floorDivided(by: 146_097)
        let dayOfEra = shifted - era * 146_097
        let yearOfEra = (dayOfEra - dayOfEra / 1_460 + dayOfEra / 36_524 - dayOfEra / 146_096) / 365
        let dayOfYear = dayOfEra - (365 * yearOfEra + yearOfEra / 4 - yearOfEra / 100)
        let monthIndex = (5 * dayOfYear + 2) / 153
        day = dayOfYear - (153 * monthIndex + 2) / 5 + 1
        month = monthIndex < 10 ? monthIndex + 3 : monthIndex - 9
        year = yearOfEra + era * 400 + (month <= 2 ? 1 : 0)
    }

    /// Days since 1970-01-01.
    var daysSinceEpoch: Int {
        Gregorian.days(year: year, month: month, day: day)
    }

    /// Reads `YYYY-MM-DD` exactly, and refuses dates that do not exist (2027-02-29).
    public init?(iso text: String) {
        let parts = text.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.map(\.count) == [4, 2, 2],
              parts.allSatisfy({ $0.utf8.allSatisfy { (48...57).contains($0) } }),
              let year = Int(parts[0]), let month = Int(parts[1]), let day = Int(parts[2]) else {
            return nil
        }
        let date = CivilDate(year: year, month: month, day: day)
        guard date.year == year, date.month == month, date.day == day else { return nil }
        self = date
    }

    /// The civil date an instant falls on, read in the calendar's time zone.
    public static func containing(_ instant: Date, in calendar: Calendar) -> CivilDate {
        let civil = Gregorian.inZone(of: calendar)
        return CivilDate(
            year: civil.component(.year, from: instant),
            month: civil.component(.month, from: instant),
            day: civil.component(.day, from: instant)
        )
    }

    /// Calendar-day arithmetic: never 24-hour steps, so daylight saving changes cannot skip or repeat a day.
    public func adding(days: Int) -> CivilDate {
        CivilDate(daysSinceEpoch: daysSinceEpoch + days)
    }

    /// Year to minute of an instant on the local wall clock, with the calendar (Gregorian) and zone set, as a
    /// calendar notification trigger wants them. Seconds are left out: prayer times are whole minutes.
    static func wallClock(of instant: Date, in calendar: Calendar) -> DateComponents {
        Gregorian.inZone(of: calendar).dateComponents(
            [.calendar, .timeZone, .year, .month, .day, .hour, .minute], from: instant
        )
    }

    /// The instant of a local wall-clock time on this date, in the calendar's time zone.
    /// A time that a daylight saving change skips resolves the way Foundation does (moved later by the gap).
    public func instant(at clock: ClockTime, in calendar: Calendar) -> Date? {
        let parts = DateComponents(year: year, month: month, day: day, hour: clock.hour, minute: clock.minute)
        return Gregorian.inZone(of: calendar).date(from: parts)
    }

    public var description: String {
        String(format: "%04d-%02d-%02d", year, month, day)
    }

    public static func < (lhs: CivilDate, rhs: CivilDate) -> Bool {
        (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
    }
}

/// A local wall-clock time, as the API sends it: `HH:MM`, 24 hour.
public struct ClockTime: Hashable, Comparable, Sendable {
    public let hour: Int
    public let minute: Int

    public init?(hour: Int, minute: Int) {
        guard (0...23).contains(hour), (0...59).contains(minute) else { return nil }
        self.hour = hour
        self.minute = minute
    }

    /// Reads `HH:MM` exactly (two digits each, ASCII), and nothing else.
    public init?(_ text: String) {
        let bytes = Array(text.utf8)
        guard bytes.count == 5, bytes[2] == UInt8(ascii: ":") else { return nil }
        let digits = [bytes[0], bytes[1], bytes[3], bytes[4]].map { Int($0) - 48 }
        guard digits.allSatisfy({ (0...9).contains($0) }) else { return nil }
        self.init(hour: digits[0] * 10 + digits[1], minute: digits[2] * 10 + digits[3])
    }

    /// The local wall-clock minute an instant falls in, read in the calendar's time zone.
    public static func of(_ instant: Date, in calendar: Calendar) -> ClockTime {
        let civil = Gregorian.inZone(of: calendar)
        return ClockTime(checked: civil.component(.hour, from: instant), civil.component(.minute, from: instant))
    }

    /// For parts a calendar has already produced, which are always in range.
    private init(checked hour: Int, _ minute: Int) {
        self.hour = hour
        self.minute = minute
    }

    public static func < (lhs: ClockTime, rhs: ClockTime) -> Bool {
        (lhs.hour, lhs.minute) < (rhs.hour, rhs.minute)
    }
}

/// Proleptic Gregorian day counting. File-private so it cannot collide with other helpers in the module.
private enum Gregorian {
    /// The injected calendar's time zone, read as Gregorian (only the zone matters for civil dates).
    static func inZone(of calendar: Calendar) -> Calendar {
        guard calendar.identifier != .gregorian else { return calendar }
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone
        return gregorian
    }

    // Howard Hinnant, "chrono-Compatible Low-Level Date Algorithms": days_from_civil here, civil_from_days in
    // `CivilDate.init(daysSinceEpoch:)`. Integer arithmetic only: no optional to unwrap, no time zone involved.

    /// Days since 1970-01-01. `month` is 1...12; `day` may be any integer (it counts on from the 1st).
    static func days(year: Int, month: Int, day: Int) -> Int {
        let marchYear = month <= 2 ? year - 1 : year
        let era = marchYear.floorDivided(by: 400)
        let yearOfEra = marchYear - era * 400
        let dayOfYear = (153 * (month > 2 ? month - 3 : month + 9) + 2) / 5 + day - 1
        let dayOfEra = yearOfEra * 365 + yearOfEra / 4 - yearOfEra / 100 + dayOfYear
        return era * 146_097 + dayOfEra - 719_468
    }
}

private extension Int {
    /// Division rounding towards negative infinity (Swift's `/` rounds towards zero).
    func floorDivided(by divisor: Int) -> Int {
        let quotient = self / divisor
        return (self % divisor != 0 && (self < 0) != (divisor < 0)) ? quotient - 1 : quotient
    }

    func floorModulo(_ divisor: Int) -> Int {
        self - floorDivided(by: divisor) * divisor
    }
}
