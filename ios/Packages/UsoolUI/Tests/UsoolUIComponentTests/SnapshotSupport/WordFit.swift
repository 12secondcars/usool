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

    /// The widest word in `text` (words are split at spaces; a hyphen or slash does not count as a break here).
    static func widestWord(
        in text: String, style: UsoolFont.Style, weight: UsoolFonts.SansWeight? = nil, textSize: SnapshotTextSize
    ) -> (word: String, width: CGFloat) {
        text.split(separator: " ")
            .map { (word: String($0), width: width(of: String($0), style: style, weight: weight, textSize: textSize)) }
            .max { $0.width < $1.width } ?? ("", 0)
    }
}
