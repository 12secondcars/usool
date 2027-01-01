import SwiftUI
import UsoolContent
import UsoolData
import UsoolDomain
import UsoolUI

/// Today (PRD §6.3, frame `Home`): the header with the Hijri date, "?", Circle and Settings; the Next prayer card
/// with today's ticks (or its no-location state); Continue; the three dimensions; the daily remembrance. A tick
/// shows Undo for 5 s; a prayer that has not begun says when it starts. After Large steps, Today offers to mark the
/// prayer whose time is in progress (PRD 6.8); marking it says "May God accept it from you."
///
/// Owed: the Arabic prayer names (no reviewed source yet, so the card draws none), the welcome-back line and the
/// first-Friday card.
struct TodayView: View {
    private let content: TodayContent
    private let progress: LessonProgressRepository
    private let dhikr: DhikrRepository
    private let prayer: PrayerSources?
    private let now: () -> Date
    private let actions: Actions
    private let offer: PrayerName?
    private let onOfferDone: () -> Void
    @State private var model: TodayModel
    @State private var toast: TodayToast?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Where the times and ticks come from; nil for a user with no place yet.
    struct PrayerSources {
        let settings: PrayerSettings
        let loader: PrayerScheduleLoader
        let log: PrayerLogRepository
    }

    /// The one toast Today shows at a time.
    enum TodayToast: Equatable {
        case undo(PrayerName)
        case notStarted(PrayerName, Date)
        case accepted
    }

    /// Where the screen's buttons lead; the root wires them to the navigator.
    struct Actions {
        var openLesson: (String) -> Void
        var replayTour: () -> Void
        var openCircle: () -> Void
        var openSettings: () -> Void
        /// A marked prayer's Undo has gone without being used: the first may offer reminders (docs/10 §2.2), after
        /// the toast, so the offer never covers Undo.
        var markedPrayer: () -> Void = {}
        /// "Choose a city": Settings' city search.
        var setLocation: () -> Void
        /// "Use my location": asked here, in context (docs/10 §2.2); a city if the phone says no.
        var useLocation: () -> Void = {}
    }

    init(
        content: TodayContent, model: TodayModel, progress: LessonProgressRepository, dhikr: DhikrRepository,
        prayer: PrayerSources?, now: @escaping () -> Date, actions: Actions, offer: PrayerName? = nil,
        onOfferDone: @escaping () -> Void = {}
    ) {
        self.content = content
        self.progress = progress
        self.dhikr = dhikr
        self.prayer = prayer
        self.now = now
        self.actions = actions
        self.offer = offer
        self.onOfferDone = onOfferDone
        _model = State(initialValue: model)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: UsoolSpace.scale[8]) {
                header
                markOffer
                prayerCard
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
        .safeAreaInset(edge: .bottom) { toastView }
        // Keyed on the place, so a location saved while Today stays on screen (its prompt is a sheet) shows the times.
        .task(id: prayer?.settings) {
            await model.reload(progress: progress)
            await model.reload(dhikr: dhikr)
            if let prayer {
                await model.reload(prayers: prayer.log)
                model.show(await prayer.loader.schedule(for: prayer.settings, now: now()))
            }
        }
        .task(id: toast) {
            guard toast != nil else { return }
            try? await Task.sleep(for: Toast.undoLifetime)
            guard !Task.isCancelled else { return }
            let ended = toast
            dismissToast()
            // Undo went unused: the first marked prayer may offer reminders now, with nothing left to cover.
            if case let .undo(name) = ended, model.isPrayed(name) { actions.markedPrayer() }
        }
        .onAppear {
            Task { await model.reload(progress: progress) }
        }
    }

