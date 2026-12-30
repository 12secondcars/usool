import SwiftUI
import Testing
import UIKit
import UsoolDesign

/// One picture, read by the probe now and by the copy of the probe as it was.
@MainActor
struct ProbePair {
    let label: String
    let fast: PixelProbe
    let old: ReferenceProbe

    init(label: String, pixels: SnapshotPixels) {
        self.label = label
        fast = PixelProbe(pixels: pixels)
        old = ReferenceProbe(pixels: pixels)
    }
}

@MainActor
@Suite("Pixel probe readers match the readers they replaced")
struct PixelProbeEquivalenceTests {
    private func probes() throws -> [ProbePair] {
        let colours = tokens.map { PixelProbe.RGB($0.1) }
        let synthetic = SnapshotPixels(
            width: 97, height: 83, bytes: bandedPicture(width: 97, height: 83, palette: colours)
        )
        var made = [ProbePair(label: "banded", pixels: synthetic)]
        for name in baselineNames {
            made.append(ProbePair(label: name, pixels: try baselineBytes(name)))
        }
        return made
    }

    @Test func pointsNearAColourAgree() throws {
        for probe in try probes() {
            for (name, token) in tokens {
                let target = PixelProbe.RGB(token)
                for tolerance in [0, 2, 6, 24] {
                    let fast = probe.fast.points(near: target, tolerance: tolerance)
                    #expect(
                        fast == probe.old.points(near: target, tolerance: tolerance),
                        "\(probe.label) \(name) tolerance \(tolerance)"
                    )
                }
            }
            let corner = probe.fast.color(column: 0, row: 0)
            #expect(probe.fast.points(near: corner) == probe.old.points(near: corner, tolerance: 24))
        }
    }

    @Test func nearestAgrees() throws {
        for probe in try probes() {
            let width = CGFloat(probe.fast.pixels.width) / probe.fast.scale
            let height = CGFloat(probe.fast.pixels.height) / probe.fast.scale
            for rect in [
                CGRect(x: 1, y: 1, width: 20, height: 20), CGRect(x: 0, y: 0, width: width, height: height),
                CGRect(x: width / 3, y: height / 3, width: 12, height: 12),
            ] {
                for (name, token) in tokens {
                    let target = PixelProbe.RGB(token)
                    #expect(
                        probe.fast.nearest(to: target, in: rect) == probe.old.nearest(to: target, in: rect),
                        "\(probe.label) \(name)"
                    )
                }
            }
        }
    }

    @Test func inkColumnsAndBandsAgree() throws {
        for probe in try probes() {
            for (name, token) in tokens {
                let background = PixelProbe.RGB(token)
                for threshold in [0, 8, 40] {
                    let expected = probe.old.firstInkColumns(against: background, threshold: threshold)
                    #expect(
                        probe.fast.firstInkColumns(against: background, threshold: threshold) == expected,
                        "\(probe.label) \(name)"
                    )
                    var bands: [Range<Int>] = []
                    var start: Int?
                    for (row, column) in expected.enumerated() {
                        if column != nil, start == nil { start = row }
                        if column == nil, let begin = start {
                            bands.append(begin..<row)
                            start = nil
                        }
                    }
                    if let begin = start { bands.append(begin..<probe.old.pixels.height) }
                    #expect(
                        probe.fast.inkBands(against: background, threshold: threshold) == bands,
                        "\(probe.label) \(name) bands"
                    )
                }
            }
        }
    }

    @Test func cornerDifferenceAgrees() throws {
        for probe in try probes() {
            let (width, height) = (probe.fast.pixels.width, probe.fast.pixels.height)
            for (step, stride) in [(0, 1), (30, 1), (30, 7), (200, 3)] {
                let bytes = perturbed(probe.fast.pixels.bytes, by: step, every: stride, channels: [0, 1, 2])
                let other = SnapshotPixels(width: width, height: height, bytes: bytes)
                for corner in [1.0, 5, 12] as [CGFloat] {
                    #expect(
                        probe.fast.cornerDifference(from: PixelProbe(pixels: other), cornerSize: corner)
                            == probe.old.cornerDifference(from: ReferenceProbe(pixels: other), cornerSize: corner),
                        "\(probe.label) step \(step) stride \(stride) corner \(corner)"
                    )
                }
            }
            let smaller = SnapshotPixels(width: 2, height: 2, bytes: [UInt8](repeating: 0, count: 16))
            #expect(probe.fast.cornerDifference(from: PixelProbe(pixels: smaller), cornerSize: 1) == Int.max)
        }
    }

    @Test func shareThroughTheProbeAgrees() throws {
        for probe in try probes() {
            let pixels = probe.fast.pixels
            let other = SnapshotPixels(
                width: pixels.width, height: pixels.height, bytes: perturbed(pixels.bytes, by: 3, every: 5)
            )
            let expected = referenceDifferingShare(
                probe.old.pixels, other, channelTolerance: SnapshotSettings.channelTolerance
            )
            #expect(probe.fast.differingShare(from: PixelProbe(pixels: other)) == expected, "\(probe.label)")
        }
    }
}
