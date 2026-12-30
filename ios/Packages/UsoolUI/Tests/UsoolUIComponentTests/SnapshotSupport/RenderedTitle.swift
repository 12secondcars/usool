import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

/// Reads a rendered card to see how its title was set, so a test checks what is drawn and not only the arithmetic of
/// `TitleMeasurement`. The title is the only text a card draws in `Text.primary` (black): the body is `Text.body`
/// (#222222), the badge is white and the tag and count are green or gold.
///
/// A title breaks no word when the lines drawn are the lines a word wrap gives. Reverting the stacked header at
/// accessibility sizes puts the title in a narrow column, a word no longer fits, and the drawn count goes above the
/// wrapped one.
@MainActor
enum RenderedTitle {
    /// How many lines of title ink the picture holds: a gap of more than two points between rows of ink starts a new
    /// line.
    static func drawnLines(_ probe: PixelProbe) -> Int {
        let target = PixelProbe.RGB(UsoolColor.Text.primary)
        let pixels = probe.pixels
        var lines = 0
        var previousInkRow: Int?
        for row in 0..<pixels.height {
            let hasInk = (0..<pixels.width).contains { column in
                let index = (row * pixels.width + column) * 4
                let colour = PixelProbe.RGB(
                    red: Int(pixels.bytes[index]), green: Int(pixels.bytes[index + 1]),
                    blue: Int(pixels.bytes[index + 2])
                )
                return colour.isClose(to: target, tolerance: 6)
            }
            guard hasInk else { continue }
            if previousInkRow == nil || CGFloat(row - previousInkRow!) > 2 * probe.scale { lines += 1 }
            previousInkRow = row
        }
        return lines
    }

    /// The lines a greedy word wrap gives a title of this kind in `width`, from the widths of the words as the
    /// component sets them.
    static func wrappedLines(of title: String, width: CGFloat, kind: TitleKind, at size: DynamicTypeSize) -> Int {
        var lines = 1
        var line = ""
        for word in title.split(separator: " ").map(String.init) {
            let candidate = line.isEmpty ? word : line + " " + word
            if TitleMeasurement.width(of: candidate, kind: kind, at: size) <= width {
                line = candidate
            } else {
                lines += 1
                line = word
            }
        }
        return lines
    }

    /// The width a title has inside a card in the tests (20 pt around the card, the card's padding on both sides).
    static func titleWidth(on device: SnapshotDevice) -> CGFloat {
        device.width - 40 - 2 * CardVariant.standard.padding
    }
}

extension ContentSteps {
    /// The real titles worth rendering from a set of steps: the longest by characters, and the one holding the widest
    /// word as the kind sets it at AX5 on the narrow phone.
    @MainActor static func extremes(of steps: [ContentStep], kind: TitleKind) throws -> [ContentStep] {
        let longest = try #require(steps.max { $0.title.count < $1.title.count })
        func widest(_ step: ContentStep) -> CGFloat {
            step.words.map { TitleMeasurement.width(of: $0, kind: kind, at: .accessibility5) }.max() ?? 0
        }
        let widestWord = try #require(steps.max { widest($0) < widest($1) })
        return longest.title == widestWord.title ? [longest] : [longest, widestWord]
    }
}
