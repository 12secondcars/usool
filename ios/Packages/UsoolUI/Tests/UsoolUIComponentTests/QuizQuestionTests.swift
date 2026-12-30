import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("QuizQuestion")
struct QuizQuestionTests {
    /// Every sample is generated check-in text (`QuizSample`), taken whole: a question's prompt, options, answer and
    /// why always belong together.
    private static let sample = QuizSample.first[0]

    private func reveal(_ question: QuizSampleQuestion = sample, picked: Int) -> QuizQuestion.Reveal {
        QuizQuestion.Reveal(
            selectedIndex: picked, correctIndex: question.answer,
            verdict: picked == question.answer ? QuizSample.verdictCorrect : QuizSample.verdictWrong,
            why: question.why
        )
    }

    private func quiz(
        _ question: QuizSampleQuestion = sample, picked: Int? = nil, onSelect: @escaping (Int) -> Void = { _ in }
    ) -> QuizQuestion {
        QuizQuestion(
            topic: question.topic, prompt: question.prompt, options: question.options,
            reveal: picked.map { reveal(question, picked: $0) }, onSelect: onSelect
        )
    }

    private func page(_ view: some View) -> some View {
        view.padding(.horizontal, UsoolSpace.scale[11]).padding(.vertical, UsoolSpace.scale[11])
    }

    // Snapshots

