import Foundation
import Testing
import UsoolContent
import UsoolData
import UsoolDomain
@testable import UsoolFeatures

// G3-06: the Path (PRD §6.4). Every count and order is read from the pack, never typed.

@MainActor
@Suite("PathModel")
struct PathModelTests {
    private static let date = Date(timeIntervalSince1970: 1_796_000_000)

    private func settings() -> SettingsRepository {
        SettingsRepository(defaults: UserDefaults(suiteName: "usool.test.\(UUID().uuidString)")!)
    }

    @Test func theStagesAndLessonsAreThePacksInPathOrder() throws {
        let store = try PackFixture.store()
        let settings = settings()
        settings.pathFilter = PathLayout.Filter.all.rawValue
        let model = PathModel(store: store, settings: settings)
        #expect(model.view.sections.map(\.stageId) == store.stages.map(\.id))
        #expect(model.view.total == store.lessons.count)
        for section in model.view.sections {
            #expect(section.rows.map(\.lessonId) == store.lessons(inStage: section.stageId).map(\.id))
        }
    }

    @Test func essentialsFirstShowsOnlyEssentialLessons() throws {
        let store = try PackFixture.store()
        let settings = settings()
        settings.pathFilter = PathLayout.Filter.essentials.rawValue
        let model = PathModel(store: store, settings: settings)
        let shown = model.view.sections.flatMap(\.rows).map(\.lessonId)
        #expect(shown == store.lessons.filter(\.essential).map(\.id).filter(Set(shown).contains))
        #expect(Set(shown) == Set(store.lessons.filter(\.essential).map(\.id)))
    }

    @Test func choosingAFilterIsSaved() throws {
        let settings = settings()
        settings.pathFilter = PathLayout.Filter.all.rawValue
        let model = PathModel(store: try PackFixture.store(), settings: settings)
        model.select(.essentials)
        #expect(model.filter == .essentials)
        #expect(settings.pathFilter == PathLayout.Filter.essentials.rawValue)
        #expect(PathModel(store: try PackFixture.store(), settings: settings).filter == .essentials)
    }

    @Test func progressMarksRowsAndCountsThem() async throws {
        let store = try PackFixture.store()
        let settings = settings()
        settings.pathFilter = PathLayout.Filter.all.rawValue
        let repository = LessonProgressRepository(container: try UsoolModelContainer.inMemory())
        let first = try #require(store.lessons.first)
        let second = try #require(store.lessons.dropFirst().first)
        try await repository.complete(lessonId: first.id, contentVersion: store.version, at: Self.date)
        try await repository.start(lessonId: second.id, contentVersion: store.version, at: Self.date)
        let model = PathModel(store: store, settings: settings)
        await model.reload(from: repository)
        #expect(model.view.completed == 1)
        let rows = model.view.sections.flatMap(\.rows)
        #expect(rows.first { $0.lessonId == first.id }?.mark == .done)
        #expect(rows.first { $0.lessonId == second.id }?.mark == .current)
    }

    @Test func everyStageStartsOpenAndCanBeClosed() throws {
        let store = try PackFixture.store()
        let model = PathModel(store: store, settings: settings())
        let id = try #require(store.stages.first?.id)
        #expect(model.isExpanded(id))
        model.setExpanded(false, stage: id)
        #expect(!model.isExpanded(id))
        model.setExpanded(true, stage: id)
        #expect(model.isExpanded(id))
    }

    @Test func welcomeSetsTheFilterForTheStartingPoint() {
        let model = WelcomeModel()
        #expect(model.pathFilter == .essentials)
        model.startPoint = .months
        #expect(model.pathFilter == .all)
        model.startPoint = .refresh
        #expect(model.pathFilter == .all)
    }
}

@Suite("PathContent")
struct PathContentTests {
    @Test func everyStringResolvesFromTheCatalog() throws {
        let content = PathContent(copy: try CatalogFixture.copy())
        let pairs: [(String, String)] = [
            (content.title, "path.title"), (content.intro, "path.intro"), (content.filterAll, "path.filter.all"),
            (content.filterEssentials, "path.filter.essentials"), (content.essential, "path.essential"),
        ]
        for (value, key) in pairs {
            #expect(value == CatalogFixture.value(of: key), "\(key)")
        }
    }

    @Test func theProgressLineFillsInBothCounts() throws {
        let content = PathContent(copy: try CatalogFixture.copy())
        let template = try #require(CatalogFixture.value(of: "path.progress"))
        let expected = template.replacingOccurrences(of: "{done}", with: "3")
            .replacingOccurrences(of: "{total}", with: "\(try PackFixture.store().lessons.count)")
        #expect(content.progress(done: 3, total: try PackFixture.store().lessons.count) == expected)
    }

    @Test func theFilterLabelsFollowTheDomainsOrder() throws {
        let content = PathContent(copy: try CatalogFixture.copy())
        #expect(content.filters.map(\.id) == PathLayout.Filter.allCases)
    }
}
