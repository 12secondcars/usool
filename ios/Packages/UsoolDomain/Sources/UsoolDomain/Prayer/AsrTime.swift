/// Settings' ʿAsr time (PRD §6.17, 09 §7.9): follow the school of law, or override it with the standard or the Hanafi
/// ʿAsr. Raw values are what `SettingsRepository.asrTime` stores.
public enum AsrTime: String, CaseIterable, Sendable {
    case followsSchool = "school"
    case standard
    case hanafi

    /// A stored value; nil or anything unknown follows the school.
    public init(stored: String?) {
        self = stored.flatMap(AsrTime.init(rawValue:)) ?? .followsSchool
    }

    /// The school prayer times are worked out for. They read a school only for its ʿAsr (`SchoolOfLaw.asrMethod`),
    /// so an override is a school with that ʿAsr: Hanafi, or for a Hanafi reader who chose Standard, "not sure yet",
    /// which follows the standard ʿAsr. Rulings in lessons still follow the user's own school.
    public func prayerSchool(for school: SchoolOfLaw) -> SchoolOfLaw {
        switch self {
        case .followsSchool: school
        case .hanafi: .hanafi
        case .standard: school.asrMethod == .standard ? school : .unsure
        }
    }
}
