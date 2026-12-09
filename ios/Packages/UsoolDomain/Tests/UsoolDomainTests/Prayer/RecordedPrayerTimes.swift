import Foundation
@testable import UsoolDomain

/// Josh's islamicapi.com recordings (H-08) in `Fixtures/islamicapi`, read into the shape the app receives the way
/// `api/app/services/prayer_times.py` `normalise` maps them. Every value comes from the file: nothing here edits,
/// rounds or shifts a time.
enum Recording {
    static let folder: URL = {
        var url = URL(fileURLWithPath: #filePath)
        url.deleteLastPathComponent()
        url.deleteLastPathComponent()
        return url.appendingPathComponent("Fixtures/islamicapi")
    }()

    struct Problem: Error, CustomStringConvertible {
        let description: String
    }

    /// Both ʿAsr schools (school 1 standard, school 2 Hanafi) for Toronto, ISNA, as the recorder asked for them.
    static func toronto(_ date: String) throws -> APIPrayerTimes {
        try times(date, latitude: "43.65", longitude: "-79.38", method: 2)
    }

    static func times(_ date: String, latitude: String, longitude: String, method: Int) throws -> APIPrayerTimes {
        func school(_ school: Int) throws -> APIPrayerDay {
            let name = "prayer-time__date=\(date)__lat=\(latitude)__lon=\(longitude)__method=\(method)"
                + "__school=\(school).json"
            return try day(Data(contentsOf: folder.appendingPathComponent(name)), file: name)
        }
        return APIPrayerTimes(standard: [try school(1)], hanafi: [try school(2)])
    }

    static func day(_ data: Data, file: String) throws -> APIPrayerDay {
        let body = try JSONDecoder().decode(RecordedFile.self, from: data).response.data
        guard let date = CivilDate(iso: body.date.gregorian.date) else {
            throw Problem(description: "\(file): date \(body.date.gregorian.date) not understood")
        }
        func time(_ key: String) throws -> String {
            guard let clock = body.times[key] else { throw Problem(description: "\(file): no \(key)") }
            return clock
        }
        let recordedHijri = body.date.hijri
        guard let hijriDay = Int(recordedHijri.day), let hijriYear = Int(recordedHijri.year) else {
            throw Problem(description: "\(file): Hijri date not understood")
        }
        let hijri = APIHijriDate(
            day: hijriDay, month: recordedHijri.month.number, monthName: recordedHijri.month.english, year: hijriYear
        )
        let avoid = body.prohibitedTimes
        return APIPrayerDay(
            date: date, fajr: try time("Fajr"), sunrise: try time("Sunrise"), zuhr: try time("Dhuhr"),
            asr: try time("Asr"), maghrib: try time("Maghrib"), isha: try time("Isha"), hijri: hijri,
            avoid: APIAvoidTimes(
                sunrise: APIClockSpan(start: avoid.sunrise.start, end: avoid.sunrise.end),
                beforeNoon: APIClockSpan(start: avoid.noon.start, end: avoid.noon.end),
                sunset: APIClockSpan(start: avoid.sunset.start, end: avoid.sunset.end)
            )
        )
    }
}

/// The recorder's file: `{"request": ..., "response": {"data": {"date", "times", "prohibited_times"}}}`.
private struct RecordedFile: Decodable {
    let response: RecordedResponse
}

private struct RecordedResponse: Decodable {
    let data: RecordedData
}

private struct RecordedData: Decodable {
    let date: RecordedDates
    let times: [String: String]
    let prohibitedTimes: RecordedProhibited

    enum CodingKeys: String, CodingKey {
        case date, times
        case prohibitedTimes = "prohibited_times"
    }
}

private struct RecordedDates: Decodable {
    let gregorian: RecordedGregorian
    let hijri: RecordedHijri
}

private struct RecordedGregorian: Decodable {
    let date: String
}

private struct RecordedHijri: Decodable {
    let day: String
    let month: RecordedHijriMonth
    let year: String
}

private struct RecordedHijriMonth: Decodable {
    let number: Int
    let english: String

    enum CodingKeys: String, CodingKey {
        case number
        case english = "en"
    }
}

private struct RecordedProhibited: Decodable {
    let sunrise: RecordedSpan
    let noon: RecordedSpan
    let sunset: RecordedSpan
}

private struct RecordedSpan: Decodable {
    let start: String
    let end: String
}
