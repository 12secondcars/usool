import Foundation

/// A low-pass filter on the compass (α = 0.25, ARCHITECTURE §5.3) that always moves the short way round.
///
/// It keeps a continuous angle that may run past 360° or below 0°, so a dial bound to it turns from 350° to 10°
/// through north (+20°), never back through south (−340°) (QA QB-15). Each update moves a quarter of the
/// short-way gap from the current heading to the new reading.
public struct HeadingSmoother: Hashable, Sendable {
    /// Weight of each new reading (ARCHITECTURE §5.3).
    public static let alpha = 0.25

    /// The smoothed heading as a continuous angle, for a dial to follow (rotate the rose by its negative).
    /// Nil until the first finite reading.
    public private(set) var continuous: Double?

    public init() {}

    /// The smoothed heading in [0, 360), for display and for `Qiblah.turn`.
    public var heading: Double? {
        continuous.map(Compass.normalized)
    }

    /// Takes a reading in degrees and returns the new continuous angle. The first reading is taken as it is.
    /// A non-finite reading is ignored (a bad sample never spins the dial); nil only while there is no reading.
    @discardableResult
    public mutating func update(towards degrees: Double) -> Double? {
        guard degrees.isFinite else { return continuous }
        guard let current = continuous else {
            continuous = Compass.normalized(degrees)
            return continuous
        }
        let gap = Compass.shortestRotation(from: Compass.normalized(current), to: Compass.normalized(degrees))
        let next = current + Self.alpha * gap
        continuous = next
        return next
    }
}
