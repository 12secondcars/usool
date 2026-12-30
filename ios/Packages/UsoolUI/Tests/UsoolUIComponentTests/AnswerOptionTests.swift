import Accessibility
import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("AnswerOption")
struct AnswerOptionTests {
    /// Sample text is the generated check-in text (content/checkins/1.3.yaml question 1), never typed here.
    private static let options = QuizSample.first[0].options
    private static let longest = QuizSample.longestOption.options[QuizSample.longestOptionIndex]

    private func face(
        _ text: String = options[0], _ state: AnswerOption.State = .idle, pressed: Bool = false
    ) -> AnswerOptionFace {
        AnswerOptionFace(text: text, state: state, isPressed: pressed)
    }

    private func option(
        _ state: AnswerOption.State = .idle, text: String = options[0], announcement: String? = nil,
        action: @escaping () -> Void = {}
    ) -> AnswerOption {
        AnswerOption(text: text, state: state, announcement: announcement, action: action)
    }

    private var states: some View {
        VStack(spacing: UsoolSpace.scale[5]) {
            face(Self.options[0], .idle)
            face(Self.options[1], .wrong)
            face(Self.options[2], .correct)
            face(Self.options[0], .disabled)
        }
        .padding(22)
    }

    private var longestOptionInEveryLook: some View {
        VStack(spacing: UsoolSpace.scale[5]) {
            face(Self.longest, .idle)
            face(Self.longest, .wrong)
            face(Self.longest, .correct)
            face(Self.longest, .idle, pressed: true)
        }
        .padding(22)
    }

    // Snapshots

