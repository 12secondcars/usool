import SwiftUI
import Testing
import UIKit
import UsoolDesign

@Suite("Pixel fast paths match the readers they replaced")
struct SnapshotShareEquivalenceTests {
    private func expectSame(_ left: SnapshotPixels, _ right: SnapshotPixels, _ label: String) {
        for tolerance in [0, 1, 2, 3, 8] {
            let old = referenceDifferingShare(left, right, channelTolerance: tolerance)
            let fast = left.differingShare(from: right, channelTolerance: tolerance)
            #expect(fast == old, "\(label), tolerance \(tolerance)")
        }
        let old = referenceDifferingShare(left, right, channelTolerance: SnapshotSettings.channelTolerance)
        #expect(left.differingShare(from: right) == old, "\(label), default tolerance")
    }

    @Test func identicalImagesDoNotDiffer() {
        let bytes = bandedPicture(width: 61, height: 47, palette: shareTestPalette)
        let image = SnapshotPixels(width: 61, height: 47, bytes: bytes)
        expectSame(image, SnapshotPixels(width: 61, height: 47, bytes: bytes), "identical")
        #expect(image.differingShare(from: image) == 0)
    }

    @Test func stepsAroundTheChannelToleranceMatchTheOldResult() {
        let bytes = bandedPicture(width: 61, height: 47, palette: shareTestPalette)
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
