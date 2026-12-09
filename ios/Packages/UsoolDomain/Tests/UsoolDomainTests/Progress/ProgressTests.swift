import Foundation
import Testing
@testable import UsoolDomain

private typealias Fixture = PathStagesFixture

private func snapshot(
    _ statuses: [String: PathProgress.LessonStatus] = [:],
    start: PathProgress.StartPoint = .new,
    stages: [PathProgress.Stage] = Fixture.stages
) -> PathProgress.Snapshot {
    PathProgress.Snapshot(stages: stages, statuses: statuses, startPoint: start)
}

@Suite("Stage fixture matches content")
struct PathStagesFixtureTests {
    @Test("Stage membership equals content/stages.yaml")
    func membership() throws {
        let fromContent = try Fixture.stagesFromContent()
        #expect(fromContent.map(\.stage) == Fixture.lessonIdsByStage.map(\.stage))
        #expect(fromContent.map(\.lessons) == Fixture.lessonIdsByStage.map(\.lessons))
        #expect(fromContent.flatMap(\.lessons).count == 49)
    }

    @Test("Essential flags equal the lessons' front matter")
    func essentials() throws {
        let (essential, files) = try Fixture.essentialsFromContent()
        #expect(essential == Fixture.essentials)
        #expect(Fixture.essentials.count == 12)
        // Lessons still pending (1.1 and 1.2, G1-29) have no file yet; every other lesson does.
        #expect(Set(Fixture.pathOrder).subtracting(files).isSubset(of: ["1.1", "1.2"]))
    }
}

@Suite("Progress")
struct ProgressTests {
    // MARK: PG-1 dimensions

    @Test("PG-1: denominators 25 / 19 / 5 come from stage membership (Islam 3+6+7, Iman 1+2+5, Ihsan 4)")
    func denominators() {
        let scores = PathProgress.dimensions(snapshot())
        #expect(scores.map(\.dimension) == [.islam, .iman, .ihsan])
        #expect(scores.map(\.total) == [25, 19, 5])
        #expect(scores.map(\.completed) == [0, 0, 0])
        #expect(scores.map(\.percent) == [0, 0, 0])
        #expect(PathProgress.Dimension.islam.stageIds == ["3", "6", "7"])
        #expect(PathProgress.Dimension.iman.stageIds == ["1", "2", "5"])
        #expect(PathProgress.Dimension.ihsan.stageIds == ["4"])
    }

    @Test("PG-1: only completed lessons count, rounded to a whole percent")
    func percentages() {
        var statuses = Fixture.statuses(["4.1", "4.2", "4.3", "4.4", "4.5"], .completed)
        statuses["1.3"] = .completed
        statuses["3.3"] = .inProgress
        statuses["6.2"] = .completed
        statuses["9.9"] = .completed
        let scores = PathProgress.dimensions(snapshot(statuses))
        #expect(scores.map(\.completed) == [1, 1, 5])
        #expect(scores.map(\.percent) == [4, 5, 100])
    }

    @Test("PG-1: every lesson done is 100% in each dimension")
    func allDone() {
        let scores = PathProgress.dimensions(snapshot(Fixture.statuses(Fixture.pathOrder, .completed)))
        #expect(scores.map(\.percent) == [100, 100, 100])
        #expect(scores.map(\.completed) == [25, 19, 5])
    }

    @Test("Percent rounds half up and is 0 for an empty total", arguments: [
        (0, 0, 0), (1, 19, 5), (10, 19, 53), (1, 8, 13), (3, 13, 23), (5, 5, 100), (12, 25, 48), (0, 5, 0),
    ])
    func percentRounding(_ completed: Int, _ total: Int, _ expected: Int) {
        #expect(PathProgress.percent(completed: completed, of: total) == expected)
    }

    @Test("No stages means three empty dimensions")
    func noStages() {
        let scores = PathProgress.dimensions(snapshot(stages: []))
        #expect(scores.map(\.total) == [0, 0, 0])
        #expect(scores.map(\.percent) == [0, 0, 0])
    }

    // MARK: PG-2 continue lesson

    @Test("PG-2: with nothing started, new users begin with wudu; others with the first lesson on the Path",
          arguments: [(PathProgress.StartPoint.new, "3.3"), (.months, "1.1"), (.refresh, "1.1")])
    func freshStart(_ start: PathProgress.StartPoint, _ expected: String) {
        #expect(PathProgress.continueLesson(snapshot(start: start)) == expected)
    }

