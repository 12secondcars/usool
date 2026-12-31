import Foundation
import Testing
import UsoolContent
import UsoolPlatform
import UsoolUI
@testable import UsoolFeatures

// G3-09: guide mode (PRD 6.7, "Step through it"): a guide lesson's steps one per screen, the screen kept awake while
// it is open and put back when it closes.

@MainActor
@Suite("GuideModel")
struct GuideModelTests {
    private func steps(_ lessonId: String) throws -> [GuideStep] {
        let store = try PackFixture.store()
        return GuideStep.steps(of: try #require(store.lesson(id: lessonId)))
    }

    @Test func wuduHasNineStepsWithTheirCountsAndTags() throws {
        let wudu = try steps("3.3")
        #expect(wudu.map(\.number) == Array(1...9))
        #expect(wudu.map(\.title) == ["Intention", "Hands", "Mouth", "Nose", "Face", "Arms", "Head", "Ears", "Feet"])
        let essential: [StepLevel?] = [.essential]
        let recommended: [StepLevel?] = [.recommended]
        #expect(wudu.map(\.level) == essential + recommended + recommended + recommended + essential + essential
            + essential + recommended + essential)
        #expect(wudu.map(\.count) == [
            "Once", "3 times", "3 times", "3 times", "3 times", "3 times", "Once", "Once", "3 times",
        ])
        #expect(wudu.allSatisfy { !$0.text.isEmpty })
    }

    @Test func onlyGuideLessonsHaveGuideSteps() throws {
        #expect(try !steps("3.4").isEmpty, "ghusl is a guide too")
        #expect(try steps("1.1").isEmpty)
        #expect(try steps("3.5").isEmpty, "the prayer has its own large steps (G3-10)")
    }

    @Test func nextAndPreviousStayWithinTheSteps() throws {
        let model = GuideModel(steps: try steps("3.3"), timer: RecordingIdleTimer())
        #expect(model.index == 0)
        #expect(model.isFirst)
        model.previous()
        #expect(model.index == 0)
        for _ in 0..<20 { model.next() }
        #expect(model.index == 8)
        #expect(model.isLast)
        model.previous()
        #expect(model.index == 7)
        #expect(model.position == (8, 9))
    }

    @Test func theScreenStaysAwakeOnlyWhileGuideModeIsOpen() throws {
        let timer = RecordingIdleTimer()
        let model = GuideModel(steps: try steps("3.3"), timer: timer)
        #expect(timer.activeHolders.isEmpty)
        model.begin()
        model.begin()
        #expect(timer.activeHolders == [.guideMode])
        model.end()
        #expect(timer.activeHolders.isEmpty, "one close puts the screen back, however often it began")
        model.end()
        #expect(timer.activeHolders.isEmpty)
    }

    @Test func droppingTheModelPutsTheScreenBack() throws {
        let timer = RecordingIdleTimer()
        var model: GuideModel? = GuideModel(steps: try steps("3.3"), timer: timer)
        model?.begin()
        #expect(timer.activeHolders == [.guideMode])
        model = nil
        #expect(timer.activeHolders.isEmpty)
    }

    @Test func theWordsComeFromTheCatalog() throws {
        let content = GuideContent(copy: try CatalogFixture.copy())
        #expect(content.start == "Step through it")
        #expect(content.position(3, of: 9) == "Step 3 of 9")
        #expect(content.next == "Next step")
        #expect(content.previous == "Previous step")
        #expect(content.finish == "Done")
        #expect(content.close == "Close step by step")
    }
}
