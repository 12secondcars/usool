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
    public var hijri: APIHijriDate?
    public var avoid: APIAvoidTimes?

    public init(
        date: CivilDate,
        fajr: String,
        sunrise: String,
        zuhr: String,
        asr: String,
        maghrib: String,
        isha: String,
        hijri: APIHijriDate? = nil,
        avoid: APIAvoidTimes? = nil
    ) {
        self.date = date
        self.fajr = fajr
        self.sunrise = sunrise
        self.zuhr = zuhr
        self.asr = asr
        self.maghrib = maghrib
        self.isha = isha
        self.hijri = hijri
        self.avoid = avoid
    }
}

/// The API's Hijri date for the civil date (`hijri` in the response).
public struct APIHijriDate: Hashable, Sendable {
    public var day: Int
    public var month: Int
    /// Passed through as sent; never edited here.
    public var monthName: String
    public var year: Int

    public init(day: Int, month: Int, monthName: String, year: Int) {
        self.day = day
        self.month = month
        self.monthName = monthName
        self.year = year
    }
}

/// The API's times to avoid voluntary prayer (`avoid` in the response), as local `HH:MM` clocks.
public struct APIAvoidTimes: Hashable, Sendable {
    public var sunrise: APIClockSpan
    public var beforeNoon: APIClockSpan
    public var sunset: APIClockSpan

    public init(sunrise: APIClockSpan, beforeNoon: APIClockSpan, sunset: APIClockSpan) {
        self.sunrise = sunrise
        self.beforeNoon = beforeNoon
        self.sunset = sunset
    }
}

public struct APIClockSpan: Hashable, Sendable {
    public var start: String
    public var end: String

    public init(start: String, end: String) {
        self.start = start
        self.end = end
    }
}

/// What came back from `GET /prayer-times` for both ʿAsr schools (school=1 and school=2). Empty when offline.
public struct APIPrayerTimes: Hashable, Sendable {
    public var standard: [APIPrayerDay]
    public var hanafi: [APIPrayerDay]

    public init(standard: [APIPrayerDay] = [], hanafi: [APIPrayerDay] = []) {
        self.standard = standard
        self.hanafi = hanafi
    }
}