    @Test("PG-2: an in-progress lesson comes first, the first one in the user's order")
    func inProgressFirst() {
        let statuses: [String: PathProgress.LessonStatus] = ["2.3": .inProgress, "5.7": .inProgress, "3.3": .completed]
        #expect(PathProgress.continueLesson(snapshot(statuses, start: .new)) == "5.7")
        #expect(PathProgress.continueLesson(snapshot(statuses, start: .months)) == "2.3")
        #expect(PathProgress.continueLesson(snapshot(statuses, start: .refresh)) == "2.3")
    }

    @Test("PG-2: otherwise the next not-started lesson in Essentials order (new) or Path order")
    func nextNotStarted() {
        let firstTwo = Fixture.statuses(["3.3", "3.5"], .completed)
        #expect(PathProgress.continueLesson(snapshot(firstTwo, start: .new)) == "5.7")
        let stageOne = Fixture.statuses(["1.1", "1.2", "1.3", "1.4"], .completed)
        #expect(PathProgress.continueLesson(snapshot(stageOne, start: .months)) == "2.1")
        #expect(PathProgress.continueLesson(snapshot(stageOne, start: .new)) == "3.3")
    }

    @Test("PG-2: after the 12 Essentials, new users carry on in Path order")
    func afterEssentials() {
        let essentials = Fixture.statuses(Array(Fixture.essentials), .completed)
        #expect(PathProgress.continueLesson(snapshot(essentials, start: .new)) == "1.1")
        #expect(PathProgress.continueLesson(snapshot(essentials, start: .months)) == "1.1")
    }

    @Test("PG-2: nothing to continue when every lesson is done", arguments: PathProgress.StartPoint.allCases)
    func pathDone(_ start: PathProgress.StartPoint) {
        let done = Fixture.statuses(Fixture.pathOrder, .completed)
        #expect(PathProgress.continueLesson(snapshot(done, start: start)) == nil)
    }

    @Test("PG-2: statuses for lessons not on the Path are ignored")
    func staleIds() {
        #expect(PathProgress.continueLesson(snapshot(["9.9": .inProgress], start: .months)) == "1.1")
    }

    @Test("Essentials order is Onboarding §5.1 (wudu, prayer, surahs first), then the rest in Path order")
    func essentialsOrder() {
        let order = PathProgress.order(snapshot(start: .new))
        let onboardingPlan = ["3.3", "3.5", "5.7", "3.7", "3.2", "3.4", "1.3", "2.1", "2.2", "6.2", "7.2", "7.5"]
        #expect(Array(order.prefix(12)) == onboardingPlan)
        #expect(Array(order.dropFirst(12)) == Fixture.pathOrder.filter { !Fixture.essentials.contains($0) })
        #expect(Set(order) == Set(Fixture.pathOrder))
        #expect(order.count == 49)
        #expect(PathProgress.order(snapshot(start: .months)) == Fixture.pathOrder)
        #expect(PathProgress.order(snapshot(start: .refresh)) == Fixture.pathOrder)
    }

    @Test("Essentials order follows the content's flags if they change")
    func essentialsOrderIsDataDriven() {
        let stages = [
            PathProgress.Stage(id: "1", lessons: [
                .init(id: "1.1", isEssential: true),
                .init(id: "1.2", isEssential: false),
                .init(id: "1.3", isEssential: false),
            ]),
            PathProgress.Stage(id: "3", lessons: [
                .init(id: "3.2", isEssential: true),
                .init(id: "3.3", isEssential: true),
            ]),
        ]
        // 3.3 and 3.2 keep the listed order; 1.3 is no longer essential; 1.1 is new and comes after the listed ones.
        #expect(PathProgress.order(snapshot(start: .new, stages: stages)) == ["3.3", "3.2", "1.1", "1.2", "1.3"])
    }

    @Test("Unknown statuses default to not started")
    func statusDefault() {
        let state = snapshot(["1.3": .completed])
        #expect(state.status(of: "1.3") == .completed)
        #expect(state.status(of: "1.4") == .notStarted)
    }

    @Test("Raw values match the stored LessonProgress and Profile strings")
    func rawValues() {
        #expect(PathProgress.LessonStatus.allCases.map(\.rawValue) == ["notStarted", "inProgress", "completed"])
        #expect(PathProgress.StartPoint.allCases.map(\.rawValue) == ["new", "months", "refresh"])
        #expect(PathProgress.Dimension.allCases.map(\.rawValue) == ["islam", "iman", "ihsan"])
    }
}
