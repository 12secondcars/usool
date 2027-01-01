import Foundation

/// Qiblah maths (PRD §6.11, ARCHITECTURE §5.3). Everything runs on the device; nothing here sends a coordinate.
///
/// - Bearing: great-circle initial bearing to the Kaʿbah, degrees clockwise from true north, in [0, 360).
/// - Distance: haversine with R = 6371 km.
/// - Turn: signed offset from the heading to the bearing, the short way round; aligned when |offset| ≤ 5°.
///
/// The formulas match the prototype's `Qibla` frame and the QA §4.3 reference table.
public enum Qiblah {
    /// A point on the Earth in degrees. Latitude must be in [−90, 90]; longitude may be any finite value.
    public struct Coordinate: Equatable, Sendable {
        public let latitude: Double
        public let longitude: Double

        /// Fails for non-finite values and for latitudes beyond the poles, so the maths below never sees NaN.
        public init?(latitude: Double, longitude: Double) {
            guard latitude.isFinite, longitude.isFinite, (-90...90).contains(latitude) else { return nil }
            self.latitude = latitude
            self.longitude = longitude
        }

        init(checkedLatitude latitude: Double, longitude: Double) {
            self.latitude = latitude
            self.longitude = longitude
        }
    }

    /// The Kaʿbah, 21.4225 N, 39.8262 E (PRD §6.11).
    public static let kaabah = Coordinate(checkedLatitude: 21.4225, longitude: 39.8262)

    /// Mean Earth radius used for the distance (PRD §6.11).
    public static let earthRadiusKm = 6371.0

    /// Aligned when the heading is within this many degrees of the bearing (PRD §6.11, QA QB-14).
    public static let alignmentToleranceDegrees = 5.0

    /// Within this distance the app says "You're at the Kaʿbah" instead of giving a bearing (QA QB-13).
    /// The specs give no radius; 50 m keeps the state to the area around the Kaʿbah itself (the reference point
    /// is only good to about 5 m, and phone GPS to about 5 m in the open). Flagged for Josh in the G1-10 report.
    public static let atKaabahRadiusKm = 0.05

    /// Great-circle initial bearing from `from` to the Kaʿbah, in degrees in [0, 360).
    /// Defined everywhere, including the Kaʿbah itself (0), the poles and the antipode.
    public static func bearing(from: Coordinate) -> Double {
        let latitude = radians(from.latitude)
        let kaabahLatitude = radians(kaabah.latitude)
        let deltaLongitude = radians(kaabah.longitude - from.longitude)
        let east = sin(deltaLongitude) * cos(kaabahLatitude)
        let north = cos(latitude) * sin(kaabahLatitude) - sin(latitude) * cos(kaabahLatitude) * cos(deltaLongitude)
        return normalized(degrees(atan2(east, north)))
    }

    /// Haversine distance from `from` to the Kaʿbah in kilometres.
    public static func distanceKm(from: Coordinate) -> Double {
        distanceKm(from: from, to: kaabah)
    }

    /// Haversine distance between two points in kilometres (Circle's Near you, PRD §6.16, uses it too).
    public static func distanceKm(from origin: Coordinate, to destination: Coordinate) -> Double {
        let latitude = radians(origin.latitude)
        let toLatitude = radians(destination.latitude)
        let halfDeltaLatitude = (toLatitude - latitude) / 2
        let halfDeltaLongitude = radians(destination.longitude - origin.longitude) / 2
        let haversine = sin(halfDeltaLatitude) * sin(halfDeltaLatitude)
            + cos(latitude) * cos(toLatitude) * sin(halfDeltaLongitude) * sin(halfDeltaLongitude)
        // Rounding can push the haversine a hair past 1 at the antipode; asin would then return NaN.
        let clamped = min(max(haversine, 0), 1)
        return 2 * earthRadiusKm * asin(clamped.squareRoot())
    }

    /// True when `from` is within `atKaabahRadiusKm` of the Kaʿbah (QA QB-13).
    public static func isAtKaabah(_ from: Coordinate) -> Bool {
        distanceKm(from: from) <= atKaabahRadiusKm
    }

