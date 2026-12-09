import Foundation

/// Prayer times worked out on the phone, for dates the API did not give (ADR 004), and for days the API wrote a
/// whole hour off the phone's clock (`WholeHourShift`, H-36).
///
/// The live implementation is `AdhanPrayerCalculator` in `UsoolPlatform`: Adhan Swift, with ʿAsr solved against the
/// sun. `UsoolPlatform` cannot depend on `UsoolDomain` (ST-5), so `UsoolFeatures` adapts it to this protocol; tests
/// use a stub.
public protocol DeviceCalculator: Sendable {
    /// Times for `date` on the place's own clock: `timeZone` is the place's zone (`PrayerContext.calendar`), and
    /// the day returned is the one that clock calls `date` (Zuhr on `date`; Maghrib and ʿIshaʾ on it or just
    /// after its midnight). Across the date line that is not the UTC day of the same name (Apia, UTC+13, PR-9).
    /// Nil, never a guess, when there is nothing sound to work from:
    /// - the calculator's library has no times for the date or the next one (around polar day and polar night): it
    ///   needs the sun to rise and set, as it reckons it, on the date and the two after it, and an ʿAsr of its own on
    ///   the date and the next, although that ʿAsr is not the one shown;
    /// - the library's sunrise, its Maghrib or the next sunrise is not where the sun crosses the horizon (near the
    ///   days polar day begins and ends, where the sun only just sets);
    /// - the sun's centre stays below the horizon at noon, so ʿAsr has no noon shadow to start from, or ʿAsr would not
    ///   fall before Maghrib;
    /// - a search for the sun's noon or for ʿAsr does not settle.
    func times(
        on date: CivilDate, at place: PrayerPlace, in timeZone: TimeZone, method: PrayerCalculationMethod
    ) -> DeviceDayTimes?
}

/// One day of device-calculated times, as instants, with both ʿAsr times.
public struct DeviceDayTimes: Hashable, Sendable {
    public let fajr: Date
    public let sunrise: Date
    public let zuhr: Date
    public let asr: Date
    public let asrHanafi: Date
    public let maghrib: Date
    public let isha: Date
    /// Set when the high-latitude rule, not the sun's angle, gave Fajr or ʿIshaʾ.
    public let highLatitude: HighLatitudeNote?

    public init(
        fajr: Date,
        sunrise: Date,
        zuhr: Date,
        asr: Date,
        asrHanafi: Date,
        maghrib: Date,
        isha: Date,
        highLatitude: HighLatitudeNote? = nil
    ) {
        self.fajr = fajr
        self.sunrise = sunrise
        self.zuhr = zuhr
        self.asr = asr
        self.asrHanafi = asrHanafi
        self.maghrib = maghrib
        self.isha = isha
        self.highLatitude = highLatitude
    }
}

extension PrayerDay {
    /// A device day, refused if its times are out of order or if its Zuhr is not on `date` in the calendar's
    /// zone: a day the calculator worked out for another date is never shown under this one. Its Hijri date is
    /// `hijri` (the API's for the civil date, when the API has the date) or else the phone's; its avoid windows
    /// follow from its own times.
    init?(date: CivilDate, device times: DeviceDayTimes, calendar: Calendar, hijri: HijriDate? = nil) {
        guard CivilDate.containing(times.zuhr, in: calendar) == date else { return nil }
        self.init(
            date: date, fajr: times.fajr, sunrise: times.sunrise, zuhr: times.zuhr, asr: times.asr,
            asrHanafi: times.asrHanafi, maghrib: times.maghrib, isha: times.isha, source: .device,
            highLatitude: times.highLatitude, hijri: hijri
        )
    }
}
