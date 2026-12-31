import Foundation
import Testing
import UsoolContent
import UsoolData
import UsoolDomain
@testable import UsoolFeatures

// G3-05: Today (PRD §6.3), first slice: Continue, the three dimensions and the daily remembrance. Every lesson,
// stage and count comes from the pack and the store.

@MainActor
@Suite("TodayModel")
struct TodayModelTests {
    private nonisolated static let date = Date(timeIntervalSince1970: 1_796_000_000)

    @Test func continueIsTheFirstLessonInTheUsersOrder() throws {
        let store = try PackFixture.store()
        for start in PathProgress.StartPoint.allCases {
            let model = TodayModel(store: store, startPoint: start)
            let expected = PathProgress.order(model.snapshot).first
            #expect(model.continueLesson?.lessonId == expected)
        }
        #expect(TodayModel(store: store, startPoint: .new).continueLesson?.lessonId == "3.3")
        #expect(TodayModel(store: store, startPoint: .refresh).continueLesson?.lessonId == store.lessons.first?.id)
    }

    @Test func continueCarriesTheLessonsStagePlaceAndLength() throws {
        let store = try PackFixture.store()
        let model = TodayModel(store: store, startPoint: .new)
        let card = try #require(model.continueLesson)
        let lesson = try #require(store.lesson(id: card.lessonId))
        let stage = try #require(store.stage(forLesson: lesson))
        #expect(card.title == lesson.title)
        #expect(card.stageNumber == stage.num)
        #expect(card.stageTitle == stage.title)
        #expect(card.isEssential == lesson.essential)
        #expect(card.position == lesson.order)
        #expect(card.count == store.lessons(inStage: stage.id).count)
        #expect(card.minutes == lesson.minutes)
        #expect(card.progress == 0)
    }

    @Test func stepsAreCountedOnlyForLessonsWithSteps() throws {
        let store = try PackFixture.store()
        let wuduLesson = try #require(store.lesson(id: "3.3"))
        let wudu = try #require(TodayModel.Continue(lesson: wuduLesson, store: store))
        #expect(wudu.steps == 9, "PRD §6.7: nine wudu steps")
        let firstLesson = try #require(store.lesson(id: "1.1"))
        let first = try #require(TodayModel.Continue(lesson: firstLesson, store: store))
        #expect(first.steps == nil)
    }

    @Test func anInProgressLessonComesFirstAndShowsHowFarAlongItIs() async throws {
        let store = try PackFixture.store()
        let repository = LessonProgressRepository(container: try UsoolModelContainer.inMemory())
        let lesson = try #require(store.lesson(id: "2.1"))
        let middle = try #require(lesson.blocks.dropLast().last?.id)
        try await repository.start(lessonId: lesson.id, contentVersion: lesson.contentVersion, at: Self.date)
        try await repository.setLastBlock(middle, lessonId: lesson.id)
        let model = TodayModel(store: store, startPoint: .new)
        await model.reload(progress: repository)
        let card = try #require(model.continueLesson)
        #expect(card.lessonId == "2.1")
        let blocks = lesson.blocks.count
        #expect(card.progress == Double(blocks - 1) / Double(blocks))
    }

    @Test func everyLessonDoneLeavesNoContinueCard() async throws {
        let store = try PackFixture.store()
        let repository = LessonProgressRepository(container: try UsoolModelContainer.inMemory())
        for lesson in store.lessons {
            try await repository.complete(lessonId: lesson.id, contentVersion: lesson.contentVersion, at: Self.date)
        }
        let model = TodayModel(store: store, startPoint: .months)
        await model.reload(progress: repository)
        #expect(model.continueLesson == nil)
        #expect(model.dimensions.allSatisfy { $0.percent == 100 })
    }

    @Test func theDimensionsAreIslamImanIhsanFromCompletedLessons() async throws {
        let store = try PackFixture.store()
        let repository = LessonProgressRepository(container: try UsoolModelContainer.inMemory())
        let lesson = try #require(store.lessons(inStage: "4").first)
        try await repository.complete(lessonId: lesson.id, contentVersion: lesson.contentVersion, at: Self.date)
        let model = TodayModel(store: store, startPoint: .months)
        #expect(model.dimensions.map(\.dimension) == [.islam, .iman, .ihsan])
        #expect(model.dimensions.allSatisfy { $0.completed == 0 })
        await model.reload(progress: repository)
        let ihsan = try #require(model.dimensions.last)
        #expect(ihsan.completed == 1)
        #expect(ihsan.total == store.lessons(inStage: "4").count)
    }

