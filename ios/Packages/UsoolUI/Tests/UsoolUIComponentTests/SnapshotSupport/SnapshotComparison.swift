import CoreGraphics
import Foundation
import ImageIO

/// A decoded image as RGBA8 in sRGB, so two PNGs compare byte for byte regardless of how they were encoded.
struct SnapshotPixels {
    let width: Int
    let height: Int
    let bytes: [UInt8]

    /// A picture from raw RGBA8 bytes (the equivalence tests build synthetic ones).
    init(width: Int, height: Int, bytes: [UInt8]) {
        (self.width, self.height, self.bytes) = (width, height, bytes)
    }

    init?(pngData: Data) {
        guard
            let source = CGImageSourceCreateWithData(pngData as CFData, nil),
            let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
            let space = CGColorSpace(name: CGColorSpace.sRGB)
        else { return nil }
        var buffer = [UInt8](repeating: 0, count: image.width * image.height * 4)
        let drawn = buffer.withUnsafeMutableBytes { raw -> Bool in
            guard let context = CGContext(
                data: raw.baseAddress, width: image.width, height: image.height, bitsPerComponent: 8,
                bytesPerRow: image.width * 4, space: space,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
            return true
        }
        guard drawn else { return nil }
        (width, height, bytes) = (image.width, image.height, buffer)
    }

    /// Share of pixels (0...1) whose channels differ by more than `channelTolerance`; 1 when the sizes differ.
    func differingShare(
        from other: SnapshotPixels,
        channelTolerance: Int = SnapshotSettings.channelTolerance
    ) -> Double {
        guard width == other.width, height == other.height else { return 1 }
        let total = width * height
        let count = min(bytes.count, other.bytes.count)
        let differing = bytes.withUnsafeBufferPointer { mine -> Int in
            other.bytes.withUnsafeBufferPointer { theirs -> Int in
                guard let first = mine.baseAddress, let second = theirs.baseAddress, count > 0 else { return 0 }
                // The usual case: the rendering is the baseline, byte for byte.
                if memcmp(first, second, count) == 0 { return 0 }
                var differing = 0
                var index = 0
                while index + 3 < count {
                    // A pixel whose four bytes are equal cannot differ; most pixels are.
                    if UnsafeRawPointer(first + index).loadUnaligned(as: UInt32.self)
                        != UnsafeRawPointer(second + index).loadUnaligned(as: UInt32.self) {
                        let red = abs(Int(first[index]) - Int(second[index])) > channelTolerance
                        let green = abs(Int(first[index + 1]) - Int(second[index + 1])) > channelTolerance
                        let blue = abs(Int(first[index + 2]) - Int(second[index + 2])) > channelTolerance
                        let alpha = abs(Int(first[index + 3]) - Int(second[index + 3])) > channelTolerance
                        if red || green || blue || alpha { differing += 1 }
                    }
                    index += 4
                }
                return differing
            }
        }
        return Double(differing) / Double(total)
    }
}

/// What happened when a rendered snapshot met its baseline.
enum SnapshotOutcome: Equatable {
    case matched
    case recorded(URL)
    case missingBaseline(URL)
    case unreadable(String)
    case mismatch(share: Double)
}

enum SnapshotComparison {
    /// Compares `rendered` to the PNG at `baseline`. Writes the baseline only when `record` is true.
    static func verify(
        rendered: Data,
        baseline: URL,
        record: Bool,
        tolerance: Double = SnapshotSettings.tolerance
    ) -> SnapshotOutcome {
        if record {
            do {
                try FileManager.default.createDirectory(
                    at: baseline.deletingLastPathComponent(), withIntermediateDirectories: true
                )
                try rendered.write(to: baseline, options: .atomic)
                return .recorded(baseline)
            } catch {
                return .unreadable("could not write \(baseline.path): \(error.localizedDescription)")
            }
        }
        guard let stored = try? Data(contentsOf: baseline) else { return .missingBaseline(baseline) }
        guard let expected = SnapshotPixels(pngData: stored), let actual = SnapshotPixels(pngData: rendered) else {
            return .unreadable("could not decode \(baseline.lastPathComponent) or the rendered image")
        }
        let share = actual.differingShare(from: expected)
        return share <= tolerance ? .matched : .mismatch(share: share)
    }
}
