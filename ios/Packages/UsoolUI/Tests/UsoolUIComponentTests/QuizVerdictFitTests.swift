import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

/// Every check-in's "why" in the verdict card at the largest size on the narrowest phone (G2-55, G2-59).
@MainActor
@Suite("QuizVerdict fit")
struct QuizVerdictFitTests {
    private static let phone: CGFloat = 375
    private static let ax5 = SnapshotTextSize.ax5

    /// The word the first baseline broke on: it is the widest piece of any check-in's why.
    private static let recommended = "recommended."

    /// How a piece of a why is drawn: the card's own view, so the test cannot drift from it.
    private static func whyPiece(_ piece: String) -> some View { QuizVerdict.whyText(piece) }

    /// The page's margins and the card's own padding on both sides, as the verdict card lays its text at AX5:
    /// `Card` owns the narrow sides, so the width is read from `CardSides`.
    private static func textWidth(sides: CardSides) -> CGFloat {
        phone - 2 * UsoolSpace.scale[11]
            - 2 * sides.padding(for: .standard, isAccessibilitySize: true)
    }

    private static var verdictTextWidthAtAX5: CGFloat { textWidth(sides: .narrowAtAccessibilitySizes) }
    /// What the card gave its text before the narrow sides: 16 pt each side.
    private static var oldCardTextWidthAtAX5: CGFloat { textWidth(sides: .standard) }

    private func whyBreaksAPiece(_ text: String, width: CGFloat) -> Bool {
        WordFit.breaksAPiece(text, width: width, textSize: Self.ax5, piece: Self.whyPiece)
    }

    // Every check-in's why, in the verdict card's own view, at the width the card gives its text at AX5 on 375 pt: no
    // word breaks, so no full stop or comma is left alone on a line. A word counts with its attached punctuation.
    @Test func noWordOfAnyCheckinWhyBreaksInTheVerdictCardAtAX5On375() {
        #expect(QuizSample.whys.count == QuizSample.checkinCount * QuizSample.first.count)
        #expect(QuizSample.whys.contains(QuizSample.longestWhy.why))
        for why in QuizSample.whys {
            #expect(!whyBreaksAPiece(why, width: Self.verdictTextWidthAtAX5), "\"\(why)\"")
        }
        // Positive controls: a word with no break in it that is too long for the line does break.
        #expect(whyBreaksAPiece(String(repeating: "W", count: 40), width: Self.verdictTextWidthAtAX5))
    }

    // The word the first baseline broke on, "recommended." with its full stop, is 298.0 pt wide at AX5 (measured on
    // 17 Dec 2026). It breaks at the width the card gave its text then, 295 pt (375 less two page margins of 24 less
    // 32), by 3.0 pt, and fits the 311 pt it gets now by 13.0 pt. The margin is a tripwire as ADR 025's "fits by
    // 1.3 pt" is: a font, token or OS change that takes it under one point fails here.
    @Test func recommendedBreaksAtTheOldCardWidthAndFitsTheNewOneByItsRecordedMargin() {
        #expect(Self.oldCardTextWidthAtAX5 == 295)
        #expect(Self.verdictTextWidthAtAX5 == 311)
        #expect(whyBreaksAPiece(Self.recommended, width: Self.oldCardTextWidthAtAX5), "positive control")
        #expect(!whyBreaksAPiece(Self.recommended, width: Self.verdictTextWidthAtAX5))
        let width = WordFit.width(of: Self.recommended, textSize: Self.ax5, piece: Self.whyPiece)
        let margin = Self.verdictTextWidthAtAX5 - width
        #expect(margin >= 1, "\(Self.recommended) is \(width) pt of \(Self.verdictTextWidthAtAX5): margin \(margin)")
        let over = width - Self.oldCardTextWidthAtAX5
        #expect(over >= 1, "\(Self.recommended) is wider than the old width by \(over), at least 1 pt")
    }

    /// The distinct pieces of every why, widest rendered first; equal widths in string order, so the ranking is the
    /// same in every run (a `Set` has no order).
    private func piecesByRenderedWidth() -> [(piece: String, width: CGFloat)] {
        let distinct = Set(QuizSample.whys.flatMap(WordFit.pieces)).sorted()
        let measured = distinct.map {
            (piece: $0, width: WordFit.width(of: $0, textSize: Self.ax5, piece: Self.whyPiece))
        }
        return measured.sorted { $0.width != $1.width ? $0.width > $1.width : $0.piece < $1.piece }
    }

    // The same words in the real card: the widest pieces by rendered width sit on one line in `QuizVerdict`.
    @Test func theVerdictCardHoldsItsWidestWordsOnOneLineAtAX5On375() {
        let page = Self.phone - 2 * UsoolSpace.scale[11]
        let ranked = piecesByRenderedWidth()
        let widest = ranked.prefix(15).map(\.piece)
        #expect(widest.count == 15)
        #expect(widest.contains(Self.recommended), "the first baseline's word is among the widest: \(widest)")
        // The ranking is by width, not by characters: each is at least as wide as the next.
        #expect(zip(ranked, ranked.dropFirst()).allSatisfy { $0.width >= $1.width })
        let one = fittedSize(
            of: QuizVerdict(verdict: QuizSample.verdictWrong, why: "a"), width: page, textSize: Self.ax5
        )
        for piece in widest {
            let long = fittedSize(
                of: QuizVerdict(verdict: QuizSample.verdictWrong, why: piece), width: page, textSize: Self.ax5
            )
            #expect(long.height == one.height, "\"\(piece)\" \(long) against \(one)")
        }
        // Positive control: a piece too long for the line makes the card taller.
        let broken = fittedSize(
            of: QuizVerdict(verdict: QuizSample.verdictWrong, why: String(repeating: "W", count: 40)),
            width: page, textSize: Self.ax5
        )
        #expect(broken.height > one.height)
    }
}
