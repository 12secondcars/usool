import SwiftUI
import UsoolDesign

/// One check-in question: a gold topic line, the prompt, its options (`AnswerOption`) and, after a choice, the
/// verdict and the "why" explanation. Values in, a closure out: the screen owns the answer (the check-in reducer in
/// UsoolDomain does the scoring) and passes a `Reveal` once the question is answered; until then it passes `nil`.
/// The view holds no answer state and counts nothing.
///
/// Options are locked after a choice: once there is a `Reveal`, every option is `correct`, `wrong` or `disabled`
/// and a tap is ignored. The "Next question" button and the "Choose an answer" line under the options are the
/// screen's, as is the progress bar above.
public struct QuizQuestion: View {
    /// What the screen knows once the question is answered. The words (verdict, why) are the caller's: the verdict is
    /// "That's right." or "Not quite. Here's why:" (QA CI-1), the why is the content pack's.
    public struct Reveal: Equatable, Sendable {
        public let selectedIndex: Int
        public let correctIndex: Int
        public let verdict: String
        public let why: String

        /// What VoiceOver says when the choice is revealed (see `AnswerOption`): the verdict and the why exactly as
        /// the card shows them. This is the default until H-40 (n) decides otherwise.
        public var announcement: String { "\(verdict) \(why)" }

        public init(selectedIndex: Int, correctIndex: Int, verdict: String, why: String) {
            self.selectedIndex = selectedIndex
            self.correctIndex = correctIndex
            self.verdict = verdict
            self.why = why
        }
    }

    /// How the verdict arrives. A pure choice, so a test can prove it for each Reduce Motion setting.
    enum Appearance: Equatable {
        case fade, instant
    }

    static func appearance(reduceMotion: Bool) -> Appearance { reduceMotion ? .instant : .fade }

    static func transition(reduceMotion: Bool) -> AnyTransition {
        switch appearance(reduceMotion: reduceMotion) {
        case .fade: .opacity
        case .instant: .identity
        }
    }

    /// The animation for the reveal; none when Reduce Motion is on.
    static func animation(reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : .easeOut(duration: UsoolMotion.base)
    }

    /// Where each option stands for the input. This maps the caller's answer to a look; it does not score.
    static func optionState(at index: Int, reveal: Reveal?) -> AnswerOption.State {
        guard let reveal else { return .idle }
        if index == reveal.correctIndex { return .correct }
        if index == reveal.selectedIndex { return .wrong }
        return .disabled
    }

    /// The announcement belongs to the option the user chose, so VoiceOver hears the result once.
    static func announcement(at index: Int, reveal: Reveal?) -> String? {
        guard let reveal, index == reveal.selectedIndex else { return nil }
        return reveal.announcement
    }

    private let topic: String
    private let prompt: String
    private let options: [String]
    private let reveal: Reveal?
    private let onSelect: (Int) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// - Parameters:
    ///   - topic: the topic line, as the content pack gives it.
    ///   - prompt: the question.
    ///   - options: the options in order.
    ///   - reveal: `nil` until the question is answered.
    ///   - onSelect: the index of the option the user tapped.
    public init(
        topic: String, prompt: String, options: [String], reveal: Reveal? = nil, onSelect: @escaping (Int) -> Void
    ) {
        self.topic = topic
        self.prompt = prompt
        self.options = options
        self.reveal = reveal
        self.onSelect = onSelect
    }

    /// A tap on option `index`. Ignored once the question is answered and for an index that is not an option.
    func select(_ index: Int) {
        guard reveal == nil, options.indices.contains(index) else { return }
        onSelect(index)
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[9]) {
            VStack(alignment: .leading, spacing: UsoolSpace.scale[4]) {
                UsoolText(verbatim: topic, style: .kicker, color: UsoolColor.Gold.s700)
                UsoolText(verbatim: prompt, style: .titleM, lineHeight: .declared)
                    .accessibilityAddTraits(.isHeader)
            }
            VStack(spacing: UsoolSpace.scale[5]) {
                ForEach(Array(options.enumerated()), id: \.offset) { index, text in
                    AnswerOption(
                        text: text, state: Self.optionState(at: index, reveal: reveal),
                        announcement: Self.announcement(at: index, reveal: reveal), action: { select(index) }
                    )
                }
            }
            if let reveal {
                QuizVerdict(verdict: reveal.verdict, why: reveal.why)
                    .transition(Self.transition(reduceMotion: reduceMotion))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .animation(Self.animation(reduceMotion: reduceMotion), value: reveal)
    }
}

/// The card under the options: the verdict, then why. One element for VoiceOver.
struct QuizVerdict: View {
    let verdict: String
    let why: String

    /// The why, as the card draws it. The word-fit tests measure this view, so they cannot drift from the card.
    static func whyText(_ why: String) -> some View {
        UsoolText(verbatim: why, style: .bodyS, color: UsoolColor.Text.secondary, lineHeight: .declared)
    }

    /// The card takes the narrow sides at accessibility sizes: the words of a why are very wide there ("recommended."
    /// is wider than a 375 pt phone's text column at AX5 with 16 pt sides; ADR 025 addendum).
    var body: some View {
        Card(sides: .narrowAtAccessibilitySizes) {
            VStack(alignment: .leading, spacing: UsoolSpace.scale[3]) {
                UsoolText(verbatim: verdict, style: .bodyS, weight: .extrabold, color: UsoolColor.Green.s700)
                Self.whyText(why)
            }
            .accessibilityElement(children: .combine)
        }
    }
}

#if DEBUG
@MainActor private func samplePage(
    _ question: QuizSampleQuestion = QuizSample.first[0], picked: Int? = nil
) -> some View {
    ScrollView {
        QuizQuestion(
            topic: question.topic, prompt: question.prompt, options: question.options,
            reveal: picked.map {
                QuizQuestion.Reveal(
                    selectedIndex: $0, correctIndex: question.answer,
                    verdict: $0 == question.answer ? QuizSample.verdictCorrect : QuizSample.verdictWrong,
                    why: question.why
                )
            },
            onSelect: { _ in }
        )
        .padding(22)
    }
    .background(UsoolColor.Surface.canvas)
}

#Preview("Unanswered") { samplePage() }
#Preview("Answered right") { samplePage(picked: QuizSample.first[0].answer) }
#Preview("Answered wrong") { samplePage(picked: 1) }
#Preview("Longest prompt, answered wrong") { samplePage(QuizSample.longestPrompt, picked: 0) }
#Preview("Longest option") { samplePage(QuizSample.longestOption) }
#Preview("Answered wrong, AX3") { samplePage(picked: 1).dynamicTypeSize(.accessibility3) }
#Preview("Answered wrong, AX5") { samplePage(picked: 1).dynamicTypeSize(.accessibility5) }
#endif
