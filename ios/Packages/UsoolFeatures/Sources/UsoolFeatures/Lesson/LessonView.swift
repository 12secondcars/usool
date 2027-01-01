import SwiftUI
import UsoolDomain
import UsoolPlatform
import UsoolUI

/// The prayer whose time is in progress, and its name as the reader sees it ("ʿAsr").
struct PrayerNow: Equatable {
    let name: PrayerName
    let title: String
}

/// What the lesson shows over everything: guide mode or Large steps.
private enum LessonCover: Identifiable {
    case guide(GuideModel<GuideStep>)
    case largeSteps(GuideModel<LargeStep>)

    var id: String {
        switch self {
        case .guide: "guide"
        case .largeSteps: "largeSteps"
        }
    }
}

/// A lesson (G3-07, PRD §6.5, frame `Lesson` and the lesson frames): the top bar with the lesson's place in its
/// stage, then `LessonRenderer` (header, blocks, key points, words, Reflect, the final button). The school footer is
/// part of each lesson's own text in the pack. Progress is saved when the lesson opens and as blocks scroll past; the
/// note is saved a second after typing stops and when the lesson closes. Under the lesson, "Report an issue with
/// this lesson" opens `ReportIssueSheet`; a sent report closes it and thanks the reader, one that could not be sent
/// keeps the sheet and the text and says so. A guide lesson (wudu, ghusl) has "Step through it" above its blocks,
/// which opens guide mode over the lesson. The prayer walkthrough has "Large steps" above its steps and, while a
/// prayer's time is in progress, the "pray now" bridge after them; finishing Large steps goes to Today, which offers to
/// mark that prayer.
struct LessonView: View {
    @State private var model: LessonModel
    @State private var isReporting = false
    @State private var showsThanks = false
    @State private var cover: LessonCover?
    @State private var prayerNow: PrayerNow?
    @State private var bridgeDismissed = false
    /// The zakah lesson's nisab and calculator; nil for every other lesson, whose live slots draw nothing.
    @State private var zakat: ZakatModel?
    private let content: LessonContent
    private let now: () -> Date
    private let biometrics: any Biometrics
    private let idleTimer: any IdleTimerControlling
    private let currentPrayer: () async -> PrayerNow?
    private let onExit: (LessonExit) -> Void
    /// Guide mode's Finish (docs/10 §2.2: the reminders prompt), told once the cover has gone.
    private let onGuideFinished: () -> Void
    @State private var guideFinished = false

    init(
        model: LessonModel, content: LessonContent, now: @escaping () -> Date, biometrics: any Biometrics,
        idleTimer: any IdleTimerControlling, currentPrayer: @escaping () async -> PrayerNow? = { nil },
        zakat: ZakatModel? = nil, onGuideFinished: @escaping () -> Void = {},
        onExit: @escaping (LessonExit) -> Void
    ) {
        _model = State(initialValue: model)
        _zakat = State(initialValue: zakat)
        self.content = content
        self.now = now
        self.biometrics = biometrics
        self.idleTimer = idleTimer
        self.currentPrayer = currentPrayer
        self.onExit = onExit
        self.onGuideFinished = onGuideFinished
    }

    /// The progress bar, or frame `Zakat`'s compact bar with the lesson's kicker and title (H-64 (d)).
    @ViewBuilder private var topBar: some View {
        let context = model.context
        if model.lesson.template.hasCompactBar {
            BackHeader(
                backLabel: LessonTopBar.defaultBackLabel,
                kicker: LessonHeader.kicker(
                    stageNumber: context.stageNumber, stageTitle: context.stageTitle,
                    lessonNumber: context.lessonNumber, lessonCount: context.lessonCount
                ),
                title: model.lesson.title, onBack: { onExit(.back) }
            )
            .padding(.horizontal, UsoolSpace.scale[10])
            .padding(.vertical, UsoolSpace.scale[4])
        } else {
            LessonTopBar(position: context.lessonNumber, count: context.lessonCount) { onExit(.back) }
        }
    }

