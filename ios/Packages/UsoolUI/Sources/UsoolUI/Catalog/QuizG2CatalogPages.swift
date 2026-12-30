#if DEBUG
import SwiftUI
import UsoolDesign

/// Every state of the option, on the first check-in's first question (generated from the content pack).
struct AnswerOptionCatalogPage: View {
    private let options = QuizSample.first[0].options

    var body: some View {
        VStack(spacing: UsoolSpace.scale[5]) {
            AnswerOption(text: options[0], state: .idle, action: {})
            AnswerOption(text: options[1], state: .wrong, announcement: QuizSample.announcement, action: {})
            AnswerOption(text: options[2], state: .correct, action: {})
            AnswerOption(text: options[0], state: .disabled, action: {})
        }
        let longest = QuizSample.longestOption.options[QuizSample.longestOptionIndex]
        VStack(spacing: UsoolSpace.scale[5]) {
            AnswerOption(text: longest, state: .idle, action: {})
            AnswerOption(text: longest, state: .wrong, action: {})
        }
    }
}

/// The question holds no answer, so the page keeps what a screen would: which option was chosen. It stands in for
/// the check-in reducer only as far as the page needs; the view itself scores nothing.
struct QuizQuestionCatalogPage: View {
    @State private var picked: Int?
    private let question = QuizSample.first[0]

    private func quiz(_ question: QuizSampleQuestion, picked: Int?, onSelect: @escaping (Int) -> Void) -> some View {
        QuizQuestion(
            topic: question.topic, prompt: question.prompt, options: question.options,
            reveal: picked.map {
                QuizQuestion.Reveal(
                    selectedIndex: $0, correctIndex: question.answer,
                    verdict: $0 == question.answer ? QuizSample.verdictCorrect : QuizSample.verdictWrong,
                    why: question.why
                )
            },
            onSelect: onSelect
        )
    }

    var body: some View {
        // Live: tap an option; a second tap does nothing.
        quiz(question, picked: picked, onSelect: { picked = $0 })
        // Answered wrong, then right (fixed).
        quiz(question, picked: 1, onSelect: { _ in })
        quiz(question, picked: question.answer, onSelect: { _ in })
        quiz(QuizSample.longestPrompt, picked: 0, onSelect: { _ in })
    }
}

struct ResultCardCatalogPage: View {
    private func card(_ score: Int, _ message: String) -> some View {
        ResultCard(
            score: score, total: QuizSample.first.count, message: message, nextTitle: QuizSample.nextTitle,
            tryAgainTitle: QuizSample.tryAgain, onNext: {}, onTryAgain: {}
        )
    }

    var body: some View {
        card(QuizSample.first.count, QuizSample.passMessage)
        card(QuizSample.first.count - 2, QuizSample.lowScoreMessage)
    }
}
#endif
