import SwiftUI
import UIKit
import UsoolDesign

/// Reads what a view actually draws: renders it with `SnapshotRenderer` and gives back pixels in points.
/// Tests use this to check colours, silhouettes and edges instead of restating the constants a view also reads.
@MainActor
struct RenderedPixels {
    struct Colour: Equatable {
        let red: Int, green: Int, blue: Int

        init(red: Int, green: Int, blue: Int) {
            (self.red, self.green, self.blue) = (red, green, blue)
        }

        /// The colour as the renderer stores it (sRGB, 8 bits a channel).
        init(_ color: Color) {
            var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
            UIColor(color).getRed(&red, green: &green, blue: &blue, alpha: &alpha)
            self.init(
                red: Int((red * 255).rounded()), green: Int((green * 255).rounded()),
                blue: Int((blue * 255).rounded())
            )
        }

        func distance(to other: Colour) -> Int {
            max(abs(red - other.red), abs(green - other.green), abs(blue - other.blue))
        }

        /// WCAG 2.2 contrast ratio between two drawn colours.
        func contrast(with other: Colour) -> Double {
            func luminance(_ colour: Colour) -> Double {
                func channel(_ value: Int) -> Double {
                    let unit = Double(value) / 255
                    return unit <= 0.03928 ? unit / 12.92 : pow((unit + 0.055) / 1.055, 2.4)
                }
                return 0.2126 * channel(colour.red) + 0.7152 * channel(colour.green) + 0.0722 * channel(colour.blue)
            }
            let lighter = max(luminance(self), luminance(other)), darker = min(luminance(self), luminance(other))
            return (lighter + 0.05) / (darker + 0.05)
        }

        /// This colour drawn at `opacity` over `background`.
        func blended(opacity: Double, over background: Colour) -> Colour {
            func mix(_ top: Int, _ bottom: Int) -> Int {
                Int((Double(top) * opacity + Double(bottom) * (1 - opacity)).rounded())
            }
            return Colour(
                red: mix(red, background.red), green: mix(green, background.green), blue: mix(blue, background.blue)
            )
        }
    }

    let pixels: SnapshotPixels
    let scale: Int = Int(SnapshotSettings.scale)

    init?(
        of view: some View, device: SnapshotDevice = .iPhone17, textSize: SnapshotTextSize = .standard,
        background: Color = UsoolColor.Surface.canvas
    ) {
        guard
            let png = SnapshotRenderer.render(view, device: device, textSize: textSize, background: background),
            let pixels = SnapshotPixels(pngData: png)
        else { return nil }
        self.pixels = pixels
    }

    var widthInPoints: CGFloat { CGFloat(pixels.width) / CGFloat(scale) }
    var heightInPoints: CGFloat { CGFloat(pixels.height) / CGFloat(scale) }

    /// The colour of the device pixel at (`column`, `row`).
    func colour(column: Int, row: Int) -> Colour {
        let index = (row * pixels.width + column) * 4
        return Colour(
            red: Int(pixels.bytes[index]), green: Int(pixels.bytes[index + 1]), blue: Int(pixels.bytes[index + 2])
        )
    }

    /// The colour at a point, taken from the middle of the device pixel.
    func colour(left: CGFloat, top: CGFloat) -> Colour {
        colour(column: Int(left * CGFloat(scale)), row: Int(top * CGFloat(scale)))
    }

    func isInk(column: Int, row: Int, against background: Colour, threshold: Int = 8) -> Bool {
        colour(column: column, row: row).distance(to: background) > threshold
    }

    /// The drawn colour inside `rect` (in points) that is nearest `target`. Text is anti-aliased, so a glyph's solid
    /// core is found as the pixel closest to the colour it was drawn in.
    func nearest(to target: Colour, in rect: CGRect) -> Colour {
        var best = colour(left: rect.minX, top: rect.minY)
        for row in Int(rect.minY * CGFloat(scale))..<Int(rect.maxY * CGFloat(scale)) {
            for column in Int(rect.minX * CGFloat(scale))..<Int(rect.maxX * CGFloat(scale)) {
                let candidate = colour(column: column, row: row)
                if candidate.distance(to: target) < best.distance(to: target) { best = candidate }
            }
        }
        return best
    }

    /// For each row, the first column that differs from `background` (nil for a blank row).
    func firstInkColumns(against background: Colour, threshold: Int = 8) -> [Int?] {
        (0..<pixels.height).map { row in
            (0..<pixels.width).first { isInk(column: $0, row: row, against: background, threshold: threshold) }
        }
    }

    /// Runs of rows that hold ink, as ranges of rows, top to bottom.
    func inkBands(against background: Colour, threshold: Int = 8) -> [Range<Int>] {
        var bands: [Range<Int>] = []
        var start: Int?
        for (row, column) in firstInkColumns(against: background, threshold: threshold).enumerated() {
            if column != nil, start == nil { start = row }
            if column == nil, let begin = start {
                bands.append(begin..<row)
                start = nil
            }
        }
        if let begin = start { bands.append(begin..<pixels.height) }
        return bands
    }

    /// How many pixels in the four corner squares (`cornerSize` points a side) are covered in one picture and bare in
    /// the other, against black. Two shapes with the same corners differ by a few anti-aliased pixels at most.
    func cornerDifference(from other: RenderedPixels, cornerSize: CGFloat) -> Int {
        let black = Colour(red: 0, green: 0, blue: 0)
        let side = Int(cornerSize * CGFloat(scale))
        guard pixels.width == other.pixels.width, pixels.height == other.pixels.height else { return Int.max }
        var differing = 0
        for rowStart in [0, pixels.height - side] {
            for columnStart in [0, pixels.width - side] {
                for row in rowStart..<(rowStart + side) {
                    for column in columnStart..<(columnStart + side)
                    where isInk(column: column, row: row, against: black)
                        != other.isInk(column: column, row: row, against: black) {
                        differing += 1
                    }
                }
            }
        }
        return differing
    }

    /// Share of pixels (0 to 1) that are not `background`, compared with another rendering of the same size.
    func differingShare(from other: RenderedPixels) -> Double {
        pixels.differingShare(from: other.pixels)
    }
}
