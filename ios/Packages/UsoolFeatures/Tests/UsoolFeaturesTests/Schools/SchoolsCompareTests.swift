import Foundation
import Testing
import UsoolContent
import UsoolDomain
import UsoolUI
@testable import UsoolFeatures

// G3-14, Schools compared (PRD 6.13, frames 13 and 13b): the filter opens on the user's school, shows only the rows
// that include the chosen school, and the summary line counts the page's differences. Counts come from the pack.

@MainActor
@Suite("Schools compared")
struct SchoolsCompareTests {
    private func model(part: Int = 1, school: SchoolOfLaw = .unsure) throws -> SchoolsCompareModel {
        try #require(SchoolsCompareModel(part: part, store: try PackFixture.store(), school: school))
    }

    private func content() throws -> SchoolsCompareContent {
        SchoolsCompareContent(copy: try CatalogFixture.copy())
    }

    private func issueCount(_ part: Int) throws -> Int {
        let page = try #require(try PackFixture.store().pack.schoolsCompared.parts.first { $0.part == part })
        return page.groups.reduce(0) { $0 + $1.issues.count }
    }

    @Test("The filter opens on the user's school, or on all four when they are unsure")
    func filterOpensOnTheUsersSchool() throws {
        #expect(try model(school: .hanafi).filter == .hanafi)
        #expect(try model(school: .shafii).filter == .shafii)
        #expect(try model(school: .unsure).filter == .all)
    }

    @Test("All four shows every row of every issue, with each row's own schools")
    func allFourShowsEveryRow() throws {
        let model = try model()
        let page = try #require(try PackFixture.store().pack.schoolsCompared.parts.first { $0.part == 1 })
        #expect(model.groups.map(\.title) == page.groups.map(\.title))
        let shown = model.groups.flatMap(\.issues).flatMap(\.rows)
        let source = page.groups.flatMap(\.issues).flatMap(\.rows).map {
            UsoolUI.SchoolDiffRow(schools: $0.schools.map(BlockPresentation.school), text: $0.text)
        }
        #expect(shown == source)
    }

    @Test("One school shows only the rows that include it, each tagged with that school alone", arguments: [
        SchoolFilterChoice.hanafi, .maliki, .shafii, .hanbali,
    ])
    func oneSchoolShowsItsRowsOnly(_ choice: SchoolFilterChoice) throws {
        let model = try model()
        model.filter = choice
        let school = try #require(SchoolsCompareModel.school(for: choice))
        for issue in model.groups.flatMap(\.issues) {
            #expect(issue.rows.count == 1, "\(issue.topic) shows one ruling for the school")
            #expect(issue.rows.allSatisfy { $0.schools == [school] }, "\(issue.topic)")
        }
        #expect(model.groups.flatMap(\.issues).count == (try issueCount(1)))
    }

    @Test("The summary counts the page's differences, for all four or for one school")
    func summary() throws {
        let model = try model(part: 2)
        let count = try issueCount(2)
        let content = try content()
        #expect(content.summary(filter: .all, count: count) == "\(count) differences on this page.")
        #expect(model.issueCount == count)
        #expect(
            content.summary(filter: .maliki, count: count)
                == "Showing the Maliki ruling for each of the \(count) differences."
        )
    }

    @Test("Part 1 links on to part 2, and part 2 back to the Path")
    func links() throws {
        #expect(try model(part: 1).link == .schoolsCompare(2))
        #expect(try model(part: 2).link == .path)
        #expect(LessonLink("path") == .path)
        #expect(LessonLink.path.rawValue == "path")
    }

    @Test("A part the pack does not have opens nothing")
    func unknownPart() throws {
        #expect(SchoolsCompareModel(part: 9, store: try PackFixture.store(), school: .maliki) == nil)
    }

    @Test("The header and filter words come from the catalog")
    func words() throws {
        let content = try content()
        #expect(content.back == "Back")
        #expect(content.kicker == "Reference")
        #expect(content.filterLabel == "Show rulings for")
        #expect(content.labels.all == "All four")
        #expect(content.labels.shafii == "Shafiʿi")
    }
}
