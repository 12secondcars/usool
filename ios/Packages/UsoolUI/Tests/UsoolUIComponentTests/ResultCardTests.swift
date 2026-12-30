import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("ResultCard")
struct ResultCardTests {
    /// The count of questions is an input (here the first check-in's own three), never a literal in the view.
    private static let total = QuizSample.first.count
    /// The three results a person can see, counted from the check-in's own question count: all right, one short of
    /// all, and two short (the gentle message's side of docs/09 section 5).
    private static let allRight = total
    private static let oneShort = total - 1
    private static let twoShort = total - 2

    private func card(
        score: Int = ResultCardTests.allRight, total: Int = ResultCardTests.total,
        message: String = QuizSample.passMessage,
        onNext: @escaping () -> Void = {}, onTryAgain: @escaping () -> Void = {}
    ) -> ResultCard {
        ResultCard(
            score: score, total: total, message: message, nextTitle: QuizSample.nextTitle,
            tryAgainTitle: QuizSample.tryAgain, onNext: onNext, onTryAgain: onTryAgain
        )
    }

    private func page(_ view: some View) -> some View {
        view.padding(.horizontal, UsoolSpace.scale[11]).padding(.vertical, UsoolSpace.scale[11])
    }

    // Snapshots: the three results a person can see (all right, two right, one right with the gentle message).

    @Test func allRightAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: page(card()), name: "resultcard_all_right", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func twoRightAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(
            of: page(card(score: Self.oneShort)), name: "resultcard_two_right", devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test func oneRightWithTheGentleMessageAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(
            of: page(card(score: Self.twoShort, message: QuizSample.lowScoreMessage)), name: "resultcard_one_right",
            devices: [.iPhone17, .iPhoneSE]
        )
    }

    // The longest pass message of any check-in, at the largest size on the narrowest phone.
    @Test func theLongestPassMessageHoldsAtAX5() {
        assertSnapshot(
            of: page(card(message: QuizSample.longestPassMessage)), name: "resultcard_longest_pass", sizes: [.ax5],
            devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test func everyResultHoldsAtAX5() {
        let both: [SnapshotDevice] = [.iPhone17, .iPhoneSE]
        assertSnapshot(of: page(card()), name: "resultcard_all_right", sizes: [.ax5], devices: both)
        assertSnapshot(
            of: page(card(score: Self.oneShort)), name: "resultcard_two_right", sizes: [.ax5], devices: both
        )
        assertSnapshot(
            of: page(card(score: Self.twoShort, message: QuizSample.lowScoreMessage)), name: "resultcard_one_right",
            sizes: [.ax5], devices: both
        )
    }

    // Behaviour: two actions go out through closures, each its own

    @Test func nextAndTryAgainEachRunTheirOwnClosureOnly() {
        var next = 0, again = 0
        let live = card(onNext: { next += 1 }, onTryAgain: { again += 1 })
        live.proceed()
        #expect((next, again) == (1, 0))
        live.restart()
        #expect((next, again) == (1, 1))
    }

    // Accessibility, read from the elements the hosted view attaches

    @Test func theTreeIsTheScoreAsAHeadingThenTheMessageThenTwoButtons() throws {
        let nodes = accessibilityNodes(of: card())
        #expect(nodes.count == 4, "\(nodes.map { $0.label ?? "" })")
        #expect(nodes[0].label == "\(Self.allRight) of \(Self.total)")
        #expect(nodes[0].traits.contains(.header))
        #expect(nodes[1].label == QuizSample.passMessage)
        #expect(nodes[2].label == QuizSample.nextTitle)
        #expect(nodes[3].label == QuizSample.tryAgain)
        #expect(nodes[2...].allSatisfy { $0.traits.contains(.button) })
        #expect(!nodes[1].traits.contains(.button), "positive control: the message is not a button")
    }

    // The two titles arrive finished (a lesson title is already resolved): they are drawn and spoken as given, never
    // read as markdown or as a catalog key a second time.
    @Test func theTwoTitlesAreShownLiterallyEvenWithMarkdownLikeCharacters() throws {
        let next = "Next: *x* and [a](b)"
        let again = "_Again_ `now`"
        let literal = ResultCard(
            score: Self.twoShort, total: Self.total, message: QuizSample.lowScoreMessage, nextTitle: next,
            tryAgainTitle: again,
            onNext: {}, onTryAgain: {}
        )
        let nodes = accessibilityNodes(of: literal)
        #expect(nodes.count == 4, "\(nodes.map { $0.label ?? "" })")
        #expect(try #require(nodes[2].label) == next)
        #expect(try #require(nodes[3].label) == again)
    }

    // Both numbers are inputs: nothing in the view says "3".
    // The score has its own key, with a default value, so a failed lookup still speaks the words and not the key.
    @Test func theScoreHasItsOwnKeyWithADefaultValue() throws {
        let catalog = try CatalogReader.strings(at: CatalogReader.usoolUI)
        #expect(CatalogReader.value(for: "ResultCard.score", in: catalog) == "%1$lld of %2$lld")
        let empty = Bundle(for: BundleToken.self)
        let locale = SnapshotSettings.locale
        let spoken = ResultCard.scoreText(Self.oneShort, of: Self.total, locale: locale, bundle: empty)
        #expect(!spoken.contains("ResultCard"))
        #expect(
            ResultCard.scoreText(Self.oneShort, of: Self.total, locale: locale, bundle: empty)
                == ResultCard.scoreText(Self.oneShort, of: Self.total, locale: locale)
        )
        #expect(
            ResultCard.scoreText(Self.oneShort, of: Self.total, locale: locale)
                == "\(Self.oneShort) of \(Self.total)"
        )
    }

