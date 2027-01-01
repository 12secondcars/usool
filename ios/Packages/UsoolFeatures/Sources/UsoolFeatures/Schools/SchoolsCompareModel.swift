import Foundation
import Observation
import UsoolContent
import UsoolDomain
import UsoolUI

/// One page of Schools compared (G3-14, PRD §6.13, frames 13 and 13b): the pack's groups of differences, filtered to
/// the chosen school. The filter opens on the user's own school (all four when they are unsure); with one school
/// chosen each difference shows only the ruling that includes it, tagged with that school alone, as the frame does.
@MainActor
@Observable
final class SchoolsCompareModel {
    struct Issue: Equatable, Identifiable {
        let topic: String
        let rows: [UsoolUI.SchoolDiffRow]
        var id: String { topic }
    }

    struct Group: Equatable, Identifiable {
        let title: String
        let issues: [Issue]
        var id: String { title }
    }

    let page: ComparePart
    var filter: SchoolFilterChoice

    init?(part: Int, store: ContentStore, school: SchoolOfLaw) {
        guard let page = store.pack.schoolsCompared.parts.first(where: { $0.part == part }) else { return nil }
        self.page = page
        filter = Self.choice(for: school)
    }

    /// The page's groups under the current filter.
    var groups: [Group] {
        let school = Self.school(for: filter)
        return page.groups.map { group in
            Group(title: group.title, issues: group.issues.map { issue in
                let rows = issue.rows.map {
                    UsoolUI.SchoolDiffRow(schools: $0.schools.map(BlockPresentation.school), text: $0.text)
                }
                guard let school else { return Issue(topic: issue.topic, rows: rows) }
                return Issue(
                    topic: issue.topic,
                    rows: rows.filter { $0.schools.contains(school) }
                        .map { UsoolUI.SchoolDiffRow(schools: [school], text: $0.text) }
                )
            })
        }
    }

    /// Every difference on the page, whatever the filter (the frame counts them all).
    var issueCount: Int { page.groups.reduce(0) { $0 + $1.issues.count } }

    /// Where the link at the foot of the page goes.
    var link: LessonLink { LessonLink(page.link.destination) }

    static func school(for choice: SchoolFilterChoice) -> TagSchool? {
        switch choice {
        case .all: nil
        case .hanafi: .hanafi
        case .maliki: .maliki
        case .shafii: .shafii
        case .hanbali: .hanbali
        }
    }

    private static func choice(for school: SchoolOfLaw) -> SchoolFilterChoice {
        switch school {
        case .hanafi: .hanafi
        case .maliki: .maliki
        case .shafii: .shafii
        case .hanbali: .hanbali
        case .unsure: .all
        }
    }
}
