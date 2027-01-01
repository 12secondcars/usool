import SwiftUI
import UsoolDomain
import UsoolUI

/// Where the check-in sends the reader.
enum CheckinExit: Equatable {
    /// The close button: back to the lesson.
    case close
    /// The results' next lesson, in place of the lesson the check-in came from.
    case lesson(String)
    /// Every lesson is complete: back to Today.
    case today
}

/// A check-in (G3-08, PRD §6.6, frame `Quiz`): close, the segmented progress and "1 / 3" on top; then one question
/// at a time (`QuizQuestion`), with "Next question" or "See results" once answered and the no-penalty line before;
/// then `ResultCard` with the score, the pass or gentle message, the next lesson and Try again. The button or the line
/// sits at the foot of the screen as the frame has it (`margin-top: auto`); when the question is taller than the
/// screen it follows the answers.
struct CheckInView: View {
    @State private var model: CheckinModel
    /// The height the scroll view shows, so a question page can fill it.
    @State private var visibleHeight: CGFloat = 0
    private let content: CheckinContent
    private let now: () -> Date
    private let onExit: (CheckinExit) -> Void

    init(
        model: CheckinModel, content: CheckinContent, now: @escaping () -> Date,
        onExit: @escaping (CheckinExit) -> Void
    ) {
        _model = State(initialValue: model)
        self.content = content
        self.now = now
        self.onExit = onExit
    }

    var body: some View {
        ScrollView {
            Group {
                if model.isFinished {
                    results
                } else {
                    questionPage
                }
            }
            .padding(.horizontal, UsoolSpace.scale[10])
            .padding(.vertical, UsoolSpace.scale[8])
            .frame(minHeight: visibleHeight, alignment: .top)
        }
        // The container's size is already inside the top bar and the home indicator.
        .onScrollGeometryChange(for: CGFloat.self) { $0.containerSize.height } action: { _, height in
            visibleHeight = height
        }
        .accessibilityIdentifier("checkIn.\(model.checkIn.lessonId)")
        .safeAreaInset(edge: .top, spacing: 0) { topBar }
        .background(UsoolColor.Surface.canvas.ignoresSafeArea())
        .toolbarVisibility(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden()
    }

    private var topBar: some View {
        HStack(spacing: UsoolSpace.scale[6]) {
            IconButton(systemName: "xmark", accessibilityLabel: "\(content.close)", style: .muted) {
                onExit(.close)
            }
            SegmentedProgress(count: model.total, current: model.index)
            UsoolText(
                verbatim: model.isFinished ? content.done : content.counter(model.index + 1, of: model.total),
                style: .micro, color: UsoolColor.Text.muted
            )
            // The segments already say "Question 1 of 3".
            .accessibilityHidden(true)
        }
        .padding(.horizontal, UsoolSpace.scale[10])
        .padding(.vertical, UsoolSpace.scale[4])
        .background(UsoolColor.Surface.canvas)
    }

    @ViewBuilder private var questionPage: some View {
        if let question = model.question {
            VStack(alignment: .leading, spacing: UsoolSpace.scale[10]) {
                QuizQuestion(
                    topic: question.topic, prompt: question.prompt, options: question.options,
                    reveal: model.reveal.map { reveal in
                        QuizQuestion.Reveal(
                            selectedIndex: reveal.selectedIndex, correctIndex: reveal.correctIndex,
                            verdict: model.verdict.map(content.verdict) ?? "", why: question.why
                        )
                    },
                    onSelect: model.pick
                )
                Spacer(minLength: 0)
                if let button = model.button {
                    UsoolButton("\(content.button(button))", width: .fill) {
                        Task { await model.next(at: now()) }
                    }
                } else {
                    UsoolText(
                        verbatim: content.hint, style: .bodyS, color: UsoolColor.Text.muted, alignment: .center,
                        lineHeight: .declared
                    )
                    .frame(maxWidth: .infinity)
                }
            }
        }
    }

    private var results: some View {
        ResultCard(
            score: model.score, total: model.total,
            message: content.message(
                passes: model.usesPassMessage(score: model.score), passMessage: model.checkIn.passMessage
            ),
            nextTitle: model.nextLesson.map { content.next(title: $0.title) } ?? content.backToToday,
            tryAgainTitle: content.tryAgain,
            onNext: { onExit(model.nextLesson.map { .lesson($0.id) } ?? .today) },
            onTryAgain: model.tryAgain
        )
        .frame(maxWidth: .infinity)
    }
}
