/// What the Path tab shows (PRD §6.4, prototype `Path` frame): stage sections with counts, a badge and lesson rows,
/// filtered to "All lessons" or "Essentials first".
public enum PathView {
    public enum Filter: String, CaseIterable, Sendable {
        case all, essentials
    }

    /// PRD §6.4: `new` opens on Essentials first; everyone else on All lessons.
    public static func defaultFilter(for startPoint: PathProgress.StartPoint) -> Filter {
        startPoint == .new ? .essentials : .all
    }

    /// Stage badge (PRD §5.4): complete when every lesson is done, partial when at least one is, else none.
    public enum Badge: Equatable, Sendable {
        case none, partial, complete
    }

    /// A lesson row's marker: a tick when completed, the current ring when in progress, nothing otherwise.
    public enum RowMark: Equatable, Sendable {
        case notStarted, current, done
    }

    public struct Row: Equatable, Sendable {
        public let lessonId: String
        public let isEssential: Bool
        public let mark: RowMark
    }

    public struct Section: Equatable, Sendable {
        public let stageId: String
        /// Completed lessons in the whole stage ("x of y done"), whatever the filter.
        public let completed: Int
        public let total: Int
        /// The stage bar, whole percent.
        public let percent: Int
        public let badge: Badge
        /// The rows the filter shows.
        public let rows: [Row]
    }

    public struct Model: Equatable, Sendable {
        /// "{completed} of {total} lessons complete", over every lesson.
        public let completed: Int
        public let total: Int
        public let sections: [Section]
    }

    /// Builds the Path. With `.essentials`, only Essential rows show and stages without one are hidden (QA PG-3);
    /// counts, bars and badges always cover the whole stage, as in the prototype.
    public static func build(
        stages: [PathProgress.Stage],
        progress: [String: PathProgress.LessonStatus],
        filter: Filter
    ) -> Model {
        let status = { (id: String) in progress[id] ?? .notStarted }
        let sections = stages.compactMap { stage -> Section? in
            let shown = filter == .essentials ? stage.lessons.filter(\.isEssential) : stage.lessons
            guard !shown.isEmpty else { return nil }
            let completed = stage.lessons.filter { status($0.id) == .completed }.count
            return Section(
                stageId: stage.id,
                completed: completed,
                total: stage.lessons.count,
                percent: PathProgress.percent(completed: completed, of: stage.lessons.count),
                badge: badge(completed: completed, total: stage.lessons.count),
                rows: shown.map { Row(lessonId: $0.id, isEssential: $0.isEssential, mark: mark(for: status($0.id))) }
            )
        }
        let lessons = stages.flatMap(\.lessons)
        return Model(
            completed: lessons.filter { status($0.id) == .completed }.count,
            total: lessons.count,
            sections: sections
        )
    }

    public static func badge(completed: Int, total: Int) -> Badge {
        if total > 0, completed >= total { return .complete }
        return completed > 0 ? .partial : .none
    }

    private static func mark(for status: PathProgress.LessonStatus) -> RowMark {
        switch status {
        case .completed: .done
        case .inProgress: .current
        case .notStarted: .notStarted
        }
    }
}
