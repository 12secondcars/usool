import Foundation
import Testing
import UsoolContent
import UsoolPlatform
import UsoolUI
@testable import UsoolFeatures

// G3-10: Large steps (PRD 6.8): the prayer walkthrough's twelve steps one per screen, the screen kept awake under its
// own holder, and the words of the "pray now" bridge (10 Onboarding §3.1).

@MainActor
@Suite("LargeSteps")
struct LargeStepsTests {
    private func steps(_ lessonId: String) throws -> [LargeStep] {
        let store = try PackFixture.store()
        return LargeStep.steps(of: try #require(store.lesson(id: lessonId)))
    }

    @Test func thePrayerHasTwelveStepsInOrderWithThePacksLabels() throws {
        let prayer = try steps("3.5")
        #expect(prayer.count == 12)
        #expect(prayer.first?.label == "Step 1 of 12 · Standing")
        #expect(prayer.first?.title == "Enter the prayer")
        #expect(prayer.map(\.label).enumerated().allSatisfy { $1.hasPrefix("Step \($0 + 1) of 12") })
    }

    @Test("Al-Fatihah and al-Ikhlas come from the pack unchanged")
    func theRecitationsAreThePacks() throws {
        let store = try PackFixture.store()
        let lesson = try #require(store.lesson(id: "3.5"))
        let packPhrases = lesson.blocks.flatMap { block -> [String] in
            guard case let .steps(steps) = block else { return [] }
            return steps.steps.compactMap { $0.phrase?.arabic }
        }
        let shown = try steps("3.5").flatMap { $0.phrases.map(\.arabic) }
        for arabic in packPhrases {
            #expect(shown.contains(arabic))
        }
    }

    @Test func onlyThePrayerWalkthroughHasLargeSteps() throws {
        #expect(try steps("3.3").isEmpty)
        #expect(try steps("1.1").isEmpty)
    }

    @Test func theScreenStaysAwakeUnderTheLargeStepsHolder() throws {
        let timer = RecordingIdleTimer()
        let model = GuideModel(steps: try steps("3.5"), timer: timer, holder: .largeSteps)
        model.begin()
        #expect(timer.activeHolders == [.largeSteps])
        model.end()
        #expect(timer.activeHolders.isEmpty)
    }

    @Test func theBridgeNamesThePrayer() throws {
        let content = LargeStepsContent(copy: try CatalogFixture.copy())
        #expect(content.bridge(prayer: "ʿAsr").hasPrefix("It's ʿAsr time now. Ready to pray it?"))
        #expect(content.markPrayed(prayer: "ʿAsr") == "Mark ʿAsr as prayed")
        #expect(content.open == "Large steps")
        #expect(content.prayWithGuide == "Pray with the guide")
        #expect(content.later == "Later")
    }
}
