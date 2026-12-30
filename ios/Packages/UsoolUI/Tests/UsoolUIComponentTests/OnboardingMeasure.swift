import SwiftUI
import UsoolDesign
@testable import UsoolUI

/// Measures what a screen of words needs, to prove that no word is broken in the middle and that nothing is cut off.
/// A word is never broken while it fits on one line, so the widest word of a text, measured at its natural width in
/// the style and weight it is drawn in, must fit the width the text is given.
@MainActor
enum OnboardingMeasure {
    /// The words of a text, as they wrap (split at spaces). Punctuation stays with its word.
    static func words(_ text: String) -> [String] {
        text.split(whereSeparator: { $0 == " " || $0 == "\n" }).map(String.init)
    }

    /// The natural width of one word at a text size.
    static func width(
        of word: String, style: UsoolFont.Style, weight: UsoolFonts.SansWeight?, textSize: SnapshotTextSize
    ) -> CGFloat {
        fittedSize(
            of: UsoolText(verbatim: word, style: style, weight: weight), width: 4000, textSize: textSize
        ).width
    }

    /// The widest word among the texts, with the word itself for the failure message.
    static func widest(
        of texts: [String], style: UsoolFont.Style, weight: UsoolFonts.SansWeight?, textSize: SnapshotTextSize
    ) -> (word: String, width: CGFloat) {
        var best: (word: String, width: CGFloat) = ("", 0)
        for word in texts.flatMap(words) {
            let measured = width(of: word, style: style, weight: weight, textSize: textSize)
            if measured > best.width { best = (word, measured) }
        }
        return best
    }
}
