import Foundation

extension Qiblah {
    /// The angle the compass rose is turned by, kept continuous for a dial that animates between successive values
    /// (PRD §6.11 "dial always rotates the short way"; QA QB-15).
    ///
    /// The rose turns against the user so that its N stays on north: its angle is the negative of the heading, taken
    /// the short way round from wherever the rose is now. The angle is unwrapped (it may pass 360 or go below 0), so a
    /// dial applying it as given never jumps the long way: heading 350° to 10° turns the rose 20° anticlockwise, never
    /// 340° clockwise. Every change is `shortestRotation` from the current angle, so it is within half a turn, and
    /// after every heading the angle equals `-heading` modulo 360.
    ///
    /// Only headings are fed in, not the bearing: the Kaʿbah marker sits on the rose at the bearing and turns with it
    /// (prototype `Qibla` frame: the marker is a child of the rotated rose), so the rose's own angle does not depend on
    /// where the qiblah is.
    ///
    /// Rules:
    /// - A heading is any finite number of degrees from north, taken modulo 360 (370 is 10, -10 is 350), as
    ///   `turn(bearing:heading:)` takes it. NaN and infinities are ignored: the rose stays where it is, so a bad
    ///   sample never moves the dial. A dropout is not "off"; call `rest()` only when the compass is turned off.
    /// - `rest()` is for the compass going off: the rose comes to rest at the multiple of 360 nearest its angle, so it
    ///   turns back at most half a turn, never through every turn it has made.
    /// - The first heading after that, like any heading, goes the short way from where the rose is resting, which
    ///   after many turns is a multiple of 360 other than 0.
    /// - A new value rests at 0.
    public struct RoseAngle: Hashable, Sendable {
        /// The angle to turn the rose by, in degrees, clockwise positive, unwrapped.
        public private(set) var degrees: Double = 0

        public init() {}

        /// Turns the rose for a new heading and returns its new angle. A non-finite heading changes nothing.
        @discardableResult
        public mutating func follow(heading: Double) -> Double {
            guard heading.isFinite else { return degrees }
            degrees += Qiblah.shortestRotation(from: degrees, to: -Qiblah.normalized(heading))
            return degrees
        }

        /// The compass went off: brings the rose to rest at the nearest multiple of 360 (an exact half turn goes away
        /// from 0; either neighbour is half a turn) and returns that angle.
        @discardableResult
        public mutating func rest() -> Double {
            degrees = (degrees / 360).rounded() * 360
            return degrees
        }
    }
}