    @Test func theScoreSaysBothNumbersItIsGiven() throws {
        for (score, total) in [
            (0, Self.total), (Self.oneShort, Self.total), (Self.twoShort, Self.total + 2),
            (Self.total * 4, Self.total * 4),
        ] {
            let node = try #require(accessibilityNodes(of: card(score: score, total: total)).first)
            #expect(node.label == "\(score) of \(total)")
        }
    }

    // No guilt, no streak loss, no "you missed" (CLAUDE.md rule 6): the samples shown, and the check itself.
    private static let guiltWords = ["missed", "streak", "lost", "fail", "wrong", "disappoint", "behind", "penalty"]

    private func hasGuilt(_ text: String) -> Bool {
        let lower = text.lowercased()
        return Self.guiltWords.contains { lower.contains($0) }
    }

    @Test func theSampleMessagesAndButtonsCarryNoGuiltWording() {
        for text in [QuizSample.passMessage, QuizSample.lowScoreMessage, QuizSample.nextTitle, QuizSample.tryAgain] {
            #expect(!hasGuilt(text), "\"\(text)\"")
            #expect(!text.contains("\u{2014}"), "no em dash: \"\(text)\"")
        }
        // Positive control: the check does catch guilt wording.
        #expect(hasGuilt("You missed two"))
        #expect(hasGuilt("Your streak is lost"))
    }

    // Design, read from what is drawn

    private func has(_ pixels: PixelProbe, _ colour: Color) -> Bool {
        let rect = CGRect(x: 0, y: 0, width: pixels.pointSize.width, height: pixels.pointSize.height)
        return pixels.nearest(to: .init(colour), in: rect).distance(to: .init(colour)) <= 2
    }

    @Test func theSealIsGreenLinesAroundAGoldCentreAndNothingIsRedOrange() throws {
        let drawn = try #require(PixelProbe(page(card())))
        #expect(has(drawn, UsoolColor.Brand.green))
        #expect(has(drawn, UsoolColor.Brand.gold))
        #expect(has(drawn, UsoolColor.Green.s700), "the primary button")
        #expect(!has(drawn, UsoolColor.Feedback.wrongBorder))
        #expect(!has(drawn, UsoolColor.Feedback.wrongFill))
    }

    @Test func theSealIsCentredAboveTheScore() throws {
        let drawn = try #require(PixelProbe(page(card())))
        let green = PixelProbe.RGB(UsoolColor.Brand.green)
        let columns = (0..<drawn.pixels.width).filter { column in
            (0..<(drawn.pixels.height / 4)).contains { drawn.color(column: column, row: $0).distance(to: green) <= 8 }
        }
        let left = try #require(columns.min()), right = try #require(columns.max())
        let middle = Double(left + right) / 2 / Double(drawn.scale)
        #expect(abs(middle - drawn.pointSize.width / 2) < 2, "seal centre \(middle) of \(drawn.pointSize.width)")
    }

    @Test func textMeetsContrast() {
        #expect(Contrast.ratio(UsoolColor.Text.secondary, UsoolColor.Surface.canvas) >= 4.5)
        #expect(Contrast.ratio(UsoolColor.Text.primary, UsoolColor.Surface.canvas) >= 4.5)
        #expect(Contrast.ratio(UsoolColor.Text.onDark, UsoolColor.Green.s700) >= 4.5)
        #expect(Contrast.ratio(UsoolColor.Green.s700, UsoolColor.Surface.canvas) >= 4.5)
    }

