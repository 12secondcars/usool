import SwiftUI
import UIKit
import UsoolDesign

/// A rendered view whose pixels can be read back, so a test checks what is drawn, not a constant.
@MainActor
struct PixelProbe {
    struct RGB: Equatable, CustomStringConvertible {
        let red: Int, green: Int, blue: Int
        var description: String { "rgb(\(red), \(green), \(blue))" }

        init(red: Int, green: Int, blue: Int) {
            (self.red, self.green, self.blue) = (red, green, blue)
        }

        init(_ color: Color) {
            var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
            UIColor(color).getRed(&red, green: &green, blue: &blue, alpha: &alpha)
            self.init(
                red: Int((red * 255).rounded()), green: Int((green * 255).rounded()), blue: Int((blue * 255).rounded())
            )
        }

        /// This colour at `opacity` over `canvas`, rounded per channel.
        func blended(_ opacity: Double, over canvas: RGB) -> RGB {
            func mix(_ top: Int, _ below: Int) -> Int {
                Int((Double(top) * opacity + Double(below) * (1 - opacity)).rounded())
            }
            return RGB(red: mix(red, canvas.red), green: mix(green, canvas.green), blue: mix(blue, canvas.blue))
        }

        /// The largest difference in any channel.
        func distance(to other: RGB) -> Int {
            max(abs(red - other.red), abs(green - other.green), abs(blue - other.blue))
        }

        /// WCAG 2.2 contrast ratio between two drawn colours.
        func contrast(with other: RGB) -> Double {
            func luminance(_ colour: RGB) -> Double {
                func channel(_ value: Int) -> Double {
                    let unit = Double(value) / 255
                    return unit <= 0.03928 ? unit / 12.92 : pow((unit + 0.055) / 1.055, 2.4)
                }
                return 0.2126 * channel(colour.red) + 0.7152 * channel(colour.green) + 0.0722 * channel(colour.blue)
            }
            let lighter = max(luminance(self), luminance(other)), darker = min(luminance(self), luminance(other))
            return (lighter + 0.05) / (darker + 0.05)
        }

        func isClose(to other: RGB, tolerance: Int = 1) -> Bool {
            abs(red - other.red) <= tolerance && abs(green - other.green) <= tolerance
                && abs(blue - other.blue) <= tolerance
        }
    }

    let pixels: SnapshotPixels
    let scale: CGFloat

    init(pixels: SnapshotPixels) {
        (self.pixels, self.scale) = (pixels, SnapshotSettings.scale)
    }

    init?(
        _ view: some View,
        device: SnapshotDevice = .iPhone17,
        textSize: SnapshotTextSize = .standard,
        background: Color = UsoolColor.Surface.canvas
    ) {
        guard
            let png = SnapshotRenderer.render(view, device: device, textSize: textSize, background: background),
            let pixels = SnapshotPixels(pngData: png)
        else { return nil }
        self.pixels = pixels
        self.scale = SnapshotSettings.scale
    }

    var pointSize: CGSize { CGSize(width: CGFloat(pixels.width) / scale, height: CGFloat(pixels.height) / scale) }

    /// The colour of the device pixel at (`column`, `row`).
    func color(column: Int, row: Int) -> RGB {
        let index = (row * pixels.width + column) * 4
        return RGB(
            red: Int(pixels.bytes[index]), green: Int(pixels.bytes[index + 1]), blue: Int(pixels.bytes[index + 2])
        )
    }

    /// The pixel at a point (in points, origin top left).
    func color(x pointX: CGFloat, y pointY: CGFloat) -> RGB {
        color(
            column: min(max(Int(pointX * scale), 0), pixels.width - 1),
            row: min(max(Int(pointY * scale), 0), pixels.height - 1)
        )
    }

    /// Every pixel (as its centre point, in points) whose colour is within `tolerance` of `target`.
    func points(near target: RGB, tolerance: Int = 24) -> [CGPoint] {
        var found: [CGPoint] = []
        for row in 0..<pixels.height {
            for column in 0..<pixels.width {
                guard color(column: column, row: row).isClose(to: target, tolerance: tolerance) else { continue }
                found.append(CGPoint(x: (CGFloat(column) + 0.5) / scale, y: (CGFloat(row) + 0.5) / scale))
            }
        }
        return found
    }

    // MARK: Reading the picture

    func isInk(column: Int, row: Int, against background: RGB, threshold: Int = 8) -> Bool {
        color(column: column, row: row).distance(to: background) > threshold
    }

    /// The drawn colour inside `rect` (in points) that is nearest `target`. Text is anti-aliased, so a glyph's solid
    /// core is found as the pixel closest to the colour it was drawn in.
    func nearest(to target: RGB, in rect: CGRect) -> RGB {
        var best = color(x: rect.minX, y: rect.minY)
        for row in Int(rect.minY * scale)..<Int(rect.maxY * scale) {
            for column in Int(rect.minX * scale)..<Int(rect.maxX * scale) {
                let candidate = color(column: column, row: row)
                if candidate.distance(to: target) < best.distance(to: target) { best = candidate }
            }
        }
        return best
    }

    /// For each row, the first column that differs from `background` (nil for a blank row).
    func firstInkColumns(against background: RGB, threshold: Int = 8) -> [Int?] {
        (0..<pixels.height).map { row in
            (0..<pixels.width).first { isInk(column: $0, row: row, against: background, threshold: threshold) }
        }
    }

    /// Runs of rows that hold ink, as ranges of rows, top to bottom.
    func inkBands(against background: RGB, threshold: Int = 8) -> [Range<Int>] {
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
    func cornerDifference(from other: PixelProbe, cornerSize: CGFloat) -> Int {
        let black = RGB(red: 0, green: 0, blue: 0)
        let side = Int(cornerSize * scale)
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

    /// Share of pixels (0 to 1) that differ from another rendering of the same size.
    func differingShare(from other: PixelProbe) -> Double {
        pixels.differingShare(from: other.pixels)
    }
}

// MARK: Reading a rendered picture's colours

/// The reader `RenderedPixels` gets for the G2-43 and G2-48 tests: where a colour is drawn in a picture.
extension RenderedPixels {
    /// The smallest rectangle, in points, holding every pixel of `color` inside `region` (the whole picture when nil).
    func bounds(of color: Color, in region: CGRect? = nil) -> CGRect? {
        let scale = SnapshotSettings.scale
        let first = region.map { max(Int($0.minX * scale), 0) } ?? 0
        let last = region.map { min(Int($0.maxX * scale), width - 1) } ?? width - 1
        let top = region.map { max(Int($0.minY * scale), 0) } ?? 0
        let bottom = region.map { min(Int($0.maxY * scale), height - 1) } ?? height - 1
        var minX = Int.max, minY = Int.max, maxX = -1, maxY = -1
        guard first <= last, top <= bottom else { return nil }
        for row in top...bottom {
            for column in first...last
            where Self.matches(self.color(left: CGFloat(column) / scale, top: CGFloat(row) / scale), color) {
                minX = min(minX, column); maxX = max(maxX, column)
                minY = min(minY, row); maxY = max(maxY, row)
            }
        }
        guard maxX >= 0 else { return nil }
        return CGRect(
            x: CGFloat(minX) / scale, y: CGFloat(minY) / scale, width: CGFloat(maxX - minX + 1) / scale,
            height: CGFloat(maxY - minY + 1) / scale
        )
    }
}
