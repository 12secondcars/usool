import SwiftUI
import Testing
import UIKit
import UsoolDesign
@testable import UsoolUI

/// What `BorderedList` and the rows inside it draw, read from rendered pixels (the frames draw one bordered list with
/// hairlines between rows; a row has no chrome of its own).
@MainActor
@Suite("BorderedList")
struct BorderedListTests {
    private typealias Samples = PreviewSamples

    private static let scale = SnapshotSettings.scale
    private static let inset = BorderedListInset.wordsAndNames
    /// The list is drawn 20 pt from the left and the top of the picture.
    private static let origin: CGFloat = 20

    private struct Pixels {
        let width: Int
        let height: Int
        private let bytes: [UInt8]

        init?(_ png: Data?) {
            guard let png, let image = UIImage(data: png)?.cgImage else { return nil }
            width = image.width
            height = image.height
            var bytes = [UInt8](repeating: 0, count: width * height * 4)
            let drawn = bytes.withUnsafeMutableBytes { raw -> Bool in
                guard let context = CGContext(
                    data: raw.baseAddress, width: image.width, height: image.height, bitsPerComponent: 8,
                    bytesPerRow: image.width * 4, space: CGColorSpaceCreateDeviceRGB(),
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
                ) else { return false }
                context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
                return true
            }
            guard drawn else { return nil }
            self.bytes = bytes
        }

        /// The colour at a point in points (the picture is drawn at 3x).
        func color(left: CGFloat, top: CGFloat) -> [Int] {
            let column = min(max(Int(left * SnapshotSettings.scale), 0), width - 1)
            let row = min(max(Int(top * SnapshotSettings.scale), 0), height - 1)
            let start = (row * width + column) * 4
            return [Int(bytes[start]), Int(bytes[start + 1]), Int(bytes[start + 2])]
        }

        func has(_ color: Color, left: CGFloat, top: CGFloat) -> Bool {
            Self.matches(self.color(left: left, top: top), color)
        }

        static func matches(_ pixel: [Int], _ color: Color) -> Bool {
            var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
            UIColor(color).getRed(&red, green: &green, blue: &blue, alpha: &alpha)
            let wanted = [red, green, blue].map { Int(($0 * 255).rounded()) }
            return zip(pixel, wanted).allSatisfy { abs($0 - $1) <= 3 }
        }

        /// How many separate stretches of `color` there are going down the column at `left` points.
        func runs(of color: Color, column left: CGFloat, rows: ClosedRange<CGFloat>? = nil) -> Int {
            var runs = 0
            var inside = false
            for row in 0..<height where rows?.contains(CGFloat(row) / SnapshotSettings.scale) ?? true {
                let now = Self.matches(self.color(left: left, top: CGFloat(row) / SnapshotSettings.scale), color)
                if now && !inside { runs += 1 }
                inside = now
            }
            return runs
        }

        /// How many pixels of the column at `left` points are `color`, in points.
        func length(of color: Color, column left: CGFloat, rows: ClosedRange<CGFloat>? = nil) -> CGFloat {
            let count = (0..<height).filter { rows?.contains(CGFloat($0) / SnapshotSettings.scale) ?? true }.filter {
                Self.matches(self.color(left: left, top: CGFloat($0) / SnapshotSettings.scale), color)
            }.count
            return CGFloat(count) / SnapshotSettings.scale
        }
    }

    private func render(_ view: some View) throws -> Pixels {
        try #require(Pixels(SnapshotRenderer.render(view)))
    }

    private func emptyRow(_ height: CGFloat = 40) -> some View {
        Color.clear.frame(maxWidth: .infinity, minHeight: height, maxHeight: height)
    }

    private func word(_ sample: PreviewWord, isHighlighted: Bool = false) -> WordCard {
        WordCard(
            transliteration: sample.transliteration, english: sample.english, arabic: sample.arabic,
            definition: sample.definition, isHighlighted: isHighlighted
        )
    }

    private func name(_ sample: PreviewName) -> NameCard {
        NameCard(
            number: sample.number, transliteration: sample.transliteration, arabic: sample.arabic,
            english: sample.english, meaning: sample.meaning
        )
    }

    // MARK: One outer border, a divider between rows