    // Size: the primary button is 56 pt and the link 44 pt at every size, measured on the buttons INSIDE the hosted
    // card (the frames the card gives them), not on standalone ones, so a height the card forces on them is seen.
    @Test(arguments: [SnapshotTextSize.standard, .ax3, .ax5])
    func theCardsTwoTargetsAreAtLeast56And44PointsTall(size: SnapshotTextSize) throws {
        let nodes = accessibilityNodes(of: page(card()), textSize: size)
        #expect(nodes.count == 4, "\(size): \(nodes.map { $0.label ?? "" })")
        let next = try #require(nodes.first { $0.label == QuizSample.nextTitle })
        let again = try #require(nodes.first { $0.label == QuizSample.tryAgain })
        #expect(next.frame.height >= 56, "next at \(size): \(next.frame)")
        #expect(again.frame.height >= 44, "try again at \(size): \(again.frame)")
        // A height forced on a button from outside (`.frame(height: 40)`) leaves its drawn pill at its own 56 or 44 and
        // squeezes the layout instead, so the two targets overlap the space the card keeps between them: the gap
        // between the two targets is the card's own spacing.
        let gap = again.frame.minY - next.frame.maxY
        #expect(gap >= UsoolSpace.scale[8] - 0.5, "the targets overlap at \(size): gap \(gap)")
        // Positive control: the same reading sees a target that is not tall enough.
        let small = accessibilityNodes(
            of: Button(action: {}, label: { Color.clear.frame(width: 20, height: 20) }).accessibilityLabel("small"),
            textSize: size
        )
        #expect(try #require(small.first).frame.height < 44, "\(small.map(\.frame))")
        // The card holds the two of them and the seal, the score and the message above (taller than their sum).
        let whole = fittedSize(of: page(card()), width: 375, textSize: size)
        #expect(whole.height > next.frame.height + again.frame.height + ResultCard.sealSize, "\(size): \(whole)")
    }

    @Test(arguments: [SnapshotTextSize.standard, .ax3, .ax5])
    func theCardFillsTheWidth(size: SnapshotTextSize) {
        #expect(fittedSize(of: page(card()), width: 375, textSize: size).width == 375, "\(size)")
    }

    @Test func theFramesSealAndMessageWidthAreNamedMetrics() {
        #expect(ResultCard.sealSize == 72)
        #expect(ResultCard.messageMaxWidth == 300)
    }

    // The seal is drawn 72 wide on the frame's 24 grid: the turned square's corners reach 10.75 units from the
    // centre (7 + half the 1.2 line, times the root of two), so the green ink is 21.5 of 24 units across.
    @Test func theSealIsDrawnAtTheFramesSeventyTwoPoints() throws {
        let drawn = try #require(PixelProbe(page(card())))
        let green = PixelProbe.RGB(UsoolColor.Brand.green)
        let top = drawn.pixels.height / 4
        let columns = (0..<drawn.pixels.width).filter { column in
            (0..<top).contains { drawn.color(column: column, row: $0).distance(to: green) <= 24 }
        }
        let left = try #require(columns.min()), right = try #require(columns.max())
        let width = Double(right - left + 1) / Double(drawn.scale)
        let expected = ResultCard.sealSize * (2 * (7 + 0.6) * 2.0.squareRoot()) / 24
        #expect(abs(width - expected) < 1.5, "seal ink \(width) pt, expected \(expected)")
    }

    // The message is as wide as the frame's 300 pt at most, and wraps there when more room is on offer.
    @Test func theMessageIsNoWiderThan300PointsEvenWhenMoreRoomIsOffered() {
        let wide = ResultCard.messageMaxWidth + 100
        let capped = fittedSize(of: ResultMessage(text: QuizSample.passMessage), width: wide)
        #expect(capped.width <= ResultCard.messageMaxWidth, "\(capped)")
        let free = fittedSize(
            of: UsoolText(verbatim: QuizSample.passMessage, style: .body, alignment: .center), width: wide
        )
        // Positive control: without the cap the same text takes the room it is given.
        #expect(free.width > ResultCard.messageMaxWidth, "\(free)")
        // On a narrow screen the message takes what is there.
        #expect(fittedSize(of: ResultMessage(text: QuizSample.passMessage), width: 200).width <= 200)
    }

    // The message at AX5 on the narrowest phone: no word breaks (a piece breaks at a space or a hyphen).
    private func breaksAPiece(_ text: String, width: CGFloat) -> Bool {
        WordFit.breaksAPiece(text, width: width, alignment: .center) {
            UsoolText(verbatim: $0, style: .body, alignment: .center)
        }
    }

    @Test func noWordOfTheMessagesBreaksAtAX5On375() {
        let line = min(375 - 2 * UsoolSpace.scale[11], ResultCard.messageMaxWidth)
        for text in [QuizSample.passMessage, QuizSample.lowScoreMessage, QuizSample.longestPassMessage] {
            #expect(!breaksAPiece(text, width: line), "\"\(text)\"")
        }
        // Positive control: a word with no break in it that is too long for the line does break.
        #expect(breaksAPiece(String(repeating: "W", count: 40), width: line))
    }
}

/// A class whose bundle is the test bundle, which holds no `ResultCard.*` keys.
private final class BundleToken {}
