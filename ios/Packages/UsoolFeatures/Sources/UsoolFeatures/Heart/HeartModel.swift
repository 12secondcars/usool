import Foundation
import Observation
import UsoolContent
import UsoolData

/// The Heart tab (G3-16, PRD 6.15, frame 10). The page is the pack's; the four states of the heart are a check-in:
/// choosing one opens it and saves it for the user (`HeartCheckin`), choosing it again closes it. Nothing is scored
/// and no history is shown, so the page opens with none chosen.
@MainActor
@Observable
final class HeartModel {
    struct State: Identifiable {
        let kind: UsoolData.HeartState
        let content: UsoolContent.HeartState
        var id: UsoolData.HeartState { kind }
    }

    /// The stored kinds, in the frame's order of the four states.
    static let kinds: [UsoolData.HeartState] = [.obey, .slip, .ease, .hardship]

    let page: HeartFile
    let states: [State]
    private(set) var selected: UsoolData.HeartState?

    private let checkins: HeartCheckinRepository
    private let now: () -> Date

    init(page: HeartFile, checkins: HeartCheckinRepository, now: @escaping () -> Date) {
        self.page = page
        states = zip(Self.kinds, page.states).map { State(kind: $0, content: $1) }
        self.checkins = checkins
        self.now = now
    }

    /// Opens and saves `kind`, or closes it when it is already open (saving nothing).
    func choose(_ kind: UsoolData.HeartState) async {
        guard selected != kind else {
            selected = nil
            return
        }
        selected = kind
        try? await checkins.record(kind, at: now())
    }
}
