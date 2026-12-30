import SwiftUI
import UsoolDesign

/// The end of a check-in: a seal, the score as "n of m", a message, the next action and a "Try again" link. Values in
/// and closures out. Both numbers are inputs (the count comes from the content pack, never from this view), and so
/// are the message and the two titles: the screen chooses the pass message or the gentle one (docs/09 §5) and this
/// view only lays it out. No pass mark, no guilt wording, nothing here can be lost.
///
/// The card is as tall as its content. Centring it in the screen (the frame does) is the screen's layout.
public struct ResultCard: View {
    private let score: Int
    private let total: Int
    private let message: String
    private let nextTitle: String
    private let tryAgainTitle: String
    private let onNext: () -> Void
    private let onTryAgain: () -> Void
    @Environment(\.locale) private var locale

    /// - Parameters:
    ///   - score: how many answers were right.
    ///   - total: how many questions the check-in has.
    ///   - message: the lesson's pass message, or the gentle message for a low score.
    ///   - nextTitle: the primary button, for example "Next: <lesson title>".
    ///   - tryAgainTitle: the link under it.
    public init(
        score: Int, total: Int, message: String, nextTitle: String, tryAgainTitle: String,
        onNext: @escaping () -> Void, onTryAgain: @escaping () -> Void
    ) {
        self.score = score
        self.total = total
        self.message = message
        self.nextTitle = nextTitle
        self.tryAgainTitle = tryAgainTitle
        self.onNext = onNext
        self.onTryAgain = onTryAgain
    }

    /// The next action (the screen decides where it goes).
    func proceed() { onNext() }

    /// Back to the first question (the reducer's `tryAgain`).
    func restart() { onTryAgain() }

    /// The frame's seal is 72 wide (`<svg width="72" height="72">`).
    static var sealSize: CGFloat { 72 }
    /// The frame's message is `max-width: 300px`.
    static var messageMaxWidth: CGFloat { 300 }

    /// "n of m", from the UsoolUI catalog key `ResultCard.score` (its default value says the same, so a failed lookup
    /// still speaks the words and never the key).
    static func scoreText(_ score: Int, of total: Int, locale: Locale, bundle: Bundle = .module) -> String {
        String(localized: "ResultCard.score", defaultValue: "\(score) of \(total)", bundle: bundle, locale: locale)
    }

    public var body: some View {
        VStack(spacing: UsoolSpace.scale[8]) {
            ResultSeal()
            UsoolText(
                verbatim: Self.scoreText(score, of: total, locale: locale), style: .titleL, alignment: .center
            )
            .accessibilityAddTraits(.isHeader)
            ResultMessage(text: message)
            // The two titles arrive finished (a lesson title is already resolved): drawn as given, never read as a
            // catalog key or as markdown a second time.
            VerbatimPillButton(title: nextTitle, variant: .primary, action: proceed)
                .padding(.top, UsoolSpace.scale[6])
            VerbatimPillButton(title: tryAgainTitle, variant: .ghost, action: restart)
        }
        .frame(maxWidth: .infinity)
    }
}

/// The message under the score, centred and no wider than the frame's 300 pt.
struct ResultMessage: View {
    let text: String

    var body: some View {
        UsoolText(
            verbatim: text, style: .body, color: UsoolColor.Text.secondary, alignment: .center, lineHeight: .declared
        )
            .frame(maxWidth: ResultCard.messageMaxWidth)
    }
}

/// The frame's seal: two squares, one turned 45 degrees, in thin green lines around a gold dot. Decoration only.
private struct ResultSeal: View {
    /// The frame draws it on a 24 grid: squares 14 wide, 1.2 line, a 2.4 dot, the whole 72 wide.
    @ScaledMetric(relativeTo: .title) private var size = ResultCard.sealSize

    var body: some View {
        let unit = size / 24
        ZStack {
            Rectangle().stroke(UsoolColor.Brand.green, lineWidth: unit * 1.2)
                .frame(width: unit * 14, height: unit * 14)
            Rectangle().stroke(UsoolColor.Brand.green, lineWidth: unit * 1.2)
                .frame(width: unit * 14, height: unit * 14)
                .rotationEffect(.degrees(45))
            Circle().fill(UsoolColor.Brand.gold)
                .frame(width: unit * 4.8, height: unit * 4.8)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

#if DEBUG
@MainActor private func samplePage(score: Int, message: String) -> some View {
    ScrollView {
        ResultCard(
            score: score, total: QuizSample.first.count, message: message, nextTitle: QuizSample.nextTitle,
            tryAgainTitle: QuizSample.tryAgain, onNext: {}, onTryAgain: {}
        )
        .padding(22)
    }
    .background(UsoolColor.Surface.canvas)
}

private let allRight = QuizSample.first.count

#Preview("All right") { samplePage(score: allRight, message: QuizSample.passMessage) }
#Preview("Two right") { samplePage(score: allRight - 1, message: QuizSample.passMessage) }
#Preview("One right, the gentle message") { samplePage(score: allRight - 2, message: QuizSample.lowScoreMessage) }
#Preview("One right, AX3") {
    samplePage(score: allRight - 2, message: QuizSample.lowScoreMessage).dynamicTypeSize(.accessibility3)
}
#Preview("All right, AX5") {
    samplePage(score: allRight, message: QuizSample.passMessage).dynamicTypeSize(.accessibility5)
}
#Preview("Longest pass message, AX5") {
    samplePage(score: allRight, message: QuizSample.longestPassMessage).dynamicTypeSize(.accessibility5)
}
#endif
