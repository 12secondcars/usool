import SwiftUI
import UsoolContent
import UsoolData
import UsoolDomain
import UsoolUI

/// The Path tab (PRD §6.4, frame `Path`): the progress line and title, the intro, the two filters, then the seven
/// stages from the pack with their lesson rows. A row opens its lesson through `onOpen`. Progress is read again each
/// time the tab shows, so coming back from a lesson updates the ticks.
struct PathView: View {
    private let content: PathContent
    private let store: ContentStore
    private let progress: LessonProgressRepository
    private let onOpen: (String) -> Void
    @State private var model: PathModel

    init(
        content: PathContent, store: ContentStore, settings: SettingsRepository, progress: LessonProgressRepository,
        onOpen: @escaping (String) -> Void
    ) {
        self.content = content
        self.store = store
        self.progress = progress
        self.onOpen = onOpen
        _model = State(initialValue: PathModel(store: store, settings: settings))
    }

    var body: some View {
        let view = model.view
        ScrollView {
            VStack(alignment: .leading, spacing: UsoolSpace.scale[9]) {
                ScreenHeader(greeting: content.progress(done: view.completed, total: view.total), title: content.title)
                UsoolText(verbatim: content.intro, style: .bodyS, color: UsoolColor.Text.secondary)
                SegmentedFilter(
                    options: content.filters.map {
                        SegmentedFilter<PathLayout.Filter>.Option(id: $0.id, label: $0.label)
                    },
                    selection: model.filter, accessibilityLabel: content.title, onSelect: model.select
                )
                ForEach(view.sections, id: \.stageId) { section in
                    stage(section)
                }
            }
            .padding(.horizontal, UsoolSpace.scale[10])
            .padding(.vertical, UsoolSpace.scale[8])
        }
        .background(UsoolColor.Surface.canvas.ignoresSafeArea())
        .onAppear { Task { await model.reload(from: progress) } }
    }

    @ViewBuilder private func stage(_ section: PathLayout.Section) -> some View {
        if let stage = store.stage(id: section.stageId) {
            StageAccordion(
                number: stage.num, badge: section.badge.stageBadge, dimensionLabel: stage.dimLabel, title: stage.title,
                doneCount: section.completed, lessonCount: section.total, about: stage.about,
                isExpanded: model.isExpanded(stage.id),
                onExpandedChange: { model.setExpanded($0, stage: stage.id) },
                lessons: { rows(section) }
            )
        }
    }

    private func rows(_ section: PathLayout.Section) -> some View {
        ForEach(section.rows, id: \.lessonId) { row in
            if let lesson = store.lesson(id: row.lessonId) {
                LessonRow(
                    title: lesson.title, position: lesson.order, of: section.total, state: row.mark.rowState,
                    essentialLabel: row.isEssential ? content.essential : nil,
                    action: { onOpen(lesson.id) }
                )
            }
        }
    }
}

extension PathLayout.Badge {
    var stageBadge: StageBadge {
        switch self {
        case .none: .none
        case .partial: .partial
        case .complete: .complete
        }
    }
}

extension PathLayout.RowMark {
    var rowState: LessonRow.State {
        switch self {
        case .notStarted: .notStarted
        case .current: .current
        case .done: .done
        }
    }
}
