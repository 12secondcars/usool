import SwiftUI
import Testing
import UsoolContent
import UsoolUI
@testable import UsoolFeatures

/// Pins how many steps of the pack each component draws. `UsoolUI`'s `ContentSteps` reads the lesson files itself to
/// find the real titles its width and line tests use, and applies a copy of the renderer's rule (`drawnBy`); it
/// asserts the same two counts. If the pack, the rule or the copy drifts, one of the two tests fails.
@MainActor
@Suite("G2-53 which component draws a step")
struct StepComponentCountTests {
    private struct Counts: Equatable {
        var stepCard = 0
        var prayerStep = 0
    }

    private func counts() throws -> Counts {
        let store = try PackFixture.store()
        var counts = Counts()
        for lesson in store.lessons {
            let treatment: BlockTreatment = lesson.template == .prayerSteps ? .prayer : .standard
            for block in lesson.blocks {
                guard case let .steps(_, steps) = BlockPresentation(block) else { continue }
                for step in steps {
                    if LessonBlockView<EmptyView>.drawsPrayerStep(step, treatment: treatment) {
                        counts.prayerStep += 1
                    } else {
                        counts.stepCard += 1
                    }
                }
            }
        }
        return counts
    }

    @Test("65 steps are drawn by StepCard and 12 by PrayerStep")
    func theCountsTheTitleTestsRelyOn() throws {
        let counts = try counts()
        #expect(counts == Counts(stepCard: 65, prayerStep: 12), "\(counts)")
    }
}
