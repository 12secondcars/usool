import Foundation
import Observation
import UsoolContent
import UsoolData
import UsoolDomain

/// The Path tab's state (PRD §6.4): the pack's stages, the progress read from the store, the saved filter and which
/// stages are closed. Every stage starts open, as the frame draws them.
@MainActor
@Observable
final class PathModel {
    private let stages: [PathProgress.Stage]
    private let settings: SettingsRepository
    private(set) var filter: PathLayout.Filter
    private(set) var progress: [String: PathProgress.LessonStatus] = [:]
    private var closed: Set<String> = []

    init(store: ContentStore, settings: SettingsRepository) {
        stages = store.stages.map { stage in
            PathProgress.Stage(
                id: stage.id,
                lessons: store.lessons(inStage: stage.id).map {
                    PathProgress.Lesson(id: $0.id, isEssential: $0.essential)
                }
            )
        }
        self.settings = settings
        filter = PathLayout.Filter(rawValue: settings.pathFilter) ?? .all
    }

    var view: PathLayout.Model { PathLayout.build(stages: stages, progress: progress, filter: filter) }

    func select(_ filter: PathLayout.Filter) {
        self.filter = filter
        settings.pathFilter = filter.rawValue
    }

    /// Reads the progress again: on first show and whenever the tab comes back from a lesson.
    func reload(from repository: LessonProgressRepository) async {
        let records = await repository.all()
        let pairs = records.map { record in
            (record.lessonId, PathProgress.LessonStatus(rawValue: record.status.rawValue) ?? .notStarted)
        }
        progress = Dictionary(pairs) { first, _ in first }
    }

    func isExpanded(_ stageId: String) -> Bool { !closed.contains(stageId) }

    func setExpanded(_ expanded: Bool, stage stageId: String) {
        if expanded { closed.remove(stageId) } else { closed.insert(stageId) }
    }
}

/// The domain's Path layout (`UsoolDomain.PathView`), named apart from the Path screen, `PathView`.
typealias PathLayout = UsoolDomain.PathView