    @Test("a list of three rows draws one outer border and two dividers, and no divider after the last")
    func oneBorderTwoDividers() throws {
        let pixels = try render(
            BorderedList(inset: Self.inset) {
                emptyRow()
                emptyRow()
                emptyRow()
            }.padding(Self.origin)
        )
        let inside = Self.origin + Self.inset + 10
        // Down a column inside the inset: the border at the top and at the bottom, a divider after each of the first
        // two rows and none after the third.
        #expect(pixels.runs(of: UsoolColor.Border.default, column: inside) == 2, "the top and the bottom of the border")
        #expect(pixels.runs(of: UsoolColor.Border.subtle, column: inside) == 2, "two dividers")
        // Along the outer edge there is the border and no divider (a divider stops at the inset).
        let edge = Self.origin + 0.5
        // (Away from the corners, where the curve blends the border into the canvas.)
        let straight = (Self.origin + 25)...(Self.origin + 97)
        #expect(pixels.runs(of: UsoolColor.Border.subtle, column: edge, rows: straight) == 0)
        #expect(pixels.length(of: UsoolColor.Border.default, column: edge, rows: straight) > 70)
        // The first divider sits after the first row, 40 pt below the list's top edge, as wide as the rows.
        let rule = Self.origin + 40 + 0.5
        #expect(pixels.has(UsoolColor.Border.subtle, left: Self.origin + Self.inset + 3, top: rule))
        #expect(!pixels.has(UsoolColor.Border.subtle, left: Self.origin + Self.inset - 3, top: rule))
        #expect(pixels.has(UsoolColor.Surface.card, left: Self.origin + Self.inset - 3, top: rule))
    }

    @Test("the list is white, with the standard card's radius, on the canvas")
    func surfaceAndRadius() throws {
        let pixels = try render(BorderedList(inset: Self.inset) { emptyRow() }.padding(Self.origin))
        #expect(pixels.has(UsoolColor.Surface.card, left: Self.origin + 30, top: Self.origin + 20))
        // The corner is rounded: the picture's own corner of the list is the canvas, the middle of the edge is not.
        #expect(pixels.has(UsoolColor.Surface.canvas, left: Self.origin + 0.5, top: Self.origin + 0.5))
        #expect(BorderedList<EmptyView>.cornerRadius == UsoolRadius.xl)
    }

    @Test("the inset is a parameter: 14 pt for words and Names, 16 pt for the Heart screen, each from its frame")
    func insetIsAParameter() throws {
        #expect(BorderedListInset.wordsAndNames == 14)
        #expect(BorderedListInset.heart == 16)
        for inset in [BorderedListInset.wordsAndNames, BorderedListInset.heart] {
            let pixels = try render(
                BorderedList(inset: inset) {
                    emptyRow()
                    emptyRow()
                }.padding(Self.origin)
            )
            let rule = Self.origin + 40 + 0.5
            #expect(pixels.has(UsoolColor.Border.subtle, left: Self.origin + inset + 3, top: rule), "inset \(inset)")
            #expect(pixels.has(UsoolColor.Surface.card, left: Self.origin + inset - 3, top: rule), "inset \(inset)")
        }
    }

    // MARK: Rows have no chrome of their own

    /// The band above the first line of text: 12 pt of the row's own padding, where chrome would show.
    private func bandIsCanvas(_ pixels: Pixels) -> Bool {
        let band = 10.0
        for row in 0..<Int(band * Self.scale) {
            for column in stride(from: 0, to: pixels.width, by: 3)
            where !pixels.has(
                UsoolColor.Surface.canvas, left: CGFloat(column) / Self.scale, top: CGFloat(row) / Self.scale
            ) {
                return false
            }
        }
        return true
    }

    @Test("a word row has no border, radius or fill of its own; the list does (positive control)")
    func wordRowHasNoChrome() throws {
        #expect(bandIsCanvas(try render(word(Samples.firstWord))))
        // Positive control: the same band of a list is not canvas, so the check would see chrome.
        #expect(!bandIsCanvas(try render(BorderedList(inset: Self.inset) { word(Samples.firstWord) })))
    }

    @Test("a Name row has no border, radius or fill of its own; the list does (positive control)")
    func nameRowHasNoChrome() throws {
        #expect(bandIsCanvas(try render(name(Samples.firstName))))
        #expect(!bandIsCanvas(try render(BorderedList(inset: Self.inset) { name(Samples.firstName) })))
    }

