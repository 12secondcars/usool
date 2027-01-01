import Foundation
import Testing
import UsoolContent
import UsoolData
@testable import UsoolFeatures

// G3-16, the Heart tab (PRD 6.15, frame 10): the page is the pack's, and the four states are a check-in. Choosing
// one opens it and saves it for the user; nothing is scored and no history is shown, so the page opens with none
// chosen.

@MainActor
@Suite("Heart")
struct HeartTests {
    nonisolated private static let now = Date(timeIntervalSince1970: 1_795_953_600)

    private func model() throws -> (HeartModel, HeartCheckinRepository) {
        let repository = HeartCheckinRepository(container: try UsoolModelContainer.inMemory())
        let page = try PackFixture.store().pack.heart
        return (HeartModel(page: page, checkins: repository, now: { Self.now }), repository)
    }

    @Test("The four states map, in the frame's order, to obey, slip, ease and hardship")
    func statesInOrder() throws {
        let (model, _) = try model()
        #expect(model.states.map(\.kind) == [.obey, .slip, .ease, .hardship])
        #expect(model.states.map(\.content.when) == (try PackFixture.store().pack.heart.states.map(\.when)))
    }

    @Test("The page opens with no state chosen: no history is shown")
    func opensWithNone() async throws {
        let (model, repository) = try model()
        try await repository.record(.slip, at: Self.now.addingTimeInterval(-60))
        #expect(model.selected == nil)
    }

    @Test("Choosing a state opens it and saves it with the time")
    func choosingSaves() async throws {
        let (model, repository) = try model()
        await model.choose(.ease)
        #expect(model.selected == .ease)
        let saved = await repository.all()
        #expect(saved.map(\.state) == [.ease])
        #expect(saved.map(\.createdAt) == [Self.now])
    }

    @Test("Choosing the open state again closes it and saves nothing more")
    func choosingAgainCloses() async throws {
        let (model, repository) = try model()
        await model.choose(.obey)
        await model.choose(.obey)
        #expect(model.selected == nil)
        #expect(await repository.all().count == 1)
    }

    @Test("Choosing another state moves the selection and saves that one too")
    func choosingAnother() async throws {
        let repository = HeartCheckinRepository(container: try UsoolModelContainer.inMemory())
        var minutes = 0.0
        let model = HeartModel(page: try PackFixture.store().pack.heart, checkins: repository) {
            minutes += 1
            return Self.now.addingTimeInterval(minutes * 60)
        }
        await model.choose(.obey)
        await model.choose(.hardship)
        #expect(model.selected == .hardship)
        #expect(await repository.all().map(\.state) == [.hardship, .obey])
    }

    @Test("The link at the foot opens the first lesson of stage 4")
    func link() throws {
        let (model, _) = try model()
        #expect(LessonLink(model.page.link.destination) == .lesson("4.1"))
    }
}
