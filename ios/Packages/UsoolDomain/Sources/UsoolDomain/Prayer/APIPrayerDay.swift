import Foundation

/// One day of the normalised `GET /prayer-times` response for one ʿAsr school, as the app receives it.
///
/// Times are the API's local `HH:MM` clocks (24 hour) in the place's own time zone. The Features layer maps
/// the generated `UsoolAPI` model to this, so `UsoolDomain` stays Foundation-only.
public struct APIPrayerDay: Hashable, Sendable {
    public var date: CivilDate
    public var fajr: String
    public var sunrise: String
    public var zuhr: String
    public var asr: String
    public var maghrib: String
    public var isha: String

    public init(
        date: CivilDate,
        fajr: String,
        sunrise: String,
        zuhr: String,
        asr: String,
        maghrib: String,
        isha: String
    ) {
        self.date = date
        self.fajr = fajr
        self.sunrise = sunrise
        self.zuhr = zuhr
        self.asr = asr
        self.maghrib = maghrib
        self.isha = isha
    }
}
