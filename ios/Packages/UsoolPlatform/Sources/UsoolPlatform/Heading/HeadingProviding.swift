import Foundation

/// One smoothed compass reading for the Qiblah screen.
public struct HeadingReading: Hashable, Sendable {
    /// Degrees clockwise from north in [0, 360): the value for `Qiblah.turn(bearing:heading:)` and for display.
    public let heading: Double
    /// The same heading as a continuous angle (it may pass 360 or go below 0). Rotate the compass rose by its
    /// negative so the dial always turns the short way round (QA QB-15).
    public let dialRotation: Double
    public let reference: NorthReference

    public init(heading: Double, dialRotation: Double, reference: NorthReference) {
        self.heading = heading
        self.dialRotation = dialRotation
        self.reference = reference
    }
}

/// Source selection, then smoothing: what every heading provider, live or scripted, runs each sample through.
public struct HeadingPipeline: Hashable, Sendable {
    private var smoother = HeadingSmoother()

    public init() {}

    /// The reading to show for a sample, or nil when the sample has nothing safe to show.
    public mutating func receive(_ sample: HeadingSample) -> HeadingReading? {
        guard let selected = sample.selected,
              let continuous = smoother.update(towards: selected.degrees),
              let heading = smoother.heading else { return nil }
        return HeadingReading(heading: heading, dialRotation: continuous, reference: selected.reference)
    }
}

/// The compass, as the Qiblah feature sees it (ARCHITECTURE §5.3). The compass needs no permission of its own;
/// with When In Use location access the live provider also reports true north.
@MainActor
public protocol HeadingProviding: AnyObject {
    /// False on devices without a magnetometer.
    var isHeadingAvailable: Bool { get }

    /// Smoothed readings. The compass runs while the stream is being read and stops when it ends or is cancelled.
    /// A new call ends the previous stream.
    func readings() -> AsyncStream<HeadingReading>

    /// Call on every interface orientation change, so "ahead" stays the top of the screen.
    func setInterfaceOrientation(_ orientation: InterfaceOrientation)
}

/// Plays a fixed list of samples through the real pipeline, then ends: for tests and previews.
@MainActor
public final class ScriptedHeadingProvider: HeadingProviding {
    public let isHeadingAvailable: Bool
    /// Every orientation passed in, in order.
    public private(set) var orientations: [InterfaceOrientation] = []
    private let samples: [HeadingSample]

    public init(samples: [HeadingSample], isHeadingAvailable: Bool = true) {
        self.samples = samples
        self.isHeadingAvailable = isHeadingAvailable
    }

    public func readings() -> AsyncStream<HeadingReading> {
        var pipeline = HeadingPipeline()
        let readings = isHeadingAvailable ? samples.compactMap { pipeline.receive($0) } : []
        let (stream, continuation) = AsyncStream.makeStream(of: HeadingReading.self)
        for reading in readings {
            continuation.yield(reading)
        }
        continuation.finish()
        return stream
    }

    public func setInterfaceOrientation(_ orientation: InterfaceOrientation) {
        orientations.append(orientation)
    }
}