    @Test("a row is 12 pt taller than its content above and below, and has no side padding")
    func rowPadding() {
        #expect(WordCard.verticalPadding == UsoolSpace.scale[6])
        #expect(NameCard.verticalPadding == UsoolSpace.scale[6])
        #expect(WordCard.verticalPadding == 12)
        // The row is as wide as it is offered: the list's inset is the only padding at the sides.
        let size = LayoutMeasure.size(of: word(Samples.firstWord), width: 300)
        #expect(abs(size.width - 300) < 0.5)
    }

    // MARK: The highlight is on the row, inside the list

    @Test("a highlighted row is tinted across the list, with a 2 pt border, and a plain row is white")
    func highlightTintAndBorder() throws {
        let pixels = try render(
            BorderedList(inset: Self.inset) {
                word(Samples.secondWord)
                word(Samples.firstWord, isHighlighted: true)
                word(Samples.secondWord)
            }.padding(Self.origin)
        )
        let first = LayoutMeasure.size(of: word(Samples.secondWord), width: 362 - 2 * Self.inset).height
        let second = LayoutMeasure.size(of: word(Samples.firstWord), width: 362 - 2 * Self.inset).height
        let middle = Self.origin + first + UsoolDivider.thickness + second / 2
        let plainMiddle = Self.origin + first / 2
        // The border is on the list's edge, 2 pt wide, and the tint runs from edge to edge (over the inset).
        #expect(pixels.has(UsoolColor.Green.s700, left: Self.origin + 0.5, top: middle))
        #expect(pixels.has(UsoolColor.Green.s700, left: Self.origin + 1.5, top: middle))
        #expect(pixels.has(UsoolColor.Surface.greenTint, left: Self.origin + 2.5, top: middle))
        #expect(pixels.has(UsoolColor.Surface.greenTint, left: Self.origin + Self.inset / 2, top: middle))
        // A plain row has the list's 1 pt border and the white surface.
        #expect(pixels.has(UsoolColor.Border.default, left: Self.origin + 0.5, top: plainMiddle))
        #expect(pixels.has(UsoolColor.Surface.card, left: Self.origin + 1.5, top: plainMiddle))
        #expect(pixels.has(UsoolColor.Surface.card, left: Self.origin + Self.inset / 2, top: plainMiddle))
        // It stops at the list: nothing green outside it, and its height is the row's.
        #expect(pixels.has(UsoolColor.Surface.canvas, left: Self.origin - 1.5, top: middle))
        let green = pixels.length(of: UsoolColor.Green.s700, column: Self.origin + 1.5)
        #expect(abs(green - second) < 2, "\(green) pt of border for a row \(second) pt tall")
    }

    @Test("the highlighted row's border is clipped to the list's rounded corner where the row is first")
    func highlightIsClippedToTheList() throws {
        let pixels = try render(
            BorderedList(inset: Self.inset) {
                word(Samples.firstWord, isHighlighted: true)
                word(Samples.secondWord)
            }.padding(Self.origin)
        )
        // The row's own corner would be square: the list's corner outside its curve stays the canvas.
        #expect(pixels.has(UsoolColor.Surface.canvas, left: Self.origin + 0.5, top: Self.origin + 0.5))
        #expect(pixels.has(UsoolColor.Surface.canvas, left: Self.origin + 1.5, top: Self.origin + 1.5))
        // The top edge, away from the corner, is the 2 pt border.
        #expect(pixels.has(UsoolColor.Green.s700, left: Self.origin + 60, top: Self.origin + 0.5))
        #expect(pixels.has(UsoolColor.Green.s700, left: Self.origin + 60, top: Self.origin + 1.5))
        #expect(pixels.has(UsoolColor.Surface.greenTint, left: Self.origin + 60, top: Self.origin + 2.5))
    }

    @Test("a highlighted row outside a list draws no border past its own width (the inset is the list's)")
    func highlightOutsideAList() throws {
        let pixels = try render(word(Samples.firstWord, isHighlighted: true).padding(Self.origin))
        let middle = Self.origin + 30
        #expect(pixels.has(UsoolColor.Surface.canvas, left: Self.origin - 1.5, top: middle))
        #expect(pixels.has(UsoolColor.Green.s700, left: Self.origin + 0.5, top: middle))
    }
}
