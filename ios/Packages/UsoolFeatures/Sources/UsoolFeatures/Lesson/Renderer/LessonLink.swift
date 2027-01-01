import Foundation

/// Where a `link` block points, read from the pack's `to` string (09 §2.1). A destination this version does not
/// know is kept as `unknown`, so the link still shows and the screen decides what to do with it.
public enum LessonLink: Equatable, Sendable {
    case lesson(String)
    case checkIn(String)
    case schoolsCompare(Int)
    case circle, heart, names, prayer
    /// The Path tab, at its top ("Back to the path" at the end of Schools compared part 2).
    case path
    case unknown(String)

    public init(_ destination: String) {
        let parts = destination.split(separator: ":", maxSplits: 1).map(String.init)
        switch (parts.first, parts.count) {
        case ("lesson", 2): self = .lesson(parts[1])
        case ("checkIn", 2): self = .checkIn(parts[1])
        case ("schoolsCompare", 2): self = Int(parts[1]).map(Self.schoolsCompare) ?? .unknown(destination)
        case ("circle", 1): self = .circle
        case ("heart", 1): self = .heart
        case ("names", 1): self = .names
        case ("prayer", 1): self = .prayer
        case ("path", 1): self = .path
        default: self = .unknown(destination)
        }
    }

    /// The pack string this link was read from.
    public var rawValue: String {
        switch self {
        case .lesson(let id): "lesson:\(id)"
        case .checkIn(let id): "checkIn:\(id)"
        case .schoolsCompare(let part): "schoolsCompare:\(part)"
        case .circle: "circle"
        case .heart: "heart"
        case .names: "names"
        case .prayer: "prayer"
        case .path: "path"
        case .unknown(let raw): raw
        }
    }
}
