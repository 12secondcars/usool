import SwiftUI
import UIKit

/// A rendered picture, read pixel by pixel in points (the snapshot renderer draws at 3x). Layout tests use it to see
/// where things were really placed.
struct RenderedPixels {
    let width: Int
    let height: Int
    let bytes: [UInt8]

    /// A picture from raw RGBA8 bytes (the equivalence tests build synthetic ones).
    init(width: Int, height: Int, bytes: [UInt8]) {
        (self.width, self.height, self.bytes) = (width, height, bytes)
    }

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

    /// The smallest rectangle, in points, holding every pixel for which `test` is true (nil when there is none).
    func bounds(rows: ClosedRange<CGFloat>? = nil, where test: ([Int]) -> Bool) -> CGRect? {
        var minX = Int.max, minY = Int.max, maxX = -1, maxY = -1
        for row in 0..<height where rows?.contains(CGFloat(row) / SnapshotSettings.scale) ?? true {
            for column in 0..<width {
                let pixel = color(
                    left: CGFloat(column) / SnapshotSettings.scale, top: CGFloat(row) / SnapshotSettings.scale
                )
                if test(pixel) {
                    minX = min(minX, column); maxX = max(maxX, column)
                    minY = min(minY, row); maxY = max(maxY, row)
                }
            }
        }
        guard maxX >= 0 else { return nil }
        let scale = SnapshotSettings.scale
        return CGRect(
            x: CGFloat(minX) / scale, y: CGFloat(minY) / scale, width: CGFloat(maxX - minX + 1) / scale,
            height: CGFloat(maxY - minY + 1) / scale
        )
    }

    /// The rectangle, in points, of the solid areas of `color`: only rows with a run of it at least `minimumRun` points
    /// long count, so the blended edge of text of a similar colour is not mistaken for a filled shape.
    func solidBounds(of color: Color, minimumRun: CGFloat) -> CGRect? {
        let scale = SnapshotSettings.scale
        let needed = Int(minimumRun * scale)
        var minX = Int.max, minY = Int.max, maxX = -1, maxY = -1
        for row in 0..<height {
            var start = 0
            var length = 0
            for column in 0...width {
                let matches = column < width && Self.matches(
                    self.color(left: CGFloat(column) / scale, top: CGFloat(row) / scale), color
                )
                if matches {
                    if length == 0 { start = column }
                    length += 1
                } else {
                    if length >= needed {
                        minX = min(minX, start); maxX = max(maxX, start + length - 1)
                        minY = min(minY, row); maxY = max(maxY, row)
                    }
                    length = 0
                }
            }
        }
        guard maxX >= 0 else { return nil }
        return CGRect(
            x: CGFloat(minX) / scale, y: CGFloat(minY) / scale, width: CGFloat(maxX - minX + 1) / scale,
            height: CGFloat(maxY - minY + 1) / scale
        )
    }
}
