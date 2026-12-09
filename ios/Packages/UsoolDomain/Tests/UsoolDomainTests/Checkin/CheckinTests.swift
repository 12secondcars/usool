import Testing
@testable import UsoolDomain

/// The answer key of the prototype check-in for lesson 1.3 (`content/quiz-1.3.yaml`): 3, 4 and 4 options,
/// correct options 2, 1 and 1. Only indices; the question text stays in the content pack.
private let lesson13 = [
    Checkin.Question(optionCount: 3, answer: 2),
    Checkin.Question(optionCount: 4, answer: 1),
    Checkin.Question(optionCount: 4, answer: 1),
]

private func run(_ actions: [Checkin.Action], from state: Checkin.State? = nil) -> Checkin.State {
    actions.reduce(state ?? Checkin.State(questions: lesson13), Checkin.reduce)
}

@Suite("Check-in reducer")
struct CheckinTests {
    @Test("CI-1: correct, wrong, correct gives 2 of 3 with the prototype's verdicts")
    func scoresAWholeRun() {
        var state = Checkin.State(questions: lesson13)
        #expect(state.index == 0)
        #expect(state.verdict == nil)

        state = Checkin.reduce(state, .pick(2))
        #expect(state.verdict == .correct)
        #expect(state.verdict?.catalogKey == "That's right.")
        state = Checkin.reduce(state, .next)

        state = Checkin.reduce(state, .pick(3))
        #expect(state.verdict == .wrong)
        #expect(state.verdict?.catalogKey == "Not quite. Here's why:")
        state = Checkin.reduce(state, .next)

        state = Checkin.reduce(state, .pick(1))
        #expect(state.verdict == .correct)
        state = Checkin.reduce(state, .next)

        #expect(state.isFinished)
        #expect(state.score == 2)
        #expect(state.total == 3)
        #expect(state.answers == [2, 3, 1])
        #expect(state.verdict == nil)
        #expect(state.primaryButton == nil)
    }

    @Test("CI-2: a second pick on the same question is ignored")
    func secondPickIgnored() {
        let wrongThenRight = run([.pick(0), .pick(2)])
        #expect(wrongThenRight.picked == 0)
        #expect(wrongThenRight.score == 0)
        #expect(wrongThenRight.verdict == .wrong)

        let rightThenWrong = run([.pick(2), .pick(0)])
        #expect(rightThenWrong.picked == 2)
        #expect(rightThenWrong.score == 1)
        #expect(rightThenWrong.answers == [2])
    }

    @Test("CI-3: Try again resets index, pick and score", arguments: [
        [Checkin.Action](),
        [.pick(2)],
        [.pick(2), .next, .pick(1)],
        [.pick(2), .next, .pick(1), .next, .pick(1), .next],
    ])
    func tryAgain(_ before: [Checkin.Action]) {
        let state = run(before + [.tryAgain])
        #expect(state.index == 0)
        #expect(state.picked == nil)
        #expect(state.score == 0)
        #expect(state.answers.isEmpty)
        #expect(state.isFinished == false)
        #expect(state == Checkin.State(questions: lesson13))
    }

    @Test("CI-4: the last question's button says See results")
    func lastQuestionButton() {
        let first = run([.pick(2)])
        #expect(first.primaryButton == .nextQuestion)
        #expect(first.primaryButton?.catalogKey == "Next question")

        let lastUnanswered = run([.pick(2), .next, .pick(1), .next])
        #expect(lastUnanswered.isLastQuestion)
        #expect(lastUnanswered.primaryButton == nil)

        let last = Checkin.reduce(lastUnanswered, .pick(0))
        #expect(last.primaryButton == .seeResults)
        #expect(last.primaryButton?.catalogKey == "See results")
    }

    // MARK: Edges

    @Test("Next does nothing until the question is answered")
    func nextNeedsAnAnswer() {
        let state = run([.next, .next])
        #expect(state.index == 0)
        #expect(state.primaryButton == nil)
    }

    @Test("Picks outside the options are ignored", arguments: [-1, 3, 99])
    func outOfRangePick(_ option: Int) {
        let state = run([.pick(option)])
        #expect(state.picked == nil)
        #expect(state.score == 0)
        #expect(state.answers.isEmpty)
    }

    @Test("After the results, picks and next are ignored")
    func finishedIsStable() {
        let finished = run([.pick(2), .next, .pick(1), .next, .pick(1), .next])
        #expect(finished.isFinished)
        #expect(run([.pick(0), .next, .pick(1)], from: finished) == finished)
        #expect(finished.currentQuestion == nil)
        #expect(finished.isLastQuestion == false)
    }

    @Test("An empty check-in is finished at once with 0 of 0")
    func emptyCheckin() {
        let state = Checkin.State(questions: [])
        #expect(state.isFinished)
        #expect(state.score == 0)
        #expect(state.total == 0)
        #expect(state.verdict == nil)
        #expect(state.primaryButton == nil)
        #expect(Checkin.reduce(state, .pick(0)) == state)
        #expect(Checkin.reduce(state, .tryAgain) == state)
    }

    @Test("The current question follows the index")
    func currentQuestion() {
        #expect(run([]).currentQuestion == lesson13[0])
        #expect(run([.pick(2), .next]).currentQuestion == lesson13[1])
    }

    @Test("Every combination of picks scores the number of right answers")
    func everyCombination() {
        for first in 0..<3 {
            for second in 0..<4 {
                for third in 0..<4 {
                    let picks = [first, second, third]
                    let state = run([.pick(first), .next, .pick(second), .next, .pick(third), .next])
                    let expected = zip(picks, lesson13).filter { $0.0 == $0.1.answer }.count
                    #expect(state.isFinished)
                    #expect(state.score == expected)
                    #expect(state.answers == picks)
                }
            }
        }
    }
}
