import SwiftUI
import UIKit
import UsoolDesign
@testable import UsoolUI

/// Measures the natural width of a word in a text style, drawn by the real `UsoolText`, so a test can prove that a
/// layout is wide enough for its longest word (no word has to break in the middle) at a given text size.
@MainActor
enum WordFit {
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

    /// The words of `text` that break in the middle when the rendered `view` is hosted at `width` and `textSize`
    /// (each word measured with `heightGrowth`). Empty means every word stays whole. Unlike a sum of widths beside
    /// the view, this reads the view as drawn: its real padding, side insets, wrapping and shape.
    static func wordsThatBreak(
        in text: String, width: CGFloat = SnapshotDevice.iPhoneSE.width, textSize: SnapshotTextSize = .ax5,
        @ViewBuilder view: (String) -> some View
    ) -> [String] {
        text.split(separator: " ").map(String.init).filter {
            heightGrowth(ofWord: $0, width: width, textSize: textSize, view: view) > 0.5
        }
    }

    /// The widest word in `text` (words are split at spaces; a hyphen or slash does not count as a break here).
    static func widestWord(
        in text: String, style: UsoolFont.Style, weight: UsoolFonts.SansWeight? = nil, textSize: SnapshotTextSize
    ) -> (word: String, width: CGFloat) {
        text.split(separator: " ")
            .map { (word: String($0), width: width(of: String($0), style: style, weight: weight, textSize: textSize)) }
            .max { $0.width < $1.width } ?? ("", 0)
    }
}
