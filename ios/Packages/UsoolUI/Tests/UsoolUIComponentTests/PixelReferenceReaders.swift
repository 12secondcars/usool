import SwiftUI
import Testing
import UIKit
import UsoolDesign

// Reference copies and fixtures for the pixel fast-path equivalence tests.
//
// The pixel readers were rewritten to run on raw buffers (the snapshot suite spent about half its time in them).
// Every function below is checked against a verbatim copy of the readers as they were, kept in this file only, and
// must return exactly what the copy returns.

// MARK: Reference copies (the readers before the rewrite)

func referenceDifferingShare(_ left: SnapshotPixels, _ other: SnapshotPixels, channelTolerance: Int) -> Double {
    guard left.width == other.width, left.height == other.height else { return 1 }
    var differing = 0
    var index = 0
    while index < left.bytes.count {
        let isDifferent = (0..<4).contains { channel in
            abs(Int(left.bytes[index + channel]) - Int(other.bytes[index + channel])) > channelTolerance
        }
        if isDifferent { differing += 1 }
        index += 4
    }
    return Double(differing) / Double(left.width * left.height)
}

struct ReferencePixels {
    let width: Int
    let height: Int
    let bytes: [UInt8]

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

    func length(of color: Color, column left: CGFloat, rows: ClosedRange<CGFloat>? = nil) -> CGFloat {
        let count = (0..<height).filter { rows?.contains(CGFloat($0) / SnapshotSettings.scale) ?? true }.filter {
            Self.matches(self.color(left: left, top: CGFloat($0) / SnapshotSettings.scale), color)
        }.count
        return CGFloat(count) / SnapshotSettings.scale
    }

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

/// The probe's readers as they were, over the same pixels.
@MainActor
struct ReferenceProbe {
    let pixels: SnapshotPixels
    let scale: CGFloat = SnapshotSettings.scale

    func color(column: Int, row: Int) -> PixelProbe.RGB {
        let index = (row * pixels.width + column) * 4
        return .init(
            red: Int(pixels.bytes[index]), green: Int(pixels.bytes[index + 1]), blue: Int(pixels.bytes[index + 2])
        )
    }

    func points(near target: PixelProbe.RGB, tolerance: Int) -> [CGPoint] {
        var found: [CGPoint] = []
        for row in 0..<pixels.height {
            for column in 0..<pixels.width {
                guard color(column: column, row: row).isClose(to: target, tolerance: tolerance) else { continue }
                found.append(CGPoint(x: (CGFloat(column) + 0.5) / scale, y: (CGFloat(row) + 0.5) / scale))
            }
        }
        return found
    }

    func isInk(column: Int, row: Int, against background: PixelProbe.RGB, threshold: Int = 8) -> Bool {
        color(column: column, row: row).distance(to: background) > threshold
    }

    func nearest(to target: PixelProbe.RGB, in rect: CGRect) -> PixelProbe.RGB {
        var best = color(
            column: min(max(Int(rect.minX * scale), 0), pixels.width - 1),
            row: min(max(Int(rect.minY * scale), 0), pixels.height - 1)
        )
        for row in Int(rect.minY * scale)..<Int(rect.maxY * scale) {
            for column in Int(rect.minX * scale)..<Int(rect.maxX * scale) {
                let candidate = color(column: column, row: row)
                if candidate.distance(to: target) < best.distance(to: target) { best = candidate }
            }
        }
        return best
    }

    func firstInkColumns(against background: PixelProbe.RGB, threshold: Int) -> [Int?] {
        (0..<pixels.height).map { row in
            (0..<pixels.width).first { isInk(column: $0, row: row, against: background, threshold: threshold) }
        }
    }

    func cornerDifference(from other: ReferenceProbe, cornerSize: CGFloat) -> Int {
        let black = PixelProbe.RGB(red: 0, green: 0, blue: 0)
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
}

// MARK: Fixtures

/// Deterministic noise, so the same bytes come out on every run.
struct Noise {
    var state: UInt64
    mutating func next() -> UInt64 {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return state >> 33
    }
}

func pixelBytes(_ color: PixelProbe.RGB, alpha: UInt8 = 255) -> [UInt8] {
    [UInt8(color.red), UInt8(color.green), UInt8(color.blue), alpha]
}

/// A picture of horizontal bands in `palette`, with vertical stripes of the first colour, so every reader finds
/// runs, edges and colours that are near and just outside tolerance.
func bandedPicture(width: Int, height: Int, palette: [PixelProbe.RGB]) -> [UInt8] {
    var bytes: [UInt8] = []
    bytes.reserveCapacity(width * height * 4)
    for row in 0..<height {
        for column in 0..<width {
            var colour = palette[(row / 7) % palette.count]
            if column % 11 < 2 { colour = palette[0] }
            if (row + column) % 13 == 0 {
                colour = .init(red: min(colour.red + 3, 255), green: colour.green, blue: colour.blue)
            }
            if (row * 3 + column) % 17 == 0 {
                colour = .init(red: colour.red, green: max(colour.green - 4, 0), blue: colour.blue)
            }
            bytes += pixelBytes(colour)
        }
    }
    return bytes
}

func perturbed(_ bytes: [UInt8], by step: Int, every stride: Int, channels: [Int] = [0, 1, 2, 3]) -> [UInt8] {
    var copy = bytes
    var index = 0
    var flip = 1
    while index < copy.count {
        let channel = channels[(index / 4) % channels.count]
        let value = Int(copy[index + channel]) + flip * step
        copy[index + channel] = UInt8(min(max(value, 0), 255))
        flip = -flip
        index += 4 * stride
    }
    return copy
}

/// The top 400 rows of the committed baseline called `name`, decoded.
func baselineBytes(_ name: String) throws -> SnapshotPixels {
    let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        .appendingPathComponent("__Snapshots__", isDirectory: true)
    let found = try #require(
        FileManager.default.enumerator(at: folder, includingPropertiesForKeys: nil)?
            .compactMap { $0 as? URL }.first { $0.lastPathComponent == name }
    )
    let whole = try #require(SnapshotPixels(pngData: Data(contentsOf: found)))
    // The top of the picture is enough (the readers under test treat every row alike) and keeps the reference
    // copies, which are slow, to seconds.
    let rows = min(whole.height, 400)
    return SnapshotPixels(width: whole.width, height: rows, bytes: Array(whole.bytes.prefix(whole.width * rows * 4)))
}

let baselineNames = [
    "quranblock_hidden_ax3.png", "quranblock_seven_verses_default.png", "quranblock_four_verses_ax5.png",
]

let tokens: [(String, Color)] = [
    ("canvas", UsoolColor.Surface.canvas), ("card", UsoolColor.Surface.card),
    ("green700", UsoolColor.Green.s700), ("greenTint", UsoolColor.Surface.greenTint),
    ("borderSubtle", UsoolColor.Border.subtle), ("borderDefault", UsoolColor.Border.default),
]

/// The two colours the share tests paint their pictures with.
let shareTestPalette: [PixelProbe.RGB] = [
    .init(red: 250, green: 248, blue: 242), .init(red: 0, green: 122, blue: 0),
]