    @Test func everyStateAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: states, name: "answeroption_states", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func everyStateHoldsAtAX5() {
        assertSnapshot(of: states, name: "answeroption_states", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE])
    }

    @Test func theLongestRealOptionAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: longestOptionInEveryLook, name: "answeroption_longest", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func theLongestRealOptionHoldsAtAX5() {
        assertSnapshot(
            of: longestOptionInEveryLook, name: "answeroption_longest", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE]
        )
    }

    // Behaviour: a revealed option cannot be tapped again

    @Test func onlyAnIdleOptionRunsItsAction() {
        for state in AnswerOption.State.allCases {
            var taps = 0
            option(state, action: { taps += 1 }).trigger(environmentEnabled: true)
            #expect(taps == (state == .idle ? 1 : 0), "\(state)")
        }
    }

    @Test func anIdleOptionInsideADisabledAncestorDoesNotFire() {
        var taps = 0
        let live = option(.idle, action: { taps += 1 })
        live.trigger(environmentEnabled: false)
        #expect(taps == 0)
        // Positive control: the same option fires when nothing disables it.
        live.trigger(environmentEnabled: true)
        #expect(taps == 1)
    }

    // Behaviour: the announcement (QA 4.4). Run against a spy that stands in for the VoiceOver notification.

    @Test func choosingARevealedOptionPostsTheCallersAnnouncementOnce() throws {
        for revealed in [AnswerOption.State.correct, .wrong] {
            var posted: [AttributedString] = []
            option(revealed, announcement: QuizSample.announcement)
                .announce(from: .idle, to: revealed) { posted.append($0) }
            #expect(posted.count == 1, "\(revealed)")
            #expect(String(try #require(posted.first).characters) == QuizSample.announcement)
        }
    }

    // A result is heard even if VoiceOver is mid-sentence.
    @Test func theAnnouncementIsHighPriority() throws {
        var posted: [AttributedString] = []
        option(.wrong, announcement: QuizSample.announcement).announce(from: .idle, to: .wrong) { posted.append($0) }
        #expect(try #require(posted.first).accessibilitySpeechAnnouncementPriority == .high)
    }

    @Test func nothingIsAnnouncedWhenNoResultIsRevealedOrNoTextWasGiven() {
        var posted: [AttributedString] = []
        let spy: (AttributedString) -> Void = { posted.append($0) }
        let withText = option(.idle, announcement: QuizSample.announcement)
        // Not a reveal: the option is created revealed, goes back to idle, or becomes disabled.
        withText.announce(from: .correct, to: .idle, post: spy)
        withText.announce(from: .idle, to: .disabled, post: spy)
        withText.announce(from: .idle, to: .idle, post: spy)
        // Already revealed: no second announcement.
        withText.announce(from: .correct, to: .wrong, post: spy)
        // The option that is revealed only because another was chosen carries no announcement.
        option(.correct, announcement: nil).announce(from: .idle, to: .correct, post: spy)
        option(.correct, announcement: "").announce(from: .idle, to: .correct, post: spy)
        #expect(posted.isEmpty, "\(posted)")
        // Positive control: the same spy hears a real reveal.
        withText.announce(from: .idle, to: .correct, post: spy)
        #expect(posted.count == 1)
    }

    // Accessibility, read from the elements the hosted view attaches.

    @Test func anIdleOptionIsOneButtonWhoseLabelIsTheText() throws {
        let nodes = accessibilityNodes(of: option(.idle))
        #expect(nodes.count == 1, "one element per option: \(nodes)")
        let node = try #require(nodes.first)
        #expect(node.traits.contains(.button))
        #expect(!node.traits.contains(.notEnabled))
        #expect(node.label == Self.options[0])
        #expect(node.value == nil || node.value == "")
    }

    @Test func aRevealedOptionSaysItsResultInWordsAndIsNoLongerAButton() throws {
        let correct = try #require(accessibilityNodes(of: option(.correct)).first)
        let wrong = try #require(accessibilityNodes(of: option(.wrong)).first)
        #expect(correct.label == Self.options[0])
        #expect(correct.value == "Correct")
        #expect(wrong.label == Self.options[0])
        #expect(wrong.value == "Not quite")
        #expect(correct.value != wrong.value)
        for node in [correct, wrong] {
            #expect(!node.traits.contains(.button), "a locked option offers no action")
            #expect(node.traits.contains(.staticText))
        }
    }

    @Test func aDisabledOptionIsNotEnabledForVoiceOver() throws {
        let node = try #require(accessibilityNodes(of: option(.disabled)).first)
        #expect(node.traits.contains(.notEnabled))
        // Positive control: the idle option is not.
        #expect(!(try #require(accessibilityNodes(of: option(.idle)).first)).traits.contains(.notEnabled))
    }

    @Test(arguments: [SnapshotTextSize.standard, .ax3, .ax5])
    func everyOptionIsAtLeast56PointsTallAndFillsTheWidth(size: SnapshotTextSize) {
        for state in AnswerOption.State.allCases {
            let fitted = fittedSize(of: option(state, text: Self.options[0]), width: 375, textSize: size)
            #expect(fitted.height >= 56, "\(state) at \(size): \(fitted.height)")
            #expect(fitted.width == 375, "\(state) at \(size): \(fitted.width)")
        }
    }

    // Design, read from what is drawn

    private func pixels(
        _ state: AnswerOption.State, text: String = options[0], size: SnapshotTextSize = .standard
    ) throws -> PixelProbe {
        try #require(PixelProbe(face(text, state).padding(22), textSize: size))
    }

    private func has(_ pixels: PixelProbe, _ colour: Color, tolerance: Int = 2) -> Bool {
        let rect = CGRect(x: 0, y: 0, width: pixels.pointSize.width, height: pixels.pointSize.height)
        return pixels.nearest(to: .init(colour), in: rect).distance(to: .init(colour)) <= tolerance
    }

    // Red-orange is for a wrong answer and nothing else (03 section 1).
    @Test func redOrangeAppearsOnAWrongAnswerOnly() throws {
        #expect(has(try pixels(.wrong), UsoolColor.Feedback.wrongBorder))
        #expect(has(try pixels(.wrong), UsoolColor.Feedback.wrongFill))
        for state in [AnswerOption.State.idle, .correct, .disabled] {
            #expect(!has(try pixels(state), UsoolColor.Feedback.wrongBorder), "\(state)")
            #expect(!has(try pixels(state), UsoolColor.Feedback.wrongFill), "\(state)")
        }
    }

    @Test func aCorrectOptionHasAGreenTintAndATwoPointGreenBorder() throws {
        let drawn = try pixels(.correct)
        // Left edge of the card is at x = 22 (the snapshot's padding); the 2 pt border covers 22 to 24.
        let middle = drawn.pointSize.height / 2
        #expect(drawn.color(x: 23, y: middle).distance(to: .init(UsoolColor.Brand.green)) <= 2)
        #expect(drawn.color(x: 25, y: middle).distance(to: .init(UsoolColor.Surface.greenTint)) <= 2)
        let wrong = try pixels(.wrong)
        #expect(wrong.color(x: 23, y: middle).distance(to: .init(UsoolColor.Feedback.wrongBorder)) <= 2)
        let idle = try pixels(.idle)
        #expect(idle.color(x: 25, y: middle).distance(to: .init(UsoolColor.Surface.card)) <= 2)
        #expect(idle.color(x: 22.5, y: middle).distance(to: .init(UsoolColor.Border.default)) <= 4)
    }

    // Colour is never the only signal: a revealed option also draws an icon, an idle one does not.
    @Test func aRevealedOptionDrawsAnIconAndAnIdleOneDoesNot() throws {
        func iconColourPresent(_ state: AnswerOption.State, _ colour: Color) throws -> Bool {
            let drawn = try pixels(state)
            let right = CGRect(x: drawn.pointSize.width - 22 - 16 - 24, y: 0, width: 24, height: drawn.pointSize.height)
            return drawn.nearest(to: .init(colour), in: right).distance(to: .init(colour)) <= 8
        }
        #expect(try iconColourPresent(.correct, UsoolColor.Brand.green))
        #expect(try iconColourPresent(.wrong, UsoolColor.Feedback.wrongBorder))
        #expect(!(try iconColourPresent(.idle, UsoolColor.Brand.green)))
        #expect(!(try iconColourPresent(.idle, UsoolColor.Feedback.wrongBorder)))
        // A disabled option (the others, once an answer is revealed) draws no icon either, in either colour.
        #expect(!(try iconColourPresent(.disabled, UsoolColor.Brand.green)))
        #expect(!(try iconColourPresent(.disabled, UsoolColor.Feedback.wrongBorder)))
    }

    // 03 section 8: at accessibility sizes the icon sits above the text, so the words get the whole line.
    @Test func theIconStacksAboveTheTextAtAccessibilitySizesAndBesideItOtherwise() throws {
        func rows(_ size: SnapshotTextSize) throws -> (iconBottom: Int, textTop: Int) {
            let drawn = try pixels(.correct, text: Self.options[1], size: size)
            let green = PixelProbe.RGB(UsoolColor.Brand.green)
            let ink = PixelProbe.RGB(UsoolColor.Text.primary)
            let inside = 22 * Int(drawn.scale) + 8 * Int(drawn.scale)
            func rowsWith(_ colour: PixelProbe.RGB) -> [Int] {
                (0..<drawn.pixels.height).filter { row in
                    (inside..<(drawn.pixels.width - inside)).contains {
                        drawn.color(column: $0, row: row).distance(to: colour) <= 6
                    }
                }
            }
            // The 2 pt green border also matches; the icon is the green inside the card, away from its edges.
            let card = 22 * Int(drawn.scale) + 2 * Int(drawn.scale)
            let margin = 6 * Int(drawn.scale)
            let iconRows = rowsWith(green).filter { $0 > card + margin && $0 < drawn.pixels.height - card - margin }
            return (try #require(iconRows.max()), try #require(rowsWith(ink).min()))
        }
        let regular = try rows(.standard)
        #expect(
            regular.textTop < regular.iconBottom,
            "beside: text from \(regular.textTop), icon to \(regular.iconBottom)"
        )
        let large = try rows(.ax3)
        #expect(large.textTop > large.iconBottom, "stacked: text from \(large.textTop), icon to \(large.iconBottom)")
    }

    @Test func pressedDimsTo082OnlyWhileTheOptionCanBeChosen() {
        #expect(AnswerOptionStyle.opacity(isPressed: true, state: .idle, isEnabled: true) == 0.82)
        #expect(AnswerOptionStyle.opacity(isPressed: false, state: .idle, isEnabled: true) == 1)
        #expect(AnswerOptionStyle.opacity(isPressed: true, state: .idle, isEnabled: false) == 1)
        for state in [AnswerOption.State.correct, .wrong, .disabled] {
            #expect(AnswerOptionStyle.opacity(isPressed: true, state: state, isEnabled: true) == 1, "\(state)")
        }
    }

    @Test func aPressedIdleOptionDrawsAtTheEightyTwoPercentOfTheUnpressedOne() throws {
        let unpressed = try #require(PixelProbe(face(Self.options[0]).padding(22), background: .black))
        let pressedFace = face(Self.options[0], pressed: true).padding(22)
        let pressed = try #require(PixelProbe(pressedFace, background: .black))
        let point = CGPoint(x: 60, y: unpressed.pointSize.height / 2 + 20)
        let before = unpressed.color(x: point.x, y: point.y)
        let expected = before.blended(UsoolMotion.pressOpacity, over: .init(Color.black))
        #expect(pressed.color(x: point.x, y: point.y).distance(to: expected) <= 2)
        #expect(before.distance(to: pressed.color(x: point.x, y: point.y)) > 20, "positive control")
    }

    @Test func textMeetsContrastOnEveryFill() {
        for state in AnswerOption.State.allCases {
            #expect(Contrast.ratio(AnswerOptionPalette.text, AnswerOptionPalette.fill(state)) >= 4.5, "\(state)")
        }
        // The icon is a graphic: 3 to 1 against its own fill.
        #expect(Contrast.ratio(UsoolColor.Brand.green, AnswerOptionPalette.fill(.correct)) >= 3)
        #expect(Contrast.ratio(UsoolColor.Feedback.wrongBorder, AnswerOptionPalette.fill(.wrong)) >= 3)
    }
}

