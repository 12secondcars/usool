import SwiftUI
import UsoolContent
import UsoolData
import UsoolDomain
import UsoolUI

/// Today (PRD §6.3, frame `Home`), first slice: the header with "?" and Circle, the Next prayer card in its
/// no-location state, Continue, the three dimensions and the daily remembrance.
///
/// Owed with the prayer-times slice: the card with times, ticks, the not-started toast and undo, and the Hijri date
/// after the greeting. Also owed: the Settings gear (the frame has no word for its label), the welcome-back line and
/// the first-Friday card.
struct TodayView: View {
    private let content: TodayContent
    private let progress: LessonProgressRepository
    private let dhikr: DhikrRepository
    private let actions: Actions
    @State private var model: TodayModel

    /// Where the screen's buttons lead; the root wires them to the navigator.
    struct Actions {
        var openLesson: (String) -> Void
        var replayTour: () -> Void
        var openCircle: () -> Void
        var setLocation: () -> Void
    }

    /// The lesson the dimension cards open (PRD §6.3: "tap → lesson 1.3").
    static let dimensionsLessonId = "1.3"

    init(
        content: TodayContent, model: TodayModel, progress: LessonProgressRepository, dhikr: DhikrRepository,
        actions: Actions
    ) {
        self.content = content
        self.progress = progress
        self.dhikr = dhikr
        self.actions = actions
        _model = State(initialValue: model)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: UsoolSpace.scale[8]) {
                header
                NextPrayerCard(
                    kicker: content.nextPrayerKicker, noLocation: content.noLocation,
                    onUseLocation: actions.setLocation, onChooseCity: actions.setLocation
                )
                if let lesson = model.continueLesson {
                    ContinueCard(
                        kicker: content.kicker(for: lesson),
                        essentialLabel: lesson.isEssential ? content.essential : nil, title: lesson.title,
                        meta: content.meta(for: lesson), progress: lesson.progress
                    ) { actions.openLesson(lesson.lessonId) }
                }
                dimensions
                DailyRemembranceCard(
                    kicker: content.dhikrKicker, line: content.dhikrSalawat, count: model.dhikrCount,
                    counterLabel: content.dhikrLabel
                ) {
                    Task { await model.countBlessing(in: dhikr) }
                }
            }
            .padding(.horizontal, UsoolSpace.scale[10])
            .padding(.top, UsoolSpace.scale[6])
            .padding(.bottom, UsoolSpace.scale[8])
        }
        .background(UsoolColor.Surface.canvas.ignoresSafeArea())
        .task {
            await model.reload(progress: progress)
            await model.reload(dhikr: dhikr)
        }
        .onAppear {
            Task { await model.reload(progress: progress) }
        }
    }

    private var header: some View {
        ScreenHeader(greeting: content.greeting, title: content.title) {
            HStack(spacing: UsoolSpace.scale[4]) {
                IconButton(
                    systemName: "questionmark.circle", accessibilityLabel: "\(content.replayTour)",
                    action: actions.replayTour
                )
                IconButton(
                    systemName: "person.2", accessibilityLabel: "\(content.circle)", action: actions.openCircle
                )
            }
        }
    }

    private var dimensions: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[5]) {
            SectionHeading(content.dimensionsTitle)
            DimensionCardRow {
                ForEach(model.dimensions, id: \.dimension) { score in
                    let words = content.dimension(score.dimension)
                    DimensionCard(name: words.name, subLabel: words.sub, progress: Double(score.percent) / 100) {
                        actions.openLesson(Self.dimensionsLessonId)
                    }
                }
            }
        }
    }
}
