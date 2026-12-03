import Foundation

/// Prayer times worked out on the phone, for dates the API did not give (ADR 004).
///
/// The live implementation is Adhan Swift in `UsoolPlatform`. `UsoolPlatform` cannot depend on `UsoolDomain`
/// (ST-5), so `UsoolFeatures` adapts it to this protocol; tests use a stub.
public protocol DeviceCalculator: Sendable {
    /// Nil when the sun does not both rise and set that day at that place, so there is nothing to work from.
    func times(on date: CivilDate, at place: PrayerPlace, method: PrayerCalculationMethod) -> DeviceDayTimes?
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
    /// A device day, refused if its times are out of order.
    init?(date: CivilDate, device times: DeviceDayTimes) {
        self.init(
            date: date, fajr: times.fajr, sunrise: times.sunrise, zuhr: times.zuhr, asr: times.asr,
            asrHanafi: times.asrHanafi, maghrib: times.maghrib, isha: times.isha, source: .device,
            highLatitude: times.highLatitude
        )
    }
}