    /// The signed change, in degrees, that takes angle `from` to angle `to` the short way round: in [−180, 180).
    /// Positive is clockwise. Heading 350° → 10° gives +20°, never −340° (QA QB-15).
    /// Non-finite input gives 0, so a bad sensor sample never spins the dial.
    ///
    /// Given an old and a new heading, the value is the change in heading: how far the user turned, positive to the
    /// right. It is not the angle to rotate the rose by. The rose turns against the user so that its N stays on north,
    /// so a dial that rotates the rose must apply the negative: keep an unwrapped rose angle and add
    /// `-shortestRotation(from: oldHeading, to: newHeading)` on each update, as the prototype does (`Qibla` frame:
    /// the rose's target angle is `-heading`, reached the short way round). For QB-15 the heading changes by +20° and
    /// the rose turns 20° anticlockwise, never 340° clockwise.
    public static func shortestRotation(from origin: Double, to target: Double) -> Double {
        guard origin.isFinite, target.isFinite else { return 0 }
        var delta = (target - origin).truncatingRemainder(dividingBy: 360)
        if delta >= 180 {
            delta -= 360
        } else if delta < -180 {
            delta += 360
        }
        return delta
    }

    /// How far, and which way, to turn from `heading` to face `bearing` (both degrees from north).
    /// Returns nil when either value is not finite (no heading yet).
    public static func turn(bearing: Double, heading: Double) -> Turn? {
        guard bearing.isFinite, heading.isFinite else { return nil }
        return Turn(offset: shortestRotation(from: heading, to: bearing))
    }

    /// The instruction for someone at `from` holding the phone at `heading`. Within `atKaabahRadiusKm` it is always
    /// "You're at the Kaʿbah", whatever the heading: QA QB-13 puts no condition on the compass, so the state shows
    /// with no heading yet (compass off, still starting, or not supported). Anywhere else it is the turn instruction,
    /// or nil when the heading is not finite.
    public static func instruction(from: Coordinate, heading: Double) -> Instruction? {
        if isAtKaabah(from) { return .atKaabah }
        return turn(bearing: bearing(from: from), heading: heading)?.instruction
    }

    /// The nearest of the eight compass points, as the prototype shows next to the bearing ("54.6° NE").
    /// Non-finite input gives north.
    public static func compassPoint(forBearing bearing: Double) -> CompassPoint {
        guard bearing.isFinite else { return .north }
        let sector = Int((normalized(bearing) / 45).rounded()) % CompassPoint.allCases.count
        return CompassPoint.allCases[sector]
    }

    /// The result of `turn(bearing:heading:)`.
    public struct Turn: Equatable, Sendable {
        /// Degrees to turn, in [−180, 180). Positive means turn right (clockwise). This is the change in heading the
        /// user makes to face the qiblah, `shortestRotation(from: heading, to: bearing)`, not an angle for the dial.
        public let offset: Double

        /// Within ±5° of the qiblah (inclusive).
        public var isAligned: Bool { abs(offset) <= Qiblah.alignmentToleranceDegrees }

        public var instruction: Instruction {
            if isAligned { return .facingQiblah }
            let degrees = Int(abs(offset).rounded())
            return offset > 0 ? .turnRight(degrees: degrees) : .turnLeft(degrees: degrees)
        }
    }

    /// What the compass tells the user. `catalogKey` is the String Catalog key (the English source string, as the
    /// prototype and QA §4.3 write it); turn keys take the whole-degree count as their one argument.
    public enum Instruction: Equatable, Sendable {
        case facingQiblah
        case turnRight(degrees: Int)
        case turnLeft(degrees: Int)
        case atKaabah

        public var catalogKey: String {
            switch self {
            case .facingQiblah: "You're facing the qiblah"
            case .turnRight: "Turn right %lld°"
            case .turnLeft: "Turn left %lld°"
            case .atKaabah: "You're at the Kaʿbah"
            }
        }

        /// The whole degrees to turn; 0 when no turn is needed.
        public var degrees: Int {
            switch self {
            case let .turnRight(degrees), let .turnLeft(degrees): degrees
            case .facingQiblah, .atKaabah: 0
            }
        }
    }

    /// The eight compass points, clockwise from north.
    public enum CompassPoint: String, CaseIterable, Sendable {
        case north, northEast, east, southEast, south, southWest, west, northWest

        /// "N", "NE", … as the prototype prints them.
        public var abbreviation: String {
            switch self {
            case .north: "N"
            case .northEast: "NE"
            case .east: "E"
            case .southEast: "SE"
            case .south: "S"
            case .southWest: "SW"
            case .west: "W"
            case .northWest: "NW"
            }
        }
    }

    // MARK: Helpers

    private static func radians(_ degrees: Double) -> Double { degrees * .pi / 180 }

    private static func degrees(_ radians: Double) -> Double { radians * 180 / .pi }

    /// Any finite angle into [0, 360). Never returns negative zero (it would print as "-0.0°").
    static func normalized(_ degrees: Double) -> Double {
        let wrapped = degrees.truncatingRemainder(dividingBy: 360)
        let positive = wrapped < 0 ? wrapped + 360 : wrapped
        return positive >= 360 || positive == 0 ? 0 : positive
    }
}
