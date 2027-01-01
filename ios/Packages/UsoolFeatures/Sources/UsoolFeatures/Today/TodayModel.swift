import Foundation
import Observation
import UsoolContent
import UsoolData
import UsoolDomain

/// Today's learning state (PRD §6.3): the Continue lesson, the three dimension bars and the day's remembrance count.
/// Lessons, stages and counts come from the pack and the store; the rules are `PathProgress` and `Dhikr`.
@MainActor
@Observable
final class TodayModel {
    /// The Continue card's lesson, with what its kicker and meta line say.
    struct Continue: Equatable {
        let lessonId: String
        let title: String
        let stageNumber: Int
        let stageTitle: String
        let isEssential: Bool
        /// The lesson's place in its stage, from 1, and how many lessons the stage has.
        let position: Int
        let count: Int
        /// How many steps the lesson walks through, for lessons with steps (wudu, the prayer); nil otherwise.
        let steps: Int?
        let minutes: Int
        /// How far through the lesson the last saved block is, from 0 to 1 (PRD §6.3).
        let progress: Double
    }

    private let store: ContentStore
    private let stages: [PathProgress.Stage]
    private let startPoint: PathProgress.StartPoint
    private(set) var statuses: [String: PathProgress.LessonStatus] = [:]
    private var lastBlocks: [String: String] = [:]
    private var dhikrTotal = 0
    private let school: SchoolOfLaw
    private(set) var schedule: PrayerSchedule?
    private var prayed: Set<PrayerName> = []

    func isPrayed(_ name: PrayerName) -> Bool { prayed.contains(name) }

    init(store: ContentStore, startPoint: PathProgress.StartPoint?, school: SchoolOfLaw = .unsure) {
        self.store = store
        self.school = school
        self.startPoint = startPoint ?? .new
        stages = store.stages.map { stage in
            PathProgress.Stage(
                id: stage.id,
                lessons: store.lessons(inStage: stage.id).map {
                    PathProgress.Lesson(id: $0.id, isEssential: $0.essential)
                }
            )
        }
    }

    var snapshot: PathProgress.Snapshot {
        PathProgress.Snapshot(stages: stages, statuses: statuses, startPoint: startPoint)
    }

    var continueLesson: Continue? {
        guard let id = PathProgress.continueLesson(snapshot), let lesson = store.lesson(id: id) else { return nil }
        return Continue(lesson: lesson, store: store, lastBlockId: lastBlocks[id])
    }

    var dimensions: [PathProgress.DimensionScore] { PathProgress.dimensions(snapshot) }

    /// The prayer walkthrough the Next prayer card opens: the pack's lesson with the prayer-steps template.
    var walkthroughLessonId: String? { store.lessons.first { $0.template == .prayerSteps }?.id }

    var dhikrCount: Int { Dhikr.display(total: dhikrTotal) }

    /// Reads lesson progress again: on first show and whenever Today comes back from a lesson.
    func reload(progress repository: LessonProgressRepository) async {
        let records = await repository.all()
        statuses = Dictionary(records.map { record in
            (record.lessonId, PathProgress.LessonStatus(rawValue: record.status.rawValue) ?? .notStarted)
        }) { first, _ in first }
        lastBlocks = Dictionary(records.compactMap { record in
            record.lastBlockId.map { (record.lessonId, $0) }
        }) { first, _ in first }
    }

    func reload(dhikr repository: DhikrRepository) async {
        dhikrTotal = await repository.countToday()
    }

    /// One tap on the counter: the repository keeps the day's running total, the counter shows it wrapped.
    func countBlessing(in repository: DhikrRepository) async {
        if let total = try? await repository.increment() {
            dhikrTotal = total
        }
    }

    // MARK: Prayer times

    /// The next prayer and today's ticks at `now`; nil until a schedule has been shown (no place yet).
    func prayers(now: Date) -> TodayPrayers? {
        schedule.map { TodayPrayers.build(schedule: $0, school: school, prayed: prayed, now: now) }
    }

    func show(_ schedule: PrayerSchedule) {
        self.schedule = schedule
    }

    func reload(prayers log: PrayerLogRepository) async {
        prayed = Set(await log.prayedToday().compactMap { PrayerName(rawValue: $0.rawValue) })
    }

    /// Marks or unmarks a prayer for today (a tick, or Undo), then reads the day's ticks back from the log.
    func setPrayed(_ prayer: PrayerName, _ value: Bool, in log: PrayerLogRepository) async {
        guard let logged = LoggedPrayer(rawValue: prayer.rawValue) else { return }
        let isMarked = await log.prayedToday().contains(logged)
        if isMarked != value {
            _ = try? await log.toggle(logged)
        }
        await reload(prayers: log)
    }
}

extension TodayModel.Continue {
    init?(lesson: Lesson, store: ContentStore, lastBlockId: String? = nil) {
        guard let stage = store.stage(forLesson: lesson) else { return nil }
        let steps = lesson.blocks.reduce(0) { total, block in
            if case let .steps(steps) = block { return total + steps.steps.count }
            return total
        }
        let reached = lastBlockId.flatMap { id in lesson.blocks.firstIndex { $0.id == id } }
        self.init(
            lessonId: lesson.id, title: lesson.title, stageNumber: stage.num, stageTitle: stage.title,
            isEssential: lesson.essential, position: lesson.order, count: store.lessons(inStage: stage.id).count,
            steps: steps > 0 ? steps : nil, minutes: lesson.minutes,
            progress: reached.map { Double($0 + 1) / Double(lesson.blocks.count) } ?? 0
        )
    }
}
