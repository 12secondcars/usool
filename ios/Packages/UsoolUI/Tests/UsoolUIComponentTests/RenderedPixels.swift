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

    /// A colour as the three 0 to 255 channels a pixel is compared with.
    struct Channels {
        let red: Int, green: Int, blue: Int
    }

    /// The channels of `color`, worked out once for a whole scan, not once per pixel.
    static func channels(of color: Color) -> Channels {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        UIColor(color).getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return Channels(
            red: Int((red * 255).rounded()), green: Int((green * 255).rounded()), blue: Int((blue * 255).rounded())
        )
    }

    /// The channel difference at which a pixel still counts as `color`.
    static let colourTolerance = 3

    @inline(__always)
    private static func isNear(_ bytes: UnsafeBufferPointer<UInt8>, at start: Int, _ wanted: Channels) -> Bool {
        abs(Int(bytes[start]) - wanted.red) <= colourTolerance
            && abs(Int(bytes[start + 1]) - wanted.green) <= colourTolerance
            && abs(Int(bytes[start + 2]) - wanted.blue) <= colourTolerance
    }

    /// Where the pixel at a point (in points) starts in `bytes`.
    private func start(left: CGFloat, top: CGFloat) -> Int {
        let column = min(max(Int(left * SnapshotSettings.scale), 0), width - 1)
        let row = min(max(Int(top * SnapshotSettings.scale), 0), height - 1)
        return (row * width + column) * 4
    }

    /// For each device column, where it starts in a row, found the way a point lookup finds it (a column divided into
    /// points and scaled back can land one short, and a scan must read the same pixel a lookup does).
    private func columnOffsets() -> [Int] {
        let scale = SnapshotSettings.scale
        return (0..<width).map { min(max(Int(CGFloat($0) / scale * scale), 0), width - 1) * 4 }
    }

    /// For each device row, where its row starts in `bytes`, found the same way.
    private func rowOffsets() -> [Int] {
        let scale = SnapshotSettings.scale
        return (0..<height).map { min(max(Int(CGFloat($0) / scale * scale), 0), height - 1) * width * 4 }
    }

    /// The colour at a point in points (the picture is drawn at 3x).
    func color(left: CGFloat, top: CGFloat) -> [Int] {
        let channels = rgb(left: left, top: top)
        return [channels.red, channels.green, channels.blue]
    }

    /// The colour at a point in points, without building an array.
    func rgb(left: CGFloat, top: CGFloat) -> Channels {
        let start = start(left: left, top: top)
        return Channels(red: Int(bytes[start]), green: Int(bytes[start + 1]), blue: Int(bytes[start + 2]))
    }

    func has(_ color: Color, left: CGFloat, top: CGFloat) -> Bool {
        let wanted = Self.channels(of: color)
        let start = start(left: left, top: top)
        return bytes.withUnsafeBufferPointer { Self.isNear($0, at: start, wanted) }
    }

    static func matches(_ pixel: [Int], _ color: Color) -> Bool {
        let wanted = channels(of: color)
        return zip(pixel, [wanted.red, wanted.green, wanted.blue]).allSatisfy { abs($0 - $1) <= colourTolerance }
    }

    /// How many separate stretches of `color` there are going down the column at `left` points.
    func runs(of color: Color, column left: CGFloat, rows: ClosedRange<CGFloat>? = nil) -> Int {
        let wanted = Self.channels(of: color)
        let scale = SnapshotSettings.scale
        var runs = 0
        var inside = false
        bytes.withUnsafeBufferPointer { buffer in
            for row in 0..<height where rows?.contains(CGFloat(row) / scale) ?? true {
                let now = Self.isNear(buffer, at: start(left: left, top: CGFloat(row) / scale), wanted)
                if now && !inside { runs += 1 }
                inside = now
            }
        }
        return runs
    }

    /// How many pixels of the column at `left` points are `color`, in points.
    func length(of color: Color, column left: CGFloat, rows: ClosedRange<CGFloat>? = nil) -> CGFloat {
        let wanted = Self.channels(of: color)
        let scale = SnapshotSettings.scale
        var count = 0
        bytes.withUnsafeBufferPointer { buffer in
            for row in 0..<height where rows?.contains(CGFloat(row) / scale) ?? true
                && Self.isNear(buffer, at: start(left: left, top: CGFloat(row) / scale), wanted) {
                count += 1
            }
        }
        return CGFloat(count) / scale
    }

    /// The smallest rectangle, in points, holding every pixel for which `test` is true (nil when there is none).
    func bounds(rows: ClosedRange<CGFloat>? = nil, where test: ([Int]) -> Bool) -> CGRect? {
        let scale = SnapshotSettings.scale
        let columns = columnOffsets(), rowStarts = rowOffsets()
        var minX = Int.max, minY = Int.max, maxX = -1, maxY = -1
        for row in 0..<height where rows?.contains(CGFloat(row) / scale) ?? true {
            for column in 0..<width {
                let start = rowStarts[row] + columns[column]
                if test([Int(bytes[start]), Int(bytes[start + 1]), Int(bytes[start + 2])]) {
                    minX = min(minX, column); maxX = max(maxX, column)
                    minY = min(minY, row); maxY = max(maxY, row)
                }
            }
        }
        guard maxX >= 0 else { return nil }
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
        let wanted = Self.channels(of: color)
        let columns = columnOffsets(), rowStarts = rowOffsets()
        var minX = Int.max, minY = Int.max, maxX = -1, maxY = -1
        bytes.withUnsafeBufferPointer { buffer in
            for row in 0..<height {
                var start = 0
                var length = 0
                for column in 0...width {
                    let matches = column < width && Self.isNear(buffer, at: rowStarts[row] + columns[column], wanted)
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
        }
        guard maxX >= 0 else { return nil }
        return CGRect(
            x: CGFloat(minX) / scale, y: CGFloat(minY) / scale, width: CGFloat(maxX - minX + 1) / scale,
            height: CGFloat(maxY - minY + 1) / scale
        )
    }

    /// The smallest rectangle, in points, holding every pixel of `color` inside `region` (the whole picture when nil).
    func bounds(of color: Color, in region: CGRect? = nil) -> CGRect? {
        let scale = SnapshotSettings.scale
        let first = region.map { max(Int($0.minX * scale), 0) } ?? 0
        let last = region.map { min(Int($0.maxX * scale), width - 1) } ?? width - 1
        let top = region.map { max(Int($0.minY * scale), 0) } ?? 0
        let bottom = region.map { min(Int($0.maxY * scale), height - 1) } ?? height - 1
        guard first <= last, top <= bottom else { return nil }
        let wanted = Self.channels(of: color)
        let columns = columnOffsets(), rowStarts = rowOffsets()
        var minX = Int.max, minY = Int.max, maxX = -1, maxY = -1
        bytes.withUnsafeBufferPointer { buffer in
            for row in top...bottom {
                for column in first...last where Self.isNear(buffer, at: rowStarts[row] + columns[column], wanted) {
                    minX = min(minX, column); maxX = max(maxX, column)
                    minY = min(minY, row); maxY = max(maxY, row)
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
