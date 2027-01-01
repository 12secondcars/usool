import Foundation
import UsoolData
import UsoolDomain
import UsoolPlatform

/// G3-20 (PRD §7.2, ARCHITECTURE §5.2): keeps the pending prayer reminders matching the saved place, method, ʿAsr
/// and reminder settings. Each refresh plans the next 12 days of each prayer turned on (at most 60) and hands them
/// to the scheduler, which adds and removes only what changed. With no place, no prayer on, or no permission, every
/// prayer reminder is removed. It never asks for permission; only the reminders prompt does.
struct PrayerReminders: Sendable {
    let scheduler: NotificationScheduler
    let authorizer: any NotificationAuthorizing
    let settings: SettingsRepository
    let loader: PrayerScheduleLoader
    let copy: AppCopy
    let now: @Sendable () -> Date

    /// - Parameter school: the school prayer times follow (with Settings' ʿAsr time applied).
    @discardableResult
    func refresh(profile: ProfileRecord?, school: SchoolOfLaw) async -> NotificationSchedulerOutcome {
        let instant = now()
        let prefs = Self.prefs(settings, school: school)
        let allowed = await authorizer.status() == .allowed
        guard allowed, !prefs.enabled.isEmpty, let place = profile.flatMap(PrayerSettings.init(profile:)) else {
            return await scheduler.apply([], optedIn: false, now: instant, calendar: .current)
        }
        let schedule = await loader.schedule(for: place, now: instant)
        let requests = NotificationPlan.make(times: schedule, prefs: prefs, now: instant).map {
            request(for: $0, in: place.timeZone)
        }
        return await scheduler.apply(requests, optedIn: true, now: instant, calendar: .current)
    }

    /// "ʿAsr has begun", then the time on the place's clock (docs/10 §4: "ʿAsr has begun · 2:24 PM").
    private var content: TodayContent { TodayContent(copy: copy) }

    func request(for planned: PlannedNotification, in timeZone: TimeZone) -> ReminderRequest {
        ReminderRequest(
            identifier: planned.id,
            title: copy("notifications.prayerBegun.title", ["prayer": content.name(of: planned.prayer)]),
            body: content.time(planned.fireAt, in: timeZone),
            fireAt: planned.fireAt, playsSound: true
        )
    }

    /// The reminder settings as the plan reads them: the prayers turned on and the quiet hours.
    static func prefs(_ settings: SettingsRepository, school: SchoolOfLaw) -> NotificationPrefs {
        let enabled = LoggedPrayer.allCases.filter(settings.notificationsEnabled(for:))
            .compactMap { PrayerName(rawValue: $0.rawValue) }
        let quiet = settings.quietHours.flatMap { window in
            ClockTime(hour: window.startMinute / 60, minute: window.startMinute % 60).flatMap { start in
                ClockTime(hour: window.endMinute / 60, minute: window.endMinute % 60).map {
                    UsoolDomain.QuietHours(start: start, end: $0)
                }
            }
        }
        return NotificationPrefs(enabled: Set(enabled), quietHours: quiet, school: school)
    }
}