    private var header: some View {
        ScreenHeader(greeting: content.greeting(hijri: model.prayers(now: now())?.day?.hijri), title: content.title) {
            HStack(spacing: UsoolSpace.scale[4]) {
                IconButton(
                    systemName: "questionmark.circle", accessibilityLabel: "\(content.replayTour)",
                    action: actions.replayTour
                )
                IconButton(
                    systemName: "person.2", accessibilityLabel: "\(content.circle)", action: actions.openCircle
                )
                IconButton(
                    systemName: "gearshape", accessibilityLabel: "\(content.settings)", action: actions.openSettings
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
                        actions.openLesson(PathProgress.dimensionsLessonId)
                    }
                }
            }
        }
    }

    // MARK: Prayer times

    @ViewBuilder private var prayerCard: some View {
        let today = model.prayers(now: now())
        if let prayer, let today, let next = today.next {
            let zone = prayer.settings.timeZone
            NextPrayerCard(
                kicker: content.nextPrayerKicker, name: content.name(of: next.name),
                time: content.time(next.time, in: zone), arabicName: "",
                description: content.description(next.description, in: zone),
                prayers: today.ticks.map { tick in
                    NextPrayerCard.Prayer(
                        id: tick.id, name: content.name(of: tick.name), time: content.shortTime(tick.time, in: zone),
                        state: tick.state,
                        spokenText: content.spoken(tick.name, time: tick.time, state: tick.state, in: zone)
                    )
                },
                ctaTitle: content.walkthrough,
                onToggle: { id, value in toggle(id, to: value, log: prayer.log) },
                onNotStartedTap: { id in notStarted(id, in: today) },
                onOpenWalkthrough: { model.walkthroughLessonId.map(actions.openLesson) }
            )
        } else if prayer == nil {
            NextPrayerCard(
                kicker: content.nextPrayerKicker, noLocation: content.noLocation,
                onUseLocation: actions.useLocation, onChooseCity: actions.setLocation
            )
        }
    }

    /// "Mark ʿAsr as prayed", after Large steps.
    @ViewBuilder private var markOffer: some View {
        if let offer, let prayer {
            Card(.tintGreen) {
                UsoolButton("\(content.markPrayed(offer))", width: .fill) {
                    Task {
                        await model.setPrayed(offer, true, in: prayer.log)
                        show(.accepted)
                        onOfferDone()
                    }
                }
                UsoolButton("\(content.later)", variant: .ghost, width: .fill, action: onOfferDone)
            }
            .accessibilityIdentifier("markOffer")
        }
    }

    private func toggle(_ id: String, to value: Bool, log: PrayerLogRepository) {
        guard let name = PrayerName(rawValue: id) else { return }
        Task {
            await model.setPrayed(name, value, in: log)
            show(value ? .undo(name) : nil)
        }
    }

    private func notStarted(_ id: String, in today: TodayPrayers) {
        guard let tick = today.ticks.first(where: { $0.id == id }) else { return }
        show(.notStarted(tick.name, tick.time))
    }

    private func show(_ next: TodayToast?) {
        withAnimation(Toast.animation(reduceMotion: reduceMotion)) { toast = next }
    }

    private func dismissToast() { show(nil) }

    @ViewBuilder private var toastView: some View {
        if let toast, let prayer {
            Group {
                switch toast {
                case let .undo(name):
                    let words = content.undo(name)
                    Toast(
                        variant: .success, message: "\(words.message)",
                        action: StateAction(title: "\(words.action)") {
                            Task { await model.setPrayed(name, false, in: prayer.log) }
                        },
                        onDismiss: dismissToast
                    )
                case let .notStarted(name, time):
                    let words = content.spoken(name, time: time, state: .notStarted, in: prayer.settings.timeZone)
                    Toast(variant: .info, message: "\(words)", onDismiss: dismissToast)
                case .accepted:
                    Toast(variant: .success, message: "\(content.firstPrayerLine)", onDismiss: dismissToast)
                }
            }
            .padding(.horizontal, UsoolSpace.scale[10])
            .padding(.bottom, UsoolSpace.scale[4])
        }
    }
}
