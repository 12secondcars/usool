import Foundation

/// One compass update as Core Location reports it (`CLHeading`), as plain numbers so it can cross actors and be
/// scripted in tests. Degrees clockwise from north, measured from the top of the reference orientation.
public struct HeadingSample: Hashable, Sendable {
    /// Degrees from true north; negative when Core Location could not work it out (no location fix).
    public let trueHeading: Double
    /// Degrees from magnetic north.
    public let magneticHeading: Double
    /// How far the magnetic heading may be off, in degrees; negative when the reading is invalid.
    public let headingAccuracy: Double

    public init(trueHeading: Double, magneticHeading: Double, headingAccuracy: Double) {
        self.trueHeading = trueHeading
        self.magneticHeading = magneticHeading
        self.headingAccuracy = headingAccuracy
    }

    /// `trueHeading` when it is ≥ 0, otherwise `magneticHeading` (CLAUDE.md "Compass", ARCHITECTURE §5.3).
    ///
    /// Nil when there is nothing safe to show: a negative or non-finite `headingAccuracy` (Apple: "A negative value
    /// indicates an invalid heading"), or no finite, non-negative heading of either kind. A qiblah compass that
    /// points somewhere wrong is worse than one that waits.
    public var selected: SelectedHeading? {
        guard headingAccuracy.isFinite, headingAccuracy >= 0 else { return nil }
        if trueHeading.isFinite, trueHeading >= 0 {
            return SelectedHeading(degrees: Compass.normalized(trueHeading), reference: .trueNorth)
        }
        if magneticHeading.isFinite, magneticHeading >= 0 {
            return SelectedHeading(degrees: Compass.normalized(magneticHeading), reference: .magneticNorth)
        }
        return nil
    }
}

/// Which north a heading is measured from.
public enum NorthReference: String, Hashable, Sendable {
    case trueNorth, magneticNorth
}

/// The heading the compass uses, in [0, 360), and the north it is measured from.
public struct SelectedHeading: Hashable, Sendable {
    public let degrees: Double
    public let reference: NorthReference

    public init(degrees: Double, reference: NorthReference) {
        self.degrees = degrees
        self.reference = reference
    }
}

/// Angle helpers shared by selection and smoothing. The same rules as `UsoolDomain.Qiblah` (which this package
/// cannot import): differences in [−180, 180), angles in [0, 360) and never −0.
enum Compass {
    /// Any finite angle into [0, 360).
    static func normalized(_ degrees: Double) -> Double {
        let wrapped = degrees.truncatingRemainder(dividingBy: 360)
        let positive = wrapped < 0 ? wrapped + 360 : wrapped
        return positive >= 360 || positive == 0 ? 0 : positive
    }

    /// The signed change from `origin` to `target` the short way round, in [−180, 180). Exactly opposite angles
    /// give −180 (anticlockwise), as `Qiblah.shortestRotation` does.
    static func shortestRotation(from origin: Double, to target: Double) -> Double {
        var delta = (target - origin).truncatingRemainder(dividingBy: 360)
        if delta >= 180 {
            delta -= 360
        } else if delta < -180 {
            delta += 360
        }
        return delta
    }
}
