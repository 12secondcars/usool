import Testing
@testable import UsoolDomain

private typealias Fixture = PathStagesFixture

@Suite("Path view")
struct PathViewTests {
    @Test("All lessons: seven stages and 49 rows in Path order")
    func allLessons() {
        let model = PathView.build(stages: Fixture.stages, progress: [:], filter: .all)
        #expect(model.sections.map(\.stageId) == ["1", "2", "3", "4", "5", "6", "7"])
        #expect(model.sections.flatMap(\.rows).map(\.lessonId) == Fixture.pathOrder)
        #expect(model.total == 49)
        #expect(model.completed == 0)
        #expect(model.sections.map(\.total) == [4, 8, 13, 5, 7, 4, 8])
    }

    @Test("PG-3: Essentials first shows exactly the 12 essentials, grouped by stage, hiding stages with none")
    func essentialsFilter() {
        let model = PathView.build(stages: Fixture.stages, progress: [:], filter: .essentials)
        #expect(model.sections.map(\.stageId) == ["1", "2", "3", "5", "6", "7"])
        let rows = model.sections.flatMap(\.rows)
        #expect(rows.count == 12)
        #expect(Set(rows.map(\.lessonId)) == Fixture.essentials)
        #expect(rows.allSatisfy { $0.isEssential })
        #expect(rows.map(\.lessonId) == Fixture.pathOrder.filter { Fixture.essentials.contains($0) })
        #expect(model.sections.first { $0.stageId == "3" }?.rows.map(\.lessonId) == ["3.2", "3.3", "3.4", "3.5", "3.7"])
        // Counts stay over the whole stage and the whole Path, as in the prototype.
        #expect(model.total == 49)
        #expect(model.sections.first { $0.stageId == "3" }?.total == 13)
    }

    @Test("PG-4: stage badge is none, partial or complete", arguments: [
        ([String](), PathView.Badge.none),
        (["4.1"], .partial),
        (["4.1", "4.2", "4.3", "4.4"], .partial),
        (["4.1", "4.2", "4.3", "4.4", "4.5"], .complete),
    ])
    func badges(_ completed: [String], _ expected: PathView.Badge) {
        let progress = Fixture.statuses(completed, .completed)
        let model = PathView.build(stages: Fixture.stages, progress: progress, filter: .all)
        let heart = model.sections.first { $0.stageId == "4" }
        #expect(heart?.badge == expected)
        #expect(heart?.completed == completed.count)
        #expect(heart?.percent == PathProgress.percent(completed: completed.count, of: 5))
    }

    @Test("PG-4: in progress alone does not change the badge; an empty stage has no badge")
    func badgeEdges() {
        let model = PathView.build(stages: Fixture.stages, progress: ["4.1": .inProgress], filter: .all)
        #expect(model.sections.first { $0.stageId == "4" }?.badge == PathView.Badge.none)
        #expect(PathView.badge(completed: 0, total: 0) == .none)
        #expect(PathView.badge(completed: 3, total: 3) == .complete)
    }

    @Test("Rows: tick when completed, ring when in progress, nothing otherwise")
    func rowMarks() {
        let progress: [String: PathProgress.LessonStatus] = ["3.2": .completed, "3.3": .inProgress, "3.4": .notStarted]
        let rows = PathView.build(stages: Fixture.stages, progress: progress, filter: .all).sections[2].rows
        #expect(rows[1].mark == .done)
        #expect(rows[2].mark == .current)
        #expect(rows[3].mark == .notStarted)
        #expect(rows[0].mark == .notStarted)
        #expect(rows[2].isEssential)
        #expect(rows[0].isEssential == false)
    }

    @Test("Header counts completed lessons out of all of them")
    func header() {
        let progress = Fixture.statuses(["1.1", "1.2", "2.1", "3.3"], .completed)
        let model = PathView.build(stages: Fixture.stages, progress: progress, filter: .essentials)
        #expect(model.completed == 4)
        #expect(model.total == 49)
    }

    @Test("Empty Path: no sections and 0 of 0")
    func emptyPath() {
        let model = PathView.build(stages: [], progress: ["1.1": .completed], filter: .all)
        #expect(model.sections.isEmpty)
        #expect(model.completed == 0)
        #expect(model.total == 0)
    }

    @Test("Default filter: new starts on Essentials first, others on All lessons", arguments: [
        (PathProgress.StartPoint.new, PathView.Filter.essentials), (.months, .all), (.refresh, .all),
    ])
    func defaultFilter(_ start: PathProgress.StartPoint, _ expected: PathView.Filter) {
        #expect(PathView.defaultFilter(for: start) == expected)
    }
}
