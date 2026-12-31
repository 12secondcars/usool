import SwiftUI
import UsoolPlatform
import UsoolUI

/// A lesson (G3-07, PRD §6.5, frame `Lesson` and the lesson frames): the top bar with the lesson's place in its
/// stage, then `LessonRenderer` (header, blocks, key points, words, Reflect, the final button). The school footer is
/// part of each lesson's own text in the pack. Progress is saved when the lesson opens and as blocks scroll past; the
/// note is saved a second after typing stops and when the lesson closes. Under the lesson, "Report an issue with
/// this lesson" opens `ReportIssueSheet`; a sent report closes it and thanks the reader, one that could not be sent
/// keeps the sheet and the text and says so. A guide lesson (wudu, ghusl) has "Step through it" above its blocks,
/// which opens guide mode over the lesson.
struct LessonView: View {
    @State private var model: LessonModel
    @State private var isReporting = false
    @State private var showsThanks = false
    @State private var guide: GuideModel?
    private let content: LessonContent
    private let now: () -> Date
    private let biometrics: any Biometrics
    private let idleTimer: any IdleTimerControlling
    private let onExit: (LessonExit) -> Void

    init(
        model: LessonModel, content: LessonContent, now: @escaping () -> Date, biometrics: any Biometrics,
        idleTimer: any IdleTimerControlling, onExit: @escaping (LessonExit) -> Void
    ) {
        _model = State(initialValue: model)
        self.content = content
        self.now = now
        self.biometrics = biometrics
        self.idleTimer = idleTimer
        self.onExit = onExit
    }

    var body: some View {
        ScrollView {
            LessonRenderer(
                lesson: model.lesson, context: model.context, settings: model.settings, actions: actions,
                reflectNote: $model.note, isNoteLocked: model.noteLock != .hidden && model.noteLock != .unlocked
            )
            UsoolButton("\(content.reportLink)", variant: .ghost) {
                model.openReport()
                isReporting = true
            }
            .padding(.horizontal, UsoolSpace.scale[10])
            .padding(.bottom, UsoolSpace.scale[10])
        }
        .accessibilityIdentifier("lesson.\(model.lesson.id)")
        .safeAreaInset(edge: .top, spacing: 0) {
            LessonTopBar(position: model.context.lessonNumber, count: model.context.lessonCount) {
                onExit(.back)
            }
            .background(UsoolColor.Surface.canvas)
        }
        .background(UsoolColor.Surface.canvas.ignoresSafeArea())
        .toolbarVisibility(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden()
        .task { await model.open(at: now()) }
        .task(id: model.note) {
            guard (try? await Task.sleep(for: .seconds(1))) != nil else { return }
            await model.saveNote(at: now())
        }
        .onDisappear { Task { await model.saveNote(at: now()) } }
        .sheet(isPresented: $isReporting) { reportSheet }
        .fullScreenCover(isPresented: Binding(get: { guide != nil }, set: { if !$0 { closeGuide() } })) {
            if let guide {
                GuideModeView(model: guide, content: content.guide, onClose: closeGuide)
            }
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

    private func closeGuide() {
        guide?.end()
        guide = nil
    }

    /// "Step through it", when the lesson has guide steps.
    private var stepThrough: (title: String, action: () -> Void)? {
        let steps = GuideStep.steps(of: model.lesson)
        guard !steps.isEmpty else { return nil }
        return (content.guide.start, { guide = GuideModel(steps: steps, timer: idleTimer) })
    }

    private var actions: LessonRenderActions {
        LessonRenderActions(
            openLink: { link in model.exit(for: link).map(onExit) },
            openWord: { id in model.exit(forWord: id).map(onExit) },
            continueTapped: { Task { onExit(await model.finish(at: now())) } },
            previousTapped: { model.previousExit.map(onExit) },
            blockReached: { id in Task { await model.reached(id) } },
            unlockNote: { Task { await model.unlock(with: biometrics, reason: content.unlockReason) } },
            stepThrough: stepThrough
        )
    }
}
