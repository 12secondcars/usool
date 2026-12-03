import Foundation

/// One civil day of prayer times, as instants, with both ʿAsr times.
public struct PrayerDay: Hashable, Sendable {
    public let date: CivilDate
    public let fajr: Date
    public let sunrise: Date
    public let zuhr: Date
    /// ʿAsr at one shadow-length (Maliki, Shafiʿi, Hanbali).
    public let asr: Date
    /// ʿAsr at twice the shadow-length (Hanafi).
    public let asrHanafi: Date
    public let maghrib: Date
    public let isha: Date
    public let source: PrayerTimeSource
    /// Set on device days whose Fajr or ʿIshaʾ came from the high-latitude rule (PR-8). Nil for API days: what
    /// the API does at high latitudes is still to be confirmed (PRD §11 Q4).
    public let highLatitude: HighLatitudeNote?

    /// Builds a day from times already worked out. Returns nil unless
    /// Fajr < sunrise < Zuhr < ʿAsr < Hanafi ʿAsr < Maghrib < ʿIshaʾ.
    init?(
        date: CivilDate,
        fajr: Date,
        sunrise: Date,
        zuhr: Date,
        asr: Date,
        asrHanafi: Date,
        maghrib: Date,
        isha: Date,
        source: PrayerTimeSource,
        highLatitude: HighLatitudeNote? = nil
    ) {
        let sequence = [fajr, sunrise, zuhr, asr, asrHanafi, maghrib, isha]
        guard zip(sequence, sequence.dropFirst()).allSatisfy({ $0 < $1 }) else { return nil }
        self.date = date
        self.fajr = fajr
        self.sunrise = sunrise
        self.zuhr = zuhr
        self.asr = asr
        self.asrHanafi = asrHanafi
        self.maghrib = maghrib
        self.isha = isha
        self.source = source
        self.highLatitude = highLatitude
    }

    /// Merges the API's school 1 and school 2 payloads for one date (CLAUDE.md "Hanafi ʿAsr"): every time
    /// comes from the standard payload except Hanafi ʿAsr.
    ///
    /// Returns nil when the payloads are for different dates, a clock is unreadable or the times are out of
    /// order. The caller then calculates that date on the device; nothing is guessed. Maghrib and ʿIshaʾ
    /// clocks earlier than Zuhr's are after midnight, so they land on the next calendar day.
    public init?(standard: APIPrayerDay, hanafi: APIPrayerDay, calendar: Calendar) {
        guard standard.date == hanafi.date,
              let zuhrClock = ClockTime(standard.zuhr) else { return nil }
        let date = standard.date
        func instant(_ text: String, afterZuhr: Bool = false) -> Date? {
            guard let clock = ClockTime(text) else { return nil }
            let wrapsPastMidnight = afterZuhr && clock < zuhrClock
            return (wrapsPastMidnight ? date.adding(days: 1) : date).instant(at: clock, in: calendar)
        }
        guard let fajr = instant(standard.fajr),
              let sunrise = instant(standard.sunrise),
              let zuhr = instant(standard.zuhr),
              let asr = instant(standard.asr),
              let asrHanafi = instant(hanafi.asr),
              let maghrib = instant(standard.maghrib, afterZuhr: true),
              let isha = instant(standard.isha, afterZuhr: true) else { return nil }
        self.init(
            date: date, fajr: fajr, sunrise: sunrise, zuhr: zuhr, asr: asr, asrHanafi: asrHanafi,
            maghrib: maghrib, isha: isha, source: .api
        )
    }

    /// The ʿAsr this school sees as the main time (PRD §5.4 "ʿAsr shown").
    public func mainAsr(for school: SchoolOfLaw) -> Date {
        school.asrMethod == .hanafi ? asrHanafi : asr
    }

    /// The five prayers in order, with ʿAsr for the school and the inputs for each description.
    public func prayers(for school: SchoolOfLaw) -> [ScheduledPrayer] {
        let asrDescription: PrayerDescription = school.asrMethod == .hanafi
            ? .asrHanafi(standardAsr: asr)
            : .asr(hanafiAsr: asrHanafi)
        func prayer(_ name: PrayerName, _ time: Date, _ description: PrayerDescription) -> ScheduledPrayer {
            ScheduledPrayer(name: name, date: date, time: time, description: description, source: source)
        }
        return [
            prayer(.fajr, fajr, .fajr(sunrise: sunrise)),
            prayer(.zuhr, zuhr, .zuhr),
            prayer(.asr, mainAsr(for: school), asrDescription),
            prayer(.maghrib, maghrib, .maghrib),
            prayer(.isha, isha, .isha),
        ]
    }
}

/// One prayer on one day, ready for Today, the Prayer tab and reminders.
public struct ScheduledPrayer: Hashable, Sendable {
    public let name: PrayerName
    /// The civil day the prayer belongs to (ʿIshaʾ after midnight still belongs to the evening before).
    public let date: CivilDate
    public let time: Date
    public let description: PrayerDescription
    public let source: PrayerTimeSource
}

/// What a prayer's description needs (Content Spec §7.4, `today.prayerDesc.*`). The words live in the
/// String Catalog; this carries only the key and the times that fill it.
public enum PrayerDescription: Hashable, Sendable {
    case fajr(sunrise: Date)
    case zuhr
    /// Standard ʿAsr is the main time; the Hanafi time fills `{hanafiAsr}`.
    case asr(hanafiAsr: Date)
    /// Hanafi ʿAsr is the main time; the standard time fills `{standardAsr}`.
    case asrHanafi(standardAsr: Date)
    case maghrib
    case isha

    public var catalogKey: String {
        switch self {
        case .fajr: "today.prayerDesc.fajr"
        case .zuhr: "today.prayerDesc.zuhr"
        case .asr: "today.prayerDesc.asr"
        case .asrHanafi: "today.prayerDesc.asrHanafi"
        case .maghrib: "today.prayerDesc.maghrib"
        case .isha: "today.prayerDesc.isha"
        }
    }
}
