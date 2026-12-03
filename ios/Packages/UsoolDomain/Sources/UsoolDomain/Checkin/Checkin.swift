/// The check-in state machine (PRD §6.6, QA CI-1 to CI-4), matching the prototype's `Quiz` frame: one answer per
/// question, locked once chosen; "Next" only after answering; the last question leads to the results; Try again
/// starts over. No pass mark gates anything.
///
/// Only answer indices live here. Prompts, options and explanations stay in the content pack.
public enum Checkin {
    /// One question as the reducer sees it: how many options it has and which one is right (0-based).
    public struct Question: Equatable, Sendable {
        public let optionCount: Int
        public let answer: Int

        public init(optionCount: Int, answer: Int) {
            self.optionCount = optionCount
            self.answer = answer
        }
    }

    public struct State: Equatable, Sendable {
        public let questions: [Question]
        /// The current question; equals `total` once the results are showing.
        public private(set) var index = 0
        /// The option chosen on the current question, if any.
        public private(set) var picked: Int?
        public private(set) var score = 0
        /// The option chosen for each question answered so far, in order (what `CheckinAttempt.answers` stores).
        public private(set) var answers: [Int] = []

        public init(questions: [Question]) {
            self.questions = questions
        }

        public var total: Int { questions.count }

        /// True on the results screen.
        public var isFinished: Bool { index >= questions.count }

        public var currentQuestion: Question? { isFinished ? nil : questions[index] }

        public var isLastQuestion: Bool { !isFinished && index == questions.count - 1 }

        /// Shown once the current question is answered.
        public var verdict: Verdict? {
            guard let picked, let currentQuestion else { return nil }
            return picked == currentQuestion.answer ? .correct : .wrong
        }

        /// The button under an answered question; nil before answering and on the results screen.
        public var primaryButton: PrimaryButton? {
            guard picked != nil, !isFinished else { return nil }
            return isLastQuestion ? .seeResults : .nextQuestion
        }

        fileprivate mutating func pick(_ option: Int) {
            guard picked == nil, let currentQuestion, (0..<currentQuestion.optionCount).contains(option) else { return }
            picked = option
            answers.append(option)
            if option == currentQuestion.answer { score += 1 }
        }

        fileprivate mutating func advance() {
            guard picked != nil, !isFinished else { return }
            index += 1
            picked = nil
        }
    }

    public enum Action: Equatable, Sendable {
        /// Choose an option (0-based) on the current question.
        case pick(Int)
        /// "Next question" or "See results".
        case next
        /// "Try again": back to the first question with a score of 0.
        case tryAgain
    }

    /// Pure reducer. Actions that make no sense in the current state are ignored.
    public static func reduce(_ state: State, _ action: Action) -> State {
        var next = state
        switch action {
        case let .pick(option): next.pick(option)
        case .next: next.advance()
        case .tryAgain: next = State(questions: state.questions)
        }
        return next
    }

    /// The verdict after answering. `catalogKey` is the String Catalog key: the English source string from QA §4.3
    /// and 03 Design System.
    public enum Verdict: Equatable, Sendable {
        case correct
        case wrong

        public var catalogKey: String {
            switch self {
            case .correct: "That's right."
            case .wrong: "Not quite. Here's why:"
            }
        }
    }

    /// The label of the button under an answered question (String Catalog key, English source string).
    public enum PrimaryButton: Equatable, Sendable {
        case nextQuestion
        case seeResults

        public var catalogKey: String {
            switch self {
            case .nextQuestion: "Next question"
            case .seeResults: "See results"
            }
        }
    }
}
