/// Learning progress (PRD §5.4, §6.3): Today's three dimensions and the Continue lesson.
///
/// Stages and lessons arrive as plain ids from the content pack; nothing here imports content, and no count is
/// hard-coded (the denominators 25, 19 and 5 come from stage membership).
///
/// Named `PathProgress`, as ARCHITECTURE §4.2 has it, not `Progress` (the name in the G1-13 backlog entry). `Progress`
/// clashes with `Foundation.Progress`: it resolves in expressions but is ambiguous in type position
/// (`let x: Progress.Snapshot` fails to compile in any file importing Foundation).
public enum PathProgress {
    /// The answer to "Where are you starting from?" (`Profile.startPoint`).
    public enum StartPoint: String, CaseIterable, Sendable {
        case new, months, refresh
    }

    /// `LessonProgress.status`.
    public enum LessonStatus: String, CaseIterable, Sendable {
        case notStarted, inProgress, completed
    }

    /// Today's three bars.
    public enum Dimension: String, CaseIterable, Sendable {
        case islam, iman, ihsan

        /// PRD §5.4: Islam = Stages 3, 6, 7; Iman = Stages 1, 2, 5; Ihsan = Stage 4.
        /// (Content's per-stage `dimension` field only marks stages 2, 3 and 4, so it is not used for the bars.)
        public var stageIds: Set<String> {
            switch self {
            case .islam: ["3", "6", "7"]
            case .iman: ["1", "2", "5"]
            case .ihsan: ["4"]
            }
        }
    }

    public struct Lesson: Equatable, Sendable {
        public let id: String
        public let isEssential: Bool

        public init(id: String, isEssential: Bool) {
            self.id = id
            self.isEssential = isEssential
        }
    }

    /// A stage and its lessons in Path order.
    public struct Stage: Equatable, Sendable {
        public let id: String
        public let lessons: [Lesson]

        public init(id: String, lessons: [Lesson]) {
            self.id = id
            self.lessons = lessons
        }
    }

    /// Everything the progress functions read.
    public struct Snapshot: Equatable, Sendable {
        /// Stages in Path order.
        public let stages: [Stage]
        /// Status by lesson id; a missing id means not started.
        public let statuses: [String: LessonStatus]
        public let startPoint: StartPoint

        public init(stages: [Stage], statuses: [String: LessonStatus], startPoint: StartPoint) {
            self.stages = stages
            self.statuses = statuses
            self.startPoint = startPoint
        }

        public func status(of lessonId: String) -> LessonStatus {
            statuses[lessonId] ?? .notStarted
        }
    }

    public struct DimensionScore: Equatable, Sendable {
        public let dimension: Dimension
        public let completed: Int
        public let total: Int
        /// Whole percent, rounded half up (PRD §5.4).
        public let percent: Int
    }

    /// The three dimensions in Today's order: Islam, Iman, Ihsan. Only `completed` lessons count.
    public static func dimensions(_ snapshot: Snapshot) -> [DimensionScore] {
        Dimension.allCases.map { dimension in
            let lessons = snapshot.stages.filter { dimension.stageIds.contains($0.id) }.flatMap(\.lessons)
            let completed = lessons.filter { snapshot.status(of: $0.id) == .completed }.count
            return DimensionScore(
                dimension: dimension,
                completed: completed,
                total: lessons.count,
                percent: percent(completed: completed, of: lessons.count)
            )
        }
    }

    /// The Continue card's lesson (PRD §5.4): the first in-progress lesson in the user's order; else the first
    /// not-started one; nil when every lesson is complete.
    public static func continueLesson(_ snapshot: Snapshot) -> String? {
        let order = order(snapshot)
        return order.first { snapshot.status(of: $0) == .inProgress }
            ?? order.first { snapshot.status(of: $0) == .notStarted }
    }

    /// The user's order through all lessons. `new`: the Essentials in `essentialsOrder`, then any other Essential
    /// lesson in Path order, then everything else in Path order. `months` and `refresh`: Path order.
    public static func order(_ snapshot: Snapshot) -> [String] {
        let lessons = snapshot.stages.flatMap(\.lessons)
        let path = lessons.map(\.id)
        guard snapshot.startPoint == .new else { return path }
        let essential = Set(lessons.filter(\.isEssential).map(\.id))
        let listed = essentialsOrder.filter(essential.contains)
        let listedSet = Set(listed)
        let otherEssentials = path.filter { essential.contains($0) && !listedSet.contains($0) }
        return listed + otherEssentials + path.filter { !essential.contains($0) }
    }

    /// The lesson Today's three dimension cards open (PRD §6.3, "tap → lesson 1.3": the three dimensions of Islam).
    public static let dimensionsLessonId = "1.3"

    /// "Essentials order" for people who just took their shahadah: Onboarding plan §5.1 (wudu, the prayer and short
    /// surahs first, as §3.1's Continue card and the `new` tour profile's first three lessons show). Lesson ids only.
    public static let essentialsOrder = [
        "3.3", "3.5", "5.7", "3.7", "3.2", "3.4", "1.3", "2.1", "2.2", "6.2", "7.2", "7.5",
    ]

    /// `completed ÷ total` as a whole percent, rounded half up; 0 when there is nothing to complete.
    public static func percent(completed: Int, of total: Int) -> Int {
        guard total > 0 else { return 0 }
        return (200 * completed + total) / (2 * total)
    }
}
