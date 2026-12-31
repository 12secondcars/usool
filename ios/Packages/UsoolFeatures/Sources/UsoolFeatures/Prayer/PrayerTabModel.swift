import Foundation
import Observation
import UsoolContent
import UsoolData
import UsoolDomain

/// The Prayer tab's state (PRD 6.10): today's schedule, and whether lesson 3.7, which the tab is, has been learned.
@MainActor
@Observable
final class PrayerTabModel {
    /// The pack's prayer-times lesson (3.7): its checklist is drawn on the tab and the footer completes it.
    let lesson: Lesson?
    /// The prayer walkthrough, which the header's link opens (`prayerTab.howToPray`).
    let walkthroughLessonId: String?
    private let school: SchoolOfLaw
    private(set) var schedule: PrayerSchedule?
    private(set) var isLearned = false

    init(store: ContentStore, school: SchoolOfLaw) {
        lesson = store.lessons.first { $0.template == .prayerTimes }
        walkthroughLessonId = store.lessons.first { $0.template == .prayerSteps }?.id
        self.school = school
    }

    func show(_ schedule: PrayerSchedule) { self.schedule = schedule }

    func day(now: Date) -> PrayerTabDay? {
        schedule.flatMap { PrayerTabDay.build(schedule: $0, school: school, now: now) }
    }

    func reload(progress: LessonProgressRepository) async {
        guard let lesson else { return }
        isLearned = await progress.completedLessonIds().contains(lesson.id)
    }

    /// "Mark this lesson as learned": completes 3.7 and, as at the end of any Essential lesson, opens its check-in.
    func markLearned(in progress: LessonProgressRepository, at date: Date) async -> AppRoute? {
        guard let lesson else { return nil }
        try? await progress.complete(lessonId: lesson.id, contentVersion: lesson.contentVersion, at: date)
        isLearned = true
        return lesson.checkInId.map { _ in .checkIn(lessonId: lesson.id) }
    }
}
