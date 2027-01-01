import SwiftUI
import UsoolContent
import UsoolUI

/// The quick tour (PRD §6.2, frames `TourBody`, `TourMonths`, `TourRefresh`): the wordmark above `TourOverlay`, the
/// stop's preview in its slot, and the start lessons on the last stop. Skip, Go to Today and a start lesson all end
/// the tour through `onFinish`, the lesson's id when one was picked.
///
/// Previews drawn so far: the intro, the Continue card (Today), the Path and the start list. The Prayer, Words,
/// Heart and Circle stops show none yet: the frame's mock-ups use sample times, Arabic and a mentor placeholder that
/// have no source in the pack (owed with the fidelity pass).
struct TourView: View {
    private let content: TourContent
    private let pathFilters: [String]
    private let essentialLabel: String
    private let onFinish: (_ openLessonId: String?) -> Void
    @State private var model: TourModel
    @Environment(\.dynamicTypeSize) private var typeSize

    init(
        content: TourContent, pathContent: PathContent, model: TourModel,
        onFinish: @escaping (_ openLessonId: String?) -> Void
    ) {
        self.content = content
        pathFilters = pathContent.filters.map(\.label)
        essentialLabel = pathContent.essential
        self.onFinish = onFinish
        _model = State(initialValue: model)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            UsoolWordmark(OpeningContent.appName, size: .compact)
                .padding(.horizontal, UsoolSpace.scale[10])
                .padding(.top, UsoolSpace.scale[5])
            if typeSize.isAccessibilitySize {
                ScrollView { overlay }
            } else {
                overlay
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(UsoolColor.Surface.canvas.ignoresSafeArea())
    }

    /// The frame draws a preview on every stop; the stops without one here get the overlay's no-preview layout
    /// rather than an empty card.
    private var hasPreview: Bool {
        model.isFirst || model.isLast || [.today, .path].contains(model.stop.highlightedTab)
    }

    @ViewBuilder private var overlay: some View {
        let header = content.header(position: model.position, count: model.count)
        let nextTitle = content.nextTitle(position: model.position, count: model.count)
        if hasPreview {
            TourOverlay(
                stop: model.stop, position: model.position, count: model.count, lessonCount: model.lessonCount,
                header: header, skipTitle: content.skip, onSkip: { onFinish(nil) }, backTitle: content.back,
                onBack: model.back, nextTitle: nextTitle, onNext: nextTapped, onSelectTab: model.jump(to:),
                preview: { preview }
            )
            .fillingHeight(!typeSize.isAccessibilitySize)
        } else {
            TourOverlay(
                stop: model.stop, position: model.position, count: model.count, lessonCount: model.lessonCount,
                header: header, skipTitle: content.skip, onSkip: { onFinish(nil) }, backTitle: content.back,
                onBack: model.back, nextTitle: nextTitle, onNext: nextTapped, onSelectTab: model.jump(to:)
            )
            .fillingHeight(!typeSize.isAccessibilitySize)
        }
    }

    private func nextTapped() {
        if model.isLast {
            onFinish(nil)
        } else {
            model.next()
        }
    }

    @ViewBuilder private var preview: some View {
        let profile = model.profile
        if model.isFirst {
            TourIntroPreview(name: OpeningContent.appName, tagline: profile.introTag)
        } else if model.isLast {
            TourStartList(
                heading: profile.startLabel,
                lessons: model.startLessons.map { lesson in
                    TourStartList.Lesson(title: lesson.title) { onFinish(lesson.id) }
                }
            )
        } else {
            switch model.stop.highlightedTab {
            case .today:
                TourContinuePreview(
                    kicker: profile.contKicker, title: profile.contTitle, progress: Double(profile.contPct) / 100
                )
            case .path:
                TourPathPreview(
                    filters: pathFilters, selectedFilter: profile.ess ? 1 : 0, stageNumber: profile.stageNum,
                    stageTitle: profile.stageTitle, stageProgress: Double(profile.stagePct) / 100,
                    firstRow: profile.row1, firstDone: profile.firstDone, secondRow: profile.row2,
                    essentialLabel: profile.essTag ? essentialLabel : nil
                )
            default:
                EmptyView()
            }
        }
    }
}
