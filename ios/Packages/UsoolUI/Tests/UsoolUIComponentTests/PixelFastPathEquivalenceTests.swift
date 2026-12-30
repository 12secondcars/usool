import SwiftUI
import Testing
import UIKit
import UsoolDesign

// The pixel readers were rewritten to run on raw buffers (the snapshot suite spent about half its time in them).
// Every function below is checked against a verbatim copy of the readers as they were, kept in this file only, and
// must return exactly what the copy returns.

// MARK: Reference copies (the readers before the rewrite)

private func referenceDifferingShare(_ left: SnapshotPixels, _ other: SnapshotPixels, channelTolerance: Int) -> Double {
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

private struct ReferencePixels {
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
private struct ReferenceProbe {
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
private struct Noise {
    var state: UInt64
    mutating func next() -> UInt64 {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return state >> 33
    }
}

private func pixelBytes(_ color: PixelProbe.RGB, alpha: UInt8 = 255) -> [UInt8] {
    [UInt8(color.red), UInt8(color.green), UInt8(color.blue), alpha]
}

/// A picture of horizontal bands in `palette`, with vertical stripes of the first colour, so every reader finds
/// runs, edges and colours that are near and just outside tolerance.
private func bandedPicture(width: Int, height: Int, palette: [PixelProbe.RGB]) -> [UInt8] {
    var bytes: [UInt8] = []
    bytes.reserveCapacity(width * height * 4)
    for row in 0..<height {
        for column in 0..<width {
            var colour = palette[(row / 7) % palette.count]
            if column % 11 < 2 { colour = palette[0] }
            if (row + column) % 13 == 0 { colour = .init(red: min(colour.red + 3, 255), green: colour.green, blue: colour.blue) }
            if (row * 3 + column) % 17 == 0 { colour = .init(red: colour.red, green: max(colour.green - 4, 0), blue: colour.blue) }
            bytes += pixelBytes(colour)
        }
    }
    return bytes
}

private func perturbed(_ bytes: [UInt8], by step: Int, every stride: Int, channels: [Int] = [0, 1, 2, 3]) -> [UInt8] {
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
private func baselineBytes(_ name: String) throws -> SnapshotPixels {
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

private let baselineNames = [
    "quranblock_hidden_ax3.png", "quranblock_seven_verses_default.png", "quranblock_four_verses_ax5.png",
]

private let tokens: [(String, Color)] = [
    ("canvas", UsoolColor.Surface.canvas), ("card", UsoolColor.Surface.card),
    ("green700", UsoolColor.Green.s700), ("greenTint", UsoolColor.Surface.greenTint),
    ("borderSubtle", UsoolColor.Border.subtle), ("borderDefault", UsoolColor.Border.default),
]

// MARK: differingShare

@Suite("Pixel fast paths match the readers they replaced")
struct SnapshotShareEquivalenceTests {
    private func expectSame(_ left: SnapshotPixels, _ right: SnapshotPixels, _ label: String) {
        for tolerance in [0, 1, 2, 3, 8] {
            let old = referenceDifferingShare(left, right, channelTolerance: tolerance)
            #expect(left.differingShare(from: right, channelTolerance: tolerance) == old, "\(label), tolerance \(tolerance)")
        }
        let old = referenceDifferingShare(left, right, channelTolerance: SnapshotSettings.channelTolerance)
        #expect(left.differingShare(from: right) == old, "\(label), default tolerance")
    }

    @Test func identicalImagesDoNotDiffer() {
        let bytes = bandedPicture(width: 61, height: 47, palette: [.init(red: 250, green: 248, blue: 242), .init(red: 0, green: 122, blue: 0)])
        let image = SnapshotPixels(width: 61, height: 47, bytes: bytes)
        expectSame(image, SnapshotPixels(width: 61, height: 47, bytes: bytes), "identical")
        #expect(image.differingShare(from: image) == 0)
    }

    @Test func stepsAroundTheChannelToleranceMatchTheOldResult() {
        let bytes = bandedPicture(width: 61, height: 47, palette: [.init(red: 250, green: 248, blue: 242), .init(red: 0, green: 122, blue: 0)])
        let image = SnapshotPixels(width: 61, height: 47, bytes: bytes)
        for step in [1, 2, 3, 4, 40] {
            for stride in [1, 3, 50] {
                for channels in [[0], [1], [2], [3], [0, 1, 2, 3]] {
                    let other = SnapshotPixels(
                        width: 61, height: 47, bytes: perturbed(bytes, by: step, every: stride, channels: channels)
                    )
                    expectSame(image, other, "step \(step) stride \(stride) channels \(channels)")
                    expectSame(other, image, "reversed, step \(step) stride \(stride) channels \(channels)")
                }
            }
        }
        // The tolerance edge itself: 2 is equal, 3 differs.
        let within = SnapshotPixels(width: 61, height: 47, bytes: perturbed(bytes, by: 2, every: 1))
        let beyond = SnapshotPixels(width: 61, height: 47, bytes: perturbed(bytes, by: 3, every: 1))
        #expect(image.differingShare(from: within) == 0)
        #expect(image.differingShare(from: beyond) > 0.9)
    }

    @Test func differentSizesDifferCompletely() {
        let one = SnapshotPixels(width: 4, height: 6, bytes: [UInt8](repeating: 9, count: 96))
        let two = SnapshotPixels(width: 6, height: 4, bytes: [UInt8](repeating: 9, count: 96))
        let three = SnapshotPixels(width: 4, height: 5, bytes: [UInt8](repeating: 9, count: 80))
        expectSame(one, two, "same pixel count, other shape")
        expectSame(one, three, "other height")
        #expect(one.differingShare(from: two) == 1)
    }

    @Test func aFullyDifferentImageDiffersCompletely() {
        let black = SnapshotPixels(width: 20, height: 20, bytes: [UInt8](repeating: 0, count: 1600))
        let white = SnapshotPixels(width: 20, height: 20, bytes: [UInt8](repeating: 255, count: 1600))
        expectSame(black, white, "black and white")
        #expect(black.differingShare(from: white) == 1)
    }

    @Test func noisyImagesMatchTheOldResult() {
        var noise = Noise(state: 7)
        let bytes = (0..<(120 * 90 * 4)).map { _ in UInt8(truncatingIfNeeded: noise.next()) }
        var other = bytes
        for index in 0..<other.count where noise.next() % 5 == 0 {
            other[index] = UInt8(min(max(Int(other[index]) + Int(noise.next() % 9) - 4, 0), 255))
        }
        expectSame(
            SnapshotPixels(width: 120, height: 90, bytes: bytes), SnapshotPixels(width: 120, height: 90, bytes: other),
            "noise"
        )
    }

    @Test(arguments: baselineNames)
    func realBaselinesWithSmallChangesMatchTheOldResult(name: String) throws {
        let image = try baselineBytes(name)
        // Equal copy, the changes that stay within tolerance, and those that go just over it.
        for (step, stride) in [(0, 1), (1, 1), (2, 1), (3, 1), (3, 997), (2, 40), (3, 40), (10, 4001)] {
            let other = SnapshotPixels(
                width: image.width, height: image.height, bytes: perturbed(image.bytes, by: step, every: stride)
            )
            expectSame(image, other, "\(name), step \(step) stride \(stride)")
        }
    }
}

// MARK: RenderedPixels

@MainActor
@Suite("Rendered pixel readers match the readers they replaced")
struct RenderedPixelsEquivalenceTests {
    private func palette() -> [PixelProbe.RGB] {
        tokens.map { PixelProbe.RGB($0.1) }
    }

    private func pictures() throws -> [(String, RenderedPixels, ReferencePixels)] {
        var made: [(String, RenderedPixels, ReferencePixels)] = []
        let synthetic = bandedPicture(width: 97, height: 83, palette: palette())
        made.append((
            "banded", RenderedPixels(width: 97, height: 83, bytes: synthetic),
            ReferencePixels(width: 97, height: 83, bytes: synthetic)
        ))
        for name in baselineNames {
            let image = try baselineBytes(name)
            made.append((
                name, RenderedPixels(width: image.width, height: image.height, bytes: image.bytes),
                ReferencePixels(width: image.width, height: image.height, bytes: image.bytes)
            ))
        }
        return made
    }

    @Test func colourReadingsAndTheMatchTestAgree() throws {
        for (label, fast, old) in try pictures() {
            let width = CGFloat(fast.width) / SnapshotSettings.scale, height = CGFloat(fast.height) / SnapshotSettings.scale
            for (xs, ys) in [(0.0, 0.0), (0.4, 0.4), (width / 2, height / 2), (width - 0.1, height - 0.1), (-3, 5), (width + 9, height + 9)] {
                #expect(fast.color(left: xs, top: ys) == old.color(left: xs, top: ys), "\(label) at \(xs),\(ys)")
                for (name, token) in tokens {
                    #expect(
                        fast.has(token, left: xs, top: ys) == old.has(token, left: xs, top: ys),
                        "\(label) \(name) at \(xs),\(ys)"
                    )
                    #expect(
                        RenderedPixels.matches(fast.color(left: xs, top: ys), token)
                            == ReferencePixels.matches(old.color(left: xs, top: ys), token)
                    )
                }
            }
        }
    }

    @Test func runsAndLengthsAgree() throws {
        for (label, fast, old) in try pictures() {
            let width = CGFloat(fast.width) / SnapshotSettings.scale, height = CGFloat(fast.height) / SnapshotSettings.scale
            for (name, token) in tokens {
                for column in [0.3, 1, width / 3, width / 2, width - 0.5] {
                    for rows in [nil, 0...(height / 2), (height / 3)...height] as [ClosedRange<CGFloat>?] {
                        #expect(
                            fast.runs(of: token, column: column, rows: rows) == old.runs(of: token, column: column, rows: rows),
                            "\(label) runs \(name) at \(column)"
                        )
                        #expect(
                            fast.length(of: token, column: column, rows: rows) == old.length(of: token, column: column, rows: rows),
                            "\(label) length \(name) at \(column)"
                        )
                    }
                }
            }
        }
    }

    @Test func boundsAgree() throws {
        for (label, fast, old) in try pictures() {
            let width = CGFloat(fast.width) / SnapshotSettings.scale, height = CGFloat(fast.height) / SnapshotSettings.scale
            let regions: [CGRect?] = [
                nil, CGRect(x: 2, y: 3, width: width / 2, height: height / 2),
                CGRect(x: -5, y: -5, width: width + 20, height: height + 20), CGRect(x: width, y: height, width: 5, height: 5),
                CGRect(x: 10, y: 10, width: -4, height: 4),
            ]
            for (name, token) in tokens {
                for region in regions {
                    #expect(fast.bounds(of: token, in: region) == old.bounds(of: token, in: region), "\(label) \(name) \(String(describing: region))")
                }
                for rows in [nil, 0...(height / 2)] as [ClosedRange<CGFloat>?] {
                    #expect(
                        fast.bounds(rows: rows) { RenderedPixels.matches($0, token) }
                            == old.bounds(rows: rows) { ReferencePixels.matches($0, token) },
                        "\(label) closure bounds \(name)"
                    )
                }
                for run in [0.5, 2, 6, 30, 400] as [CGFloat] {
                    #expect(
                        fast.solidBounds(of: token, minimumRun: run) == old.solidBounds(of: token, minimumRun: run),
                        "\(label) solid \(name) run \(run)"
                    )
                }
            }
        }
    }

    @Test func aPictureWithNoMatchGivesNil() {
        let blank = [UInt8](repeating: 0, count: 8 * 8 * 4)
        let fast = RenderedPixels(width: 8, height: 8, bytes: blank)
        #expect(fast.bounds(of: UsoolColor.Green.s700) == nil)
        #expect(fast.solidBounds(of: UsoolColor.Green.s700, minimumRun: 1) == nil)
        #expect(fast.runs(of: UsoolColor.Green.s700, column: 1) == 0)
        #expect(fast.length(of: UsoolColor.Green.s700, column: 1) == 0)
    }
}