/// The longest real option on the narrowest phone at the largest size.
@MainActor
@Suite("AnswerOption layout")
struct AnswerOptionLayoutTests {
    private static let options = QuizSample.first[0].options
    private static let longest = QuizSample.longestOption.options[QuizSample.longestOptionIndex]
    /// The shortest option of the longest-option question (taken from the generated sample, never typed).
    private static let shortest = QuizSample.longestOption.options.min { $0.count < $1.count } ?? ""

    private func option(_ state: AnswerOption.State, text: String) -> AnswerOption {
        AnswerOption(text: text, state: state, action: {})
    }

    // The longest real option on the narrowest phone at the largest size: no word breaks and nothing clips.
    private func breaksAPiece(_ text: String, width: CGFloat) -> Bool {
        WordFit.breaksAPiece(text, width: width) { UsoolText(verbatim: $0, style: .body, weight: .semibold) }
    }

    @Test func noPieceOfTheLongestOptionOrTheLongestWordBreaksAtAX5On375() {
        // The text's line is the phone's width less the screen's 22 pt margins and the option's own padding.
        let line = 375 - 2 * UsoolSpace.scale[11] - 2 * UsoolSpace.scale[8]
        // The options of the questions the other samples were chosen from (the longest why, the longest word) too.
        let samples = [Self.longest, QuizSample.longestWord] + Self.options + QuizSample.longestPrompt.options
        let whole = QuizSample.longestWhy.options + QuizSample.longestWordQuestion.options
        for text in samples + whole {
            #expect(!breaksAPiece(text, width: line), "\"\(text)\"")
        }
        // Positive control: a word with no break in it that is too long for the line does break.
        #expect(breaksAPiece(String(repeating: "W", count: 40), width: line))
    }

    @Test func theLongestOptionFitsTheScreenAtAX5On375WithoutClipping() {
        let phone = 375 - 2 * UsoolSpace.scale[11]
        let fitted = fittedSize(of: option(.wrong, text: Self.longest), width: phone, textSize: .ax5)
        #expect(fitted.width == phone, "\(fitted)")
        // A text of N lines is taller than one line: the option grew to hold it instead of cutting it.
        let oneLine = fittedSize(of: option(.wrong, text: Self.shortest), width: phone, textSize: .ax5)
        #expect(fitted.height > oneLine.height, "\(fitted) against \(oneLine)")
    }
}