    @Test func unansweredAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: page(quiz()), name: "quizquestion_unanswered", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func answeredRightAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(
            of: page(quiz(picked: Self.sample.answer)), name: "quizquestion_right", devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test func answeredWrongAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: page(quiz(picked: 1)), name: "quizquestion_wrong", devices: [.iPhone17, .iPhoneSE])
    }

    // Two pictures, not one tall one: at AX5 on 375 pt the two together are taller than an image can be.
    @Test func theLongestRealPromptAndOptionAtDefaultAndAX3OnBothWidths() {
        let both: [SnapshotDevice] = [.iPhone17, .iPhoneSE]
        assertSnapshot(
            of: page(quiz(QuizSample.longestPrompt, picked: 0)), name: "quizquestion_longest_prompt", devices: both
        )
        assertSnapshot(of: page(quiz(QuizSample.longestOption)), name: "quizquestion_longest_option", devices: both)
    }

    // The question with the longest "why" (the verdict card at its tallest), answered wrong, and the question that
    // holds the longest word (lesson 7.5's), at the largest size on the narrowest phone.
    @Test func theLongestWhyAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(
            of: page(quiz(QuizSample.longestWhy, picked: 0)), name: "quizquestion_longest_why",
            devices: [.iPhone17, .iPhoneSE]
        )
    }

    // At AX5 the whole question with four options and the longest why is taller than an image can be (the harness
    // reports "the view did not render"), so the verdict card, which holds the why, is drawn on its own there.
    @Test func theLongestWhyAndTheLongestWordQuestionHoldAtAX5() {
        assertSnapshot(
            of: page(QuizVerdict(verdict: QuizSample.verdictWrong, why: QuizSample.longestWhy.why)),
            name: "quizverdict_longest_why", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE]
        )
        assertSnapshot(
            of: page(quiz(QuizSample.longestWordQuestion, picked: 0)), name: "quizquestion_longest_word",
            sizes: [.ax5], devices: [.iPhoneSE]
        )
    }

    @Test func everyLookHoldsAtAX5() {
        let both: [SnapshotDevice] = [.iPhone17, .iPhoneSE]
        assertSnapshot(of: page(quiz()), name: "quizquestion_unanswered", sizes: [.ax5], devices: both)
        assertSnapshot(of: page(quiz(picked: 1)), name: "quizquestion_wrong", sizes: [.ax5], devices: both)
        assertSnapshot(
            of: page(quiz(QuizSample.longestPrompt, picked: 0)), name: "quizquestion_longest_prompt", sizes: [.ax5],
            devices: both
        )
        assertSnapshot(
            of: page(quiz(QuizSample.longestOption)), name: "quizquestion_longest_option", sizes: [.ax5], devices: both
        )
    }

    // Behaviour: the view holds no answer and scores nothing; it maps the input to the options

    @Test func beforeAnAnswerEveryOptionIsIdle() {
        for index in Self.sample.options.indices { #expect(QuizQuestion.optionState(at: index, reveal: nil) == .idle) }
    }

    @Test func afterARightChoiceTheChosenOptionIsCorrectAndTheRestAreDisabled() {
        let right = reveal(picked: Self.sample.answer)
        let states = Self.sample.options.indices.map { QuizQuestion.optionState(at: $0, reveal: right) }
        #expect(states.count == Self.sample.options.count)
        #expect(states.filter { $0 == .correct }.count == 1 && states[Self.sample.answer] == .correct)
        #expect(states.filter { $0 == .disabled }.count == Self.sample.options.count - 1)
    }

    @Test func afterAWrongChoiceTheChoiceIsWrongTheRightOneIsShownAndTheRestAreDisabled() {
        let wrong = reveal(picked: 1)
        let states = Self.sample.options.indices.map { QuizQuestion.optionState(at: $0, reveal: wrong) }
        #expect(states.count == Self.sample.options.count)
        #expect(states[1] == .wrong && states[Self.sample.answer] == .correct)
        #expect(states.filter { $0 == .disabled }.count == Self.sample.options.count - 2)
    }

    // VoiceOver on a reveal says the verdict and the why exactly as the card shows them, once, on the chosen option
    // (default until H-40 n decides otherwise).
    @Test func onlyTheChosenOptionCarriesTheAnnouncementAndItIsTheVerdictAndTheWhyAsShown() {
        let wrong = reveal(picked: 1)
        let shown = "\(QuizSample.verdictWrong) \(Self.sample.why)"
        #expect(wrong.announcement == shown)
        let spoken = Self.sample.options.indices.map { QuizQuestion.announcement(at: $0, reveal: wrong) }
        #expect(spoken.count == Self.sample.options.count)
        #expect(spoken.enumerated().allSatisfy { $0.offset == 1 ? $0.element == shown : $0.element == nil })
        // The right answer's own words are the other verdict, with the same why.
        #expect(reveal(picked: Self.sample.answer).announcement == "\(QuizSample.verdictCorrect) \(Self.sample.why)")
        #expect(QuizQuestion.announcement(at: 1, reveal: nil) == nil)
    }

    // Options are locked after a choice (backlog G2-07).

    @Test func aTapGoesOutThroughTheClosureUntilTheQuestionIsAnswered() {
        var chosen: [Int] = []
        let open = quiz(onSelect: { chosen.append($0) })
        open.select(1)
        open.select(2)
        #expect(chosen == [1, 2])
        // Answered: every tap is ignored, the chosen option and the others alike.
        var late: [Int] = []
        let locked = quiz(picked: 1, onSelect: { late.append($0) })
        for index in Self.sample.options.indices { locked.select(index) }
        #expect(late.isEmpty)
    }

    @Test func aTapOutsideTheOptionsIsIgnored() {
        var chosen: [Int] = []
        let open = quiz(onSelect: { chosen.append($0) })
        open.select(-1)
        open.select(Self.sample.options.count)
        #expect(chosen.isEmpty)
        open.select(0)
        #expect(chosen == [0])
    }

    // Reduce Motion (03 section 6, QA 4.4): the verdict arrives with a fade, or instantly with no movement.

    @Test func withReduceMotionOffTheVerdictFadesInAndWithItOnItAppearsInstantly() {
        #expect(QuizQuestion.animation(reduceMotion: false) != nil)
        #expect(QuizQuestion.animation(reduceMotion: true) == nil)
        #expect(QuizQuestion.appearance(reduceMotion: false) == .fade)
        #expect(QuizQuestion.appearance(reduceMotion: true) == .instant)
    }

    // Accessibility, read from the elements the hosted view attaches

    @Test func theTreeIsTopicPromptThreeOptionsAndThenTheVerdictAfterAnAnswer() throws {
        let before = accessibilityNodes(of: quiz())
        let optionCount = Self.sample.options.count
        #expect(before.count == 2 + optionCount, "topic, prompt, the options: \(before.map { $0.label ?? "" })")
        #expect(before[0].label == Self.sample.topic)
        #expect(before[1].label == Self.sample.prompt)
        #expect(before[1].traits.contains(.header), "the prompt is the question's heading")
        #expect(!before[0].traits.contains(.header))
        #expect(Array(before[2...].compactMap(\.label)) == Self.sample.options)
        #expect(before[2...].allSatisfy { $0.traits.contains(.button) })

        let after = accessibilityNodes(of: quiz(picked: 1))
        #expect(after.count == 3 + optionCount, "the verdict joins the tree: \(after.map { $0.label ?? "" })")
        let verdict = try #require(after.last?.label)
        #expect(verdict.contains(QuizSample.verdictWrong))
        #expect(verdict.contains(Self.sample.why))
        // The result is in words on the options, and no option is a button any more.
        let options = Array(after[2..<(2 + optionCount)])
        let picked = 1
        let expected = Self.sample.options.indices.map { index in
            index == picked ? "Not quite" : (index == Self.sample.answer ? "Correct" : "")
        }
        #expect(options.map { $0.value ?? "" } == expected)
        #expect(options.allSatisfy { !$0.traits.contains(.button) || $0.traits.contains(.notEnabled) })
    }

    // Design, read from what is drawn

    private func has(_ pixels: PixelProbe, _ colour: Color) -> Bool {
        let rect = CGRect(x: 0, y: 0, width: pixels.pointSize.width, height: pixels.pointSize.height)
        return pixels.nearest(to: .init(colour), in: rect).distance(to: .init(colour)) <= 2
    }

    // Red-orange is for a wrong answer only: not before an answer, not on a right one (03 section 1).
    @Test func redOrangeAppearsOnlyWhenTheChoiceWasWrong() throws {
        let wrong = try #require(PixelProbe(page(quiz(picked: 1))))
        #expect(has(wrong, UsoolColor.Feedback.wrongBorder))
        for picked in [nil, Self.sample.answer] {
            let drawn = try #require(PixelProbe(page(quiz(picked: picked))))
            #expect(!has(drawn, UsoolColor.Feedback.wrongBorder), "picked \(String(describing: picked))")
            #expect(!has(drawn, UsoolColor.Feedback.wrongFill), "picked \(String(describing: picked))")
        }
    }

    @Test func theTopicIsSmallGoldTextAndTheVerdictSmallGreenText() throws {
        let drawn = try #require(PixelProbe(page(quiz(picked: 1))))
        #expect(has(drawn, UsoolColor.Gold.s700))
        #expect(has(drawn, UsoolColor.Green.s700))
        let unanswered = try #require(PixelProbe(page(quiz())))
        #expect(has(unanswered, UsoolColor.Gold.s700))
        #expect(!has(unanswered, UsoolColor.Green.s700), "positive control: no verdict before an answer")
    }

    @Test func theVerdictCardAddsHeightOnlyAfterAnAnswer() {
        let open = fittedSize(of: page(quiz()), width: 375).height
        let answered = fittedSize(of: page(quiz(picked: 1)), width: 375).height
        #expect(answered > open + 60, "\(open) then \(answered)")
    }

    @Test func textMeetsContrastOnItsSurface() {
        #expect(Contrast.ratio(UsoolColor.Gold.s700, UsoolColor.Surface.canvas) >= 4.5)
        #expect(Contrast.ratio(UsoolColor.Green.s700, UsoolColor.Surface.card) >= 4.5)
        #expect(Contrast.ratio(UsoolColor.Text.secondary, UsoolColor.Surface.card) >= 4.5)
        #expect(Contrast.ratio(UsoolColor.Text.primary, UsoolColor.Surface.canvas) >= 4.5)
    }

    // The longest real prompt and option on the narrowest phone at the largest size: no word breaks, nothing clips.
    private func breaksAPiece(_ text: String, width: CGFloat) -> Bool {
        WordFit.breaksAPiece(text, width: width) { UsoolText(verbatim: $0, style: .titleM) }
    }

    @Test func noPieceOfTheLongestPromptOrAnyPromptBreaksAtAX5On375() {
        let line = 375 - 2 * UsoolSpace.scale[11]
        let longest = [
            QuizSample.longestPrompt.prompt, QuizSample.longestOption.prompt, QuizSample.longestWhy.prompt,
            QuizSample.longestWordQuestion.prompt,
        ]
        let prompts = longest + QuizSample.first.map(\.prompt)
        for prompt in prompts {
            #expect(!breaksAPiece(prompt, width: line), "\"\(prompt)\"")
        }
        // Positive control: a word with no break in it that is too long for the line does break.
        #expect(breaksAPiece(String(repeating: "W", count: 40), width: line))
    }

    @Test func theLongestQuestionFitsTheScreenAtAX5On375() {
        let phone: CGFloat = 375
        for question in [
            QuizSample.longestPrompt, QuizSample.longestOption, QuizSample.longestWhy, QuizSample.longestWordQuestion,
        ] {
            let answered = fittedSize(of: page(quiz(question, picked: 0)), width: phone, textSize: .ax5)
            #expect(answered.width == phone, "\(answered)")
        }
    }
}
