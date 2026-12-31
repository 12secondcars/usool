import Foundation
import UsoolAPI
import UsoolData
import UsoolDomain
import UsoolPlatform

/// Where and how the user's prayer times are worked out: the place from the profile, its time zone and the method.
/// Nil for a profile with no place yet (Today then shows the no-location card).
struct PrayerSettings: Equatable, Sendable {
    let latitude: Double
    let longitude: Double
    let timeZone: TimeZone
    let method: PrayerCalculationMethod

    init(latitude: Double, longitude: Double, timeZone: TimeZone, method: PrayerCalculationMethod) {
        self.latitude = latitude
        self.longitude = longitude
        self.timeZone = timeZone
        self.method = method
    }

    init?(profile: ProfileRecord) {
        guard let latitude = profile.latitude, let longitude = profile.longitude else { return nil }
        self.init(
            latitude: latitude, longitude: longitude,
            timeZone: profile.timeZoneId.flatMap(TimeZone.init(identifier:)) ?? .current,
            method: PrayerCalculationMethod(rawValue: profile.calcMethod) ?? .isna
        )
    }

    var context: PrayerContext {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return PrayerContext(
            place: PrayerPlace(latitude: latitude, longitude: longitude), method: method, calendar: calendar
        )
    }
}

/// The 30-day schedule Today and the Prayer tab share (ARCHITECTURE §5.1): the repository's window (cache, then the
/// network, then the stale cache), with the device calculator for every day the API has not given. A failed
/// lookup is not an error here: the schedule is then the device's.
struct PrayerScheduleLoader: Sendable {
    let repository: PrayerTimesRepository
    let device: any DeviceCalculator

    func schedule(for settings: PrayerSettings, now: Date) async -> PrayerSchedule {
        let context = settings.context
        let window = try? await repository.times(
            latitude: settings.latitude, longitude: settings.longitude, method: settings.method.rawValue
        )
        let api = APIPrayerTimes(
            standard: (window?.standard ?? []).compactMap(APIPrayerDay.init),
            hanafi: (window?.hanafi ?? []).compactMap(APIPrayerDay.init)
        )
        let today = CivilDate.containing(now, in: context.calendar)
        return PrayerSchedule.build(
            api: api, device: device, dates: CivilDate.window(from: today, days: PrayerTimesRepository.windowDays),
            context: context
        )
    }
}

extension APIPrayerDay {
    /// A cached or fetched day as the domain reads it. Nil for a date that is not `YYYY-MM-DD`.
    init?(_ payload: PrayerDayPayload) {
        guard let date = CivilDate(iso: payload.date) else { return nil }
        self.init(
            date: date, fajr: payload.fajr, sunrise: payload.sunrise, zuhr: payload.zuhr, asr: payload.asr,
            maghrib: payload.maghrib, isha: payload.isha,
            hijri: payload.hijri.map {
                APIHijriDate(day: $0.day, month: $0.month, monthName: $0.monthName, year: $0.year)
            },
            avoid: payload.avoid.map {
                APIAvoidTimes(
                    sunrise: APIClockSpan(start: $0.sunrise.start, end: $0.sunrise.end),
                    beforeNoon: APIClockSpan(start: $0.beforeNoon.start, end: $0.beforeNoon.end),
                    sunset: APIClockSpan(start: $0.sunset.start, end: $0.sunset.end)
                )
            }
        )
    }
}

/// `AdhanPrayerCalculator` (UsoolPlatform) as the domain's `DeviceCalculator`.
struct AdhanDeviceCalculator: DeviceCalculator {
    private let calculator = AdhanPrayerCalculator()

    func times(
        on date: CivilDate, at place: PrayerPlace, in timeZone: TimeZone, method: PrayerCalculationMethod
    ) -> DeviceDayTimes? {
        guard let method = AdhanPrayerCalculator.Method(rawValue: method.rawValue),
              let day = calculator.day(
                  on: DateComponents(year: date.year, month: date.month, day: date.day),
                  latitude: place.latitude, longitude: place.longitude, timeZone: timeZone, method: method
              )
        else { return nil }
        let note = day.highLatitude.flatMap { high -> HighLatitudeNote? in
            guard let rule = HighLatitudeRule(rawValue: high.rule.rawValue) else { return nil }
            let prayers = Set([high.fajr ? PrayerName.fajr : nil, high.isha ? PrayerName.isha : nil].compactMap(\.self))
            return HighLatitudeNote(rule: rule, prayers: prayers)
        }
        return DeviceDayTimes(
            fajr: day.fajr, sunrise: day.sunrise, zuhr: day.zuhr, asr: day.asr, asrHanafi: day.asrHanafi,
            maghrib: day.maghrib, isha: day.isha, highLatitude: note
        )
    }
}

/// The Usool API's `GET /prayer-times` as the repository's remote. Only the rounded area is sent.
struct APIPrayerTimesRemote: PrayerTimesRemote {
    let client: UsoolAPIClient

    func prayerTimes(_ request: PrayerTimesRequest) async throws -> [PrayerDayPayload] {
        let area = try AreaKey(latitude: request.area.latitude, longitude: request.area.longitude)
        let response = try await client.prayerTimes(
            area: area, from: request.from, days: request.days, method: request.method,
            school: Components.Schemas.School(rawValue: request.school)
        )
        return response.days.map { day in
            PrayerDayPayload(
                date: day.date, fajr: day.fajr, sunrise: day.sunrise, zuhr: day.zuhr, asr: day.asr,
                maghrib: day.maghrib, isha: day.isha,
                hijri: .init(
                    day: day.hijri.day, month: day.hijri.month, monthName: day.hijri.monthName, year: day.hijri.year
                ),
                avoid: .init(
                    sunrise: .init(start: day.avoid.sunrise.start, end: day.avoid.sunrise.end),
                    beforeNoon: .init(start: day.avoid.beforeNoon.start, end: day.avoid.beforeNoon.end),
                    sunset: .init(start: day.avoid.sunset.start, end: day.avoid.sunset.end)
                )
            )
        }
    }
}

/// The remote when the build names no API server (`UsoolAPIBaseURL` missing from Info.plist), or a UI test asks
/// for none: every lookup fails at once, so the schedule is the device's.
struct UnavailablePrayerTimesRemote: PrayerTimesRemote {
    func prayerTimes(_ request: PrayerTimesRequest) async throws -> [PrayerDayPayload] {
        throw URLError(.cannotFindHost)
    }
}