    var body: some View {
        ScrollView {
            renderer
            UsoolButton("\(content.reportLink)", variant: .ghost) {
                model.openReport()
                isReporting = true
            }
            .padding(.horizontal, UsoolSpace.scale[10])
            .padding(.bottom, UsoolSpace.scale[10])
        }
        .accessibilityIdentifier("lesson.\(model.lesson.id)")
        .safeAreaInset(edge: .top, spacing: 0) { topBar.background(UsoolColor.Surface.canvas) }
        .background(UsoolColor.Surface.canvas.ignoresSafeArea())
        .toolbarVisibility(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden()
        .task { await model.open(at: now()) }
        .task { await zakat?.load() }
        .task(id: model.note) {
            guard (try? await Task.sleep(for: .seconds(1))) != nil else { return }
            await model.saveNote(at: now())
        }
        .onDisappear { Task { await model.saveNote(at: now()) } }
        .sheet(isPresented: $isReporting) { reportSheet }
        .fullScreenCover(item: $cover, onDismiss: tellGuideFinished) { cover in
            switch cover {
            case let .guide(model):
                GuideModeView(
                    model: model, content: content.guide, onClose: { self.cover = nil },
                    onFinish: { guideFinished = true; self.cover = nil }
                )
            case let .largeSteps(model):
                LargeStepsView(
                    model: model, content: content.largeSteps, guide: content.guide,
                    showArabic: self.model.settings.showArabic, onClose: { self.cover = nil },
                    onFinish: finishLargeSteps
                )
            }
        }
        .task {
            guard !LargeStep.steps(of: model.lesson).isEmpty else { return }
            prayerNow = await currentPrayer()
        }
        .onChange(of: model.reportState) { _, state in
            switch state {
            case .sent:
                isReporting = false
                showsThanks = true
            case .failed:
                AccessibilityNotification.Announcement(content.reportFailed).post()
            case .idle, .sending:
                break
            }
        }
        .safeAreaInset(edge: .bottom) { thanks }
        .task(id: showsThanks) {
            guard showsThanks, (try? await Task.sleep(for: Toast.undoLifetime)) != nil else { return }
            showsThanks = false
        }
    }

    /// The lesson's blocks. Only the zakah lesson fills the live slots; the others keep the renderer's empty ones, so
    /// a slot that draws nothing is never tracked as a block to scroll past.
    @ViewBuilder private var renderer: some View {
        let isNoteLocked = model.noteLock != .hidden && model.noteLock != .unlocked
        if let zakat {
            let liveContent = content.zakat
            LessonRenderer(
                lesson: model.lesson, context: model.context, settings: model.settings, actions: actions,
                reflectNote: $model.note, isNoteLocked: isNoteLocked
            ) { slot in
                ZakatLiveView(model: zakat, content: liveContent, slot: slot)
            }
        } else {
            LessonRenderer(
                lesson: model.lesson, context: model.context, settings: model.settings, actions: actions,
                reflectNote: $model.note, isNoteLocked: isNoteLocked
            )
        }
    }

    private var reportSheet: some View {
        ScrollView {
            ReportIssueSheet(
                lessonTitle: model.lesson.title, copy: content.report, text: $model.reportText,
                isSending: model.reportState == .sending,
                notice: model.reportState == .failed ? "\(content.reportFailed)" : nil,
                onSend: { _ in Task { await model.sendReport() } },
                onCancel: { isReporting = false }
            )
        }
        .background(UsoolColor.Surface.canvas.ignoresSafeArea())
    }

    @ViewBuilder private var thanks: some View {
        if showsThanks {
            Toast(variant: .success, message: "\(content.reportSent)") { showsThanks = false }
                .padding(.horizontal, UsoolSpace.scale[10])
                .padding(.bottom, UsoolSpace.scale[4])
        }
    }

    private func openLargeSteps() {
        cover = .largeSteps(GuideModel(steps: LargeStep.steps(of: model.lesson), timer: idleTimer, holder: .largeSteps))
    }

    /// Done on the last step: Today, offering to mark the prayer whose time is in progress now.
    private func tellGuideFinished() {
        guard guideFinished else { return }
        guideFinished = false
        onGuideFinished()
    }

    private func finishLargeSteps() {
        cover = nil
        Task { onExit(.today(offerMark: await currentPrayer()?.name)) }
    }

    /// "Step through it" on a guide lesson, "Large steps" on the prayer walkthrough.
    private var stepThrough: (title: String, action: () -> Void)? {
        let guideSteps = GuideStep.steps(of: model.lesson)
        if !guideSteps.isEmpty {
            return (content.guide.start, { cover = .guide(GuideModel(steps: guideSteps, timer: idleTimer)) })
        }
        guard !LargeStep.steps(of: model.lesson).isEmpty else { return nil }
        return (content.largeSteps.open, openLargeSteps)
    }

    /// The bridge, while a prayer's time is in progress and until the reader says Later.
    private var prayNow: LessonRenderActions.PrayNow? {
        guard let prayerNow, !bridgeDismissed else { return nil }
        return LessonRenderActions.PrayNow(
            message: content.largeSteps.bridge(prayer: prayerNow.title), start: content.largeSteps.prayWithGuide,
            later: content.largeSteps.later, onStart: openLargeSteps, onLater: { bridgeDismissed = true }
        )
    }

    private var actions: LessonRenderActions {
        LessonRenderActions(
            openLink: { link in model.exit(for: link).map(onExit) },
            openWord: { id in model.exit(forWord: id).map(onExit) },
            continueTapped: { Task { onExit(await model.finish(at: now())) } },
            previousTapped: { model.previousExit.map(onExit) },
            blockReached: { id in Task { await model.reached(id) } },
            unlockNote: { Task { await model.unlock(with: biometrics, reason: content.unlockReason) } },
            stepThrough: stepThrough,
            prayNow: prayNow
        )
    }
}