    @Test func theCardsOpenThePacksDimensionsLessonAndPrayerWalkthrough() throws {
        let store = try PackFixture.store()
        let dimensions = try #require(store.lesson(id: PathProgress.dimensionsLessonId))
        #expect(dimensions.wordChips?.compactMap(\.wordId).contains("ihsan") == true)
        let model = TodayModel(store: store, startPoint: .new)
        let walkthrough = try #require(model.walkthroughLessonId.flatMap(store.lesson(id:)))
        #expect(walkthrough.template == .prayerSteps)
    }

    @Test func theCounterShowsTheDaysTotalAndWrapsAfterTen() async throws {
        let container = try UsoolModelContainer.inMemory()
        let clock = LocalClock(now: { Self.date }, calendar: .current, timeZone: .current)
        let dhikr = DhikrRepository(container: container, clock: clock)
        let model = TodayModel(store: try PackFixture.store(), startPoint: .new)
        await model.reload(dhikr: dhikr)
        #expect(model.dhikrCount == 0)
        for _ in 1...10 { await model.countBlessing(in: dhikr) }
        #expect(model.dhikrCount == 10)
        await model.countBlessing(in: dhikr)
        #expect(model.dhikrCount == 0, "the tap after 10 shows 0")
        let again = TodayModel(store: try PackFixture.store(), startPoint: .new)
        await again.reload(dhikr: dhikr)
        #expect(again.dhikrCount == 0, "the day's total is kept, 11 shows 0")
    }
}

@Suite("TodayContent")
struct TodayContentTests {
    @Test func theWordsAreTheCatalogs() throws {
        let content = TodayContent(copy: try CatalogFixture.copy())
        let pairs: [(String, String)] = [
            (content.title, "today.title"), (content.greeting, "today.greeting"),
            (content.replayTour, "today.replayTour"), (content.circle, "today.circle"),
            (content.nextPrayerKicker, "today.nextPrayerKicker"), (content.dimensionsTitle, "today.dimensionsTitle"),
            (content.dhikrKicker, "today.dhikrKicker"), (content.dhikrSalawat, "today.dhikrSalawat"),
            (content.noLocation.title, "empty.noLocation.title"), (content.noLocation.message, "empty.noLocation.body"),
            (content.noLocation.primaryTitle, "today.noLocation.useLocation"),
            (content.noLocation.secondaryTitle, "today.noLocation.chooseCity"),
        ]
        for (value, key) in pairs {
            #expect(value == CatalogFixture.value(of: key), "\(key)")
        }
    }

    @Test func theDimensionsHaveTheirNameAndSub() throws {
        let content = TodayContent(copy: try CatalogFixture.copy())
        for dimension in PathProgress.Dimension.allCases {
            let words = content.dimension(dimension)
            #expect(words.name == CatalogFixture.value(of: "today.\(dimension.rawValue).name"))
            #expect(words.sub == CatalogFixture.value(of: "today.\(dimension.rawValue).sub"))
        }
    }

    @Test func theContinueLinesJoinTheirPartsWithMiddleDots() throws {
        let content = TodayContent(copy: try CatalogFixture.copy())
        let wudu = TodayModel.Continue(
            lessonId: "3.3", title: "t", stageNumber: 3, stageTitle: "Worship", isEssential: true, position: 3,
            count: 13, steps: 9, minutes: 6, progress: 0
        )
        #expect(content.kicker(for: wudu) == "Continue · Stage 3 Worship")
        #expect(content.meta(for: wudu) == "Lesson 3 of 13 · 9 steps · about 6 min")
        let article = TodayModel.Continue(
            lessonId: "1.1", title: "t", stageNumber: 1, stageTitle: "Foundations", isEssential: false, position: 1,
            count: 6, steps: nil, minutes: 5, progress: 0
        )
        #expect(content.meta(for: article) == "Lesson 1 of 6 · about 5 min")
    }

    @Test func theCounterLabelIsTheSentenceBeforeItsCount() throws {
        let content = TodayContent(copy: try CatalogFixture.copy())
        let sentence = try #require(CatalogFixture.value(of: "today.dhikrA11y"))
        #expect(sentence.hasPrefix(content.dhikrLabel))
        #expect(content.dhikrLabel == "Count one blessing")
    }
}
