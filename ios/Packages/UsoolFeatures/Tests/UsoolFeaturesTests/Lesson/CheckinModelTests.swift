import Foundation
import Testing
import UsoolContent
import UsoolData
import UsoolDomain
@testable import UsoolFeatures

// G3-08: the check-in (PRD §6.6, QA CI-1 to CI-4). The reducer decides; the model adds the pack's questions, saves
// each finished attempt, and picks the results' next lesson the way Today's Continue does.

@MainActor
@Suite("CheckinModel")
struct CheckinModelTests {
    private nonisolated static let date = Date(timeIntervalSince1970: 1_796_000_000)

    @MainActor
    private struct Fixture {
        let store: ContentStore
        let attempts: CheckinRepository
        let progress: LessonProgressRepository

        init() throws {
            store = try PackFixture.store()
            let container = try UsoolModelContainer.inMemory()
            attempts = CheckinRepository(container: container)
            progress = LessonProgressRepository(container: container)
        }

        func model(_ lessonId: String = "1.3", startPoint: PathProgress.StartPoint = .new) throws -> CheckinModel {
            try #require(CheckinModel(
                lessonId: lessonId, store: store, attempts: attempts, progress: progress, startPoint: startPoint
            ))
        }
    }

    /// The question's right answer and one wrong one, from the pack.
    private func answers(_ model: CheckinModel) throws -> (right: Int, wrong: Int) {
        let question = try #require(model.question)
        return (question.answer, (question.answer + 1) % question.options.count)
    }

    @Test func aLessonWithoutACheckInHasNoModel() throws {
        let fixture = try Fixture()
        #expect(CheckinModel(
            lessonId: "1.1", store: fixture.store, attempts: fixture.attempts, progress: fixture.progress,
            startPoint: .new
        ) == nil)
    }

    @Test func ci1RightWrongRightScoresTwoOfThree() async throws {
        let model = try Fixture().model()
        #expect(model.total == 3)
        #expect(model.question?.prompt == model.checkIn.questions[0].prompt)
        model.pick(try answers(model).right)
        #expect(model.verdict == .correct)
        #expect(model.reveal?.selectedIndex == model.reveal?.correctIndex)
        await model.next(at: Self.date)
        let wrong = try answers(model).wrong
        model.pick(wrong)
        #expect(model.verdict == .wrong)
        #expect(model.reveal?.selectedIndex == wrong)
        await model.next(at: Self.date)
        model.pick(try answers(model).right)
        await model.next(at: Self.date)
        #expect(model.isFinished)
        #expect(model.score == 2)
    }

    @Test func ci2ASecondPickIsIgnored() throws {
        let model = try Fixture().model()
        let (right, wrong) = try answers(model)
        model.pick(wrong)
        model.pick(right)
        #expect(model.reveal?.selectedIndex == wrong)
        #expect(model.score == 0)
    }

    @Test func ci3TryAgainStartsOver() async throws {
        let model = try Fixture().model()
        for _ in 0..<3 {
            model.pick(try answers(model).right)
            await model.next(at: Self.date)
        }
        model.tryAgain()
        #expect(model.index == 0)
        #expect(model.reveal == nil)
        #expect(model.score == 0)
        #expect(!model.isFinished)
    }

    @Test func ci4TheLastQuestionsButtonSeesTheResults() async throws {
        let model = try Fixture().model()
        #expect(model.button == nil, "no button before answering")
        model.pick(0)
        #expect(model.button == .nextQuestion)
        await model.next(at: Self.date)
        model.pick(0)
        await model.next(at: Self.date)
        model.pick(0)
        #expect(model.button == .seeResults)
    }

    @Test func eachFinishedAttemptIsSavedWithItsAnswers() async throws {
        let fixture = try Fixture()
        let model = try fixture.model()
        var picks: [Int] = []
        for _ in 0..<3 {
            let pick = try answers(model).wrong
            picks.append(pick)
            model.pick(pick)
            await model.next(at: Self.date)
        }
        model.tryAgain()
        for _ in 0..<3 {
            model.pick(try answers(model).right)
            await model.next(at: Self.date)
        }
        let saved = await fixture.attempts.attempts(for: "1.3")
        #expect(saved.map(\.attemptNo) == [1, 2])
        #expect(saved.map(\.score) == [0, 3])
        #expect(saved.first?.answers == picks)
        #expect(saved.allSatisfy { $0.total == 3 && $0.createdAt == Self.date })
    }

    @Test func nothingIsSavedBeforeTheResults() async throws {
        let fixture = try Fixture()
        let model = try fixture.model()
        model.pick(0)
        await model.next(at: Self.date)
        model.tryAgain()
        #expect(await fixture.attempts.attempts(for: "1.3").isEmpty)
    }

    @Test func twoOrThreeRightShowsThePassMessageAndFewerTheGentleOne() throws {
        let model = try Fixture().model()
        #expect(model.usesPassMessage(score: 3))
        #expect(model.usesPassMessage(score: 2))
        #expect(!model.usesPassMessage(score: 1))
        #expect(!model.usesPassMessage(score: 0))
    }

    @Test func theResultsGoOnToTheReadersNextLessonAsTodaysContinueWould() async throws {
        let fixture = try Fixture()
        try await fixture.progress.complete(lessonId: "1.3", contentVersion: "1", at: Self.date)
        let model = try fixture.model(startPoint: .new)
        await model.loadNext()
        #expect(model.nextLesson?.id == PathProgress.essentialsOrder.first)
        try await fixture.progress.complete(lessonId: "3.3", contentVersion: "1", at: Self.date)
        await model.loadNext()
        #expect(model.nextLesson?.id == "3.5")
        let refresh = try fixture.model(startPoint: .refresh)
        await refresh.loadNext()
        #expect(refresh.nextLesson?.id == "1.1")
    }

    @Test func withEveryLessonCompleteThereIsNoNextLesson() async throws {
        let fixture = try Fixture()
        for lesson in fixture.store.lessons {
            try await fixture.progress.complete(lessonId: lesson.id, contentVersion: "1", at: Self.date)
        }
        let model = try fixture.model()
        await model.loadNext()
        #expect(model.nextLesson == nil)
    }
}

@MainActor
@Suite("CheckinContent")
struct CheckinContentTests {
    @Test func theCounterVerdictsAndButtonsAreTheFramesWords() throws {
        let content = CheckinContent(copy: try CatalogFixture.copy())
        #expect(content.counter(1, of: 3) == "1 / 3")
        #expect(content.verdict(.correct) == "That’s right.")
        #expect(content.verdict(.wrong) == "Not quite. Here’s why:")
        #expect(content.button(.nextQuestion) == "Next question")
        #expect(content.button(.seeResults) == "See results")
        #expect(content.next(title: "The testimony of faith") == "Next: The testimony of faith")
        #expect(content.message(passes: true, passMessage: "Alhamdulillah.") == "Alhamdulillah.")
        #expect(content.message(passes: false, passMessage: "Alhamdulillah.").hasPrefix("Good start."))
    }
}
