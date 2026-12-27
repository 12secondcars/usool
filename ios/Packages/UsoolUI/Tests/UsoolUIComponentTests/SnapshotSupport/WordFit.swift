import SwiftUI
import UIKit
import UsoolDesign
@testable import UsoolUI

/// "No word breaks mid-word" helpers for the snapshot tests. `pieces` is the one rule for what a line may break
/// between (a space, or just after a hyphen); every helper below splits text with it.
///
/// Two ways to check a component:
/// - `breaksAPiece` draws each piece on a line of its own, measures the stack at a narrow width and at a width that
///   holds everything, and says whether the narrow stack is taller. It needs a view for one piece.
/// - `wordsThatBreak` and `heightGrowth` host the component's real view (padding, insets, wrapping) and report the
///   pieces that make it taller.
@MainActor
enum WordFit {
    /// A phrase breaks at a space or a hyphen; a piece is a word with its attached punctuation ("recommended." is
    /// one piece, "well-known" is two: "well-" and "known").
    static func pieces(_ text: String) -> [String] {
        text.split(separator: " ").flatMap { word -> [String] in
            var parts: [String] = []
            var current = ""
            for character in word {
                current.append(character)
                if character == "-" {
                    parts.append(current)
                    current = ""
                }
            }
            if !current.isEmpty { parts.append(current) }
            return parts
        }
    }

    private static let wide: CGFloat = 4000

    /// True when some piece of `text`, drawn by `piece` (the view the component draws a word with), is wider than
    /// `width` at `textSize`.
    static func breaksAPiece<Piece: View>(
        _ text: String, width: CGFloat, textSize: SnapshotTextSize = .ax5, alignment: HorizontalAlignment = .leading,
        piece: @escaping (String) -> Piece
    ) -> Bool {
        let list = pieces(text)
        func stack() -> some View {
            VStack(alignment: alignment, spacing: 0) {
                ForEach(Array(list.enumerated()), id: \.offset) { _, word in piece(word) }
            }
        }
        return fittedSize(of: stack(), width: width, textSize: textSize).height
            > fittedSize(of: stack(), width: wide, textSize: textSize).height + 0.5
    }

    /// The width in points a piece takes on one line, drawn by `piece`, at `textSize`.
    static func width<Piece: View>(
        of word: String, textSize: SnapshotTextSize = .ax5, piece: @escaping (String) -> Piece
    ) -> CGFloat {
        fittedSize(of: piece(word).fixedSize(), width: wide, textSize: textSize).width
    }

    /// The width in points of a piece drawn by the real `UsoolText` in `style` and `weight`, on one line.
    static func width(
        of word: String, style: UsoolFont.Style, weight: UsoolFonts.SansWeight? = nil, textSize: SnapshotTextSize
    ) -> CGFloat {
        UsoolFonts.register()
        let probe = UsoolText(verbatim: word, style: style, weight: weight)
            .fixedSize()
            .environment(\.dynamicTypeSize, textSize.dynamicType)
        let renderer = ImageRenderer(content: probe)
        renderer.scale = 1
        return renderer.uiImage?.size.width ?? .infinity
    }

    /// How much taller the rendered view is with `word` as its only text than with a one-letter word, hosted by
    /// UIKit at `width` and `textSize` (so it is the view as drawn, not a measurement beside it). Zero means the word
    /// stayed whole on one line; a word that had to break in the middle makes the view taller.
    static func heightGrowth(
        ofWord word: String, width: CGFloat = SnapshotDevice.iPhoneSE.width, textSize: SnapshotTextSize = .ax5,
        @ViewBuilder view: (String) -> some View
    ) -> CGFloat {
        let wide = HostedSize.size(of: view(word), width: width, textSize: textSize).height
        let narrow = HostedSize.size(of: view("x"), width: width, textSize: textSize).height
        return wide - narrow
    }

    /// The pieces of `text` (see `pieces`) that break in the middle when the rendered `view` is hosted at `width` and
    /// `textSize` (each measured with `heightGrowth`). Empty means every piece stays whole. Unlike a sum of widths
    /// beside the view, this reads the view as drawn: its real padding, side insets, wrapping and shape.
    static func wordsThatBreak(
        in text: String, width: CGFloat = SnapshotDevice.iPhoneSE.width, textSize: SnapshotTextSize = .ax5,
        @ViewBuilder view: (String) -> some View
    ) -> [String] {
        pieces(text).filter {
            heightGrowth(ofWord: $0, width: width, textSize: textSize, view: view) > 0.5
        }
    }

    /// The widest piece in `text` (see `pieces`: a line may break at a space or after a hyphen).
    static func widestWord(
        in text: String, style: UsoolFont.Style, weight: UsoolFonts.SansWeight? = nil, textSize: SnapshotTextSize
    ) -> (word: String, width: CGFloat) {
        pieces(text)
            .map { (word: $0, width: width(of: $0, style: style, weight: weight, textSize: textSize)) }
            .max { $0.width < $1.width } ?? ("", 0)
    }
}
