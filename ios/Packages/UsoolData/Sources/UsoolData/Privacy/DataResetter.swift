import Foundation
import SwiftData

/// "Reset progress": deletes every model and returns every setting to its default,
/// except the analytics choice, which is a privacy decision the user made on purpose.
///
/// The caches go too (the prayer-times cache holds the rounded area). Cancelling pending
/// notifications is the platform layer's job and happens after this returns.
public actor DataResetter {
    private let context: ModelContext
    private let settings: SettingsRepository

    public init(container: ModelContainer, settings: SettingsRepository) {
        context = ModelContext(container)
        self.settings = settings
    }

    public func resetProgress() throws {
        try context.delete(model: Profile.self)
        try context.delete(model: LessonProgress.self)
        try context.delete(model: CheckinAttempt.self)
        try context.delete(model: ReflectionNote.self)
        try context.delete(model: PrayerLogEntry.self)
        try context.delete(model: DhikrLog.self)
        try context.delete(model: HeartCheckin.self)
        try context.delete(model: PrayerTimesCache.self)
        try context.delete(model: RemoteCache.self)
        try context.delete(model: NotificationSchedule.self)
        try context.save()
        settings.resetAllExceptAnalyticsChoice()
    }
}
