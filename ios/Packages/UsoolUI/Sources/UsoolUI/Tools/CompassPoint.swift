import Foundation

/// The eight points of the compass, for the qiblah cards. `UsoolUI` does not depend on `UsoolDomain`, so the feature
/// layer maps the domain's compass point to this one with an exhaustive `switch` (no `init(rawValue:)`: a new case in
/// the domain then fails to compile instead of silently showing nothing).
public enum CompassPoint: String, CaseIterable, Sendable {
    case north, northEast, east, southEast, south, southWest, west, northWest

    /// "N", "NE", and so on, as the prototype prints them.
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

    /// What VoiceOver says instead of the letters ("NE" would be read as two letters).
    public var spokenName: String {
        switch self {
        case .north: String(localized: "north", bundle: .module)
        case .northEast: String(localized: "north-east", bundle: .module)
        case .east: String(localized: "east", bundle: .module)
        case .southEast: String(localized: "south-east", bundle: .module)
        case .south: String(localized: "south", bundle: .module)
        case .southWest: String(localized: "south-west", bundle: .module)
        case .west: String(localized: "west", bundle: .module)
        case .northWest: String(localized: "north-west", bundle: .module)
        }
    }
}