// MARK: PixelProbe

@MainActor
@Suite("Pixel probe readers match the readers they replaced")
struct PixelProbeEquivalenceTests {
    private func probes() throws -> [(String, PixelProbe, ReferenceProbe)] {
        var made: [(String, PixelProbe, ReferenceProbe)] = []
        let colours = tokens.map { PixelProbe.RGB($0.1) }
        let synthetic = SnapshotPixels(width: 97, height: 83, bytes: bandedPicture(width: 97, height: 83, palette: colours))
        made.append(("banded", PixelProbe(pixels: synthetic), ReferenceProbe(pixels: synthetic)))
        for name in baselineNames {
            let image = try baselineBytes(name)
            made.append((name, PixelProbe(pixels: image), ReferenceProbe(pixels: image)))
        }
        return made
    }

    @Test func pointsNearAColourAgree() throws {
        for (label, fast, old) in try probes() {
            for (name, token) in tokens {
                let target = PixelProbe.RGB(token)
                for tolerance in [0, 2, 6, 24] {
                    #expect(
                        fast.points(near: target, tolerance: tolerance) == old.points(near: target, tolerance: tolerance),
                        "\(label) \(name) tolerance \(tolerance)"
                    )
                }
            }
            #expect(fast.points(near: fast.color(column: 0, row: 0)) == old.points(near: old.color(column: 0, row: 0), tolerance: 24))
        }
    }

    @Test func nearestAgrees() throws {
        for (label, fast, old) in try probes() {
            let width = CGFloat(fast.pixels.width) / fast.scale, height = CGFloat(fast.pixels.height) / fast.scale
            for rect in [
                CGRect(x: 1, y: 1, width: 20, height: 20), CGRect(x: 0, y: 0, width: width, height: height),
                CGRect(x: width / 3, y: height / 3, width: 12, height: 12),
            ] {
                for (name, token) in tokens {
                    let target = PixelProbe.RGB(token)
                    #expect(fast.nearest(to: target, in: rect) == old.nearest(to: target, in: rect), "\(label) \(name)")
                }
            }
        }
    }

    @Test func inkColumnsAndBandsAgree() throws {
        for (label, fast, old) in try probes() {
            for (name, token) in tokens {
                let background = PixelProbe.RGB(token)
                for threshold in [0, 8, 40] {
                    let expected = old.firstInkColumns(against: background, threshold: threshold)
                    #expect(fast.firstInkColumns(against: background, threshold: threshold) == expected, "\(label) \(name)")
                    var bands: [Range<Int>] = []
                    var start: Int?
                    for (row, column) in expected.enumerated() {
                        if column != nil, start == nil { start = row }
                        if column == nil, let begin = start { bands.append(begin..<row); start = nil }
                    }
                    if let begin = start { bands.append(begin..<old.pixels.height) }
                    #expect(fast.inkBands(against: background, threshold: threshold) == bands, "\(label) \(name) bands")
                }
            }
        }
    }

    @Test func cornerDifferenceAgrees() throws {
        for (label, fast, old) in try probes() {
            let width = fast.pixels.width, height = fast.pixels.height
            for (step, stride) in [(0, 1), (30, 1), (30, 7), (200, 3)] {
                let bytes = perturbed(fast.pixels.bytes, by: step, every: stride, channels: [0, 1, 2])
                let other = SnapshotPixels(width: width, height: height, bytes: bytes)
                for corner in [1.0, 5, 12] as [CGFloat] {
                    #expect(
                        fast.cornerDifference(from: PixelProbe(pixels: other), cornerSize: corner)
                            == old.cornerDifference(from: ReferenceProbe(pixels: other), cornerSize: corner),
                        "\(label) step \(step) stride \(stride) corner \(corner)"
                    )
                }
            }
            let smaller = SnapshotPixels(width: 2, height: 2, bytes: [UInt8](repeating: 0, count: 16))
            #expect(fast.cornerDifference(from: PixelProbe(pixels: smaller), cornerSize: 1) == Int.max)
        }
    }

    @Test func shareThroughTheProbeAgrees() throws {
        for (label, fast, old) in try probes() {
            let other = SnapshotPixels(
                width: fast.pixels.width, height: fast.pixels.height, bytes: perturbed(fast.pixels.bytes, by: 3, every: 5)
            )
            #expect(
                fast.differingShare(from: PixelProbe(pixels: other))
                    == referenceDifferingShare(old.pixels, other, channelTolerance: SnapshotSettings.channelTolerance),
                "\(label)"
            )
        }
    }
}
