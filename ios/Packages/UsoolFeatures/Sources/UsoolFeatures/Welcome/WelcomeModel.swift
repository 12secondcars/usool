import Foundation
import Observation
import UsoolData
import UsoolDomain

/// Welcome's answers and the step on screen (PRD §6.1). The defaults count as answers, so Next is always enabled;
/// Back keeps what was chosen. Finishing turns the answers into the profile row.
@MainActor
@Observable
final class WelcomeModel {
    nonisolated static let stepCount = 3
    nonisolated static let intentionLimit = 500

    private(set) var step = 1
    var startPoint: PathProgress.StartPoint
    var school: SchoolOfLaw
    var intention: String {
        didSet {
            if intention.count > Self.intentionLimit { intention = String(intention.prefix(Self.intentionLimit)) }
        }
    }

    /// After a reset the old answers are the starting choices; on a first launch the defaults are `new` and
    /// `unsure`.
    init(profile: ProfileRecord? = nil) {
        startPoint = profile?.startPoint.flatMap(PathProgress.StartPoint.init(rawValue:)) ?? .new
        school = profile.flatMap { SchoolOfLaw(rawValue: $0.school) } ?? .unsure
        intention = profile?.intention ?? ""
    }

    /// The Path's first filter for the chosen starting point (PRD §6.4); saved when Welcome finishes.
    var pathFilter: PathLayout.Filter { PathLayout.defaultFilter(for: startPoint) }

    var showsBack: Bool { step > 1 }
    var isLastStep: Bool { step == Self.stepCount }

    func next() {
        guard step < Self.stepCount else { return }
        step += 1
    }

    func back() {
        guard step > 1 else { return }
        step -= 1
    }

    /// The profile to save: the answers and the completion date, over the existing row when there is one.
    func profile(updating existing: ProfileRecord?, at date: Date) -> ProfileRecord {
        var record = existing ?? ProfileRecord(school: school.rawValue, locationMode: "none", createdAt: date)
        record.startPoint = startPoint.rawValue
        record.school = school.rawValue
        let trimmed = intention.trimmingCharacters(in: .whitespacesAndNewlines)
        record.intention = trimmed.isEmpty ? nil : trimmed
        record.welcomeCompletedAt = date
        return record
    }
}
