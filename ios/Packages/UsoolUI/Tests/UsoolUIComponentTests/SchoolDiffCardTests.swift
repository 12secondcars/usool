import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("SchoolDiffCard")
struct SchoolDiffCardTests {
    private let rows: [SchoolDiffRow] = [
        SchoolDiffRow(schools: [.hanafi], text: PreviewSamples.position),
        SchoolDiffRow(schools: [.maliki], text: PreviewSamples.position),
        SchoolDiffRow(schools: [.shafii, .hanbali], text: PreviewSamples.position),
    ]

    private func card(_ school: TagSchool?) -> some View {
        SchoolDiffCard(heading: "Heading text", topic: "Topic text", rows: rows, userSchool: school).padding(20)
    }

    @Test func noHighlightWhenNoSchoolIsChosen() {
        assertSnapshot(of: card(nil), name: "schooldiff_none")
    }

    @Test func unsureShowsNoHighlight() {
        assertSnapshot(of: card(.unsure), name: "schooldiff_unsure", sizes: [.standard])
    }

    @Test func hanafiHighlighted() {
        assertSnapshot(of: card(.hanafi), name: "schooldiff_hanafi")
    }

    @Test func malikiHighlighted() {
        assertSnapshot(of: card(.maliki), name: "schooldiff_maliki", sizes: [.standard])
    }

    @Test func groupedRowHighlightedForShafiiAndAtAX5() {
        assertSnapshot(of: card(.shafii), name: "schooldiff_shafii", sizes: [.standard, .ax5])
    }

    @Test func hanbaliHighlightedOnTheSmallPhone() {
        assertSnapshot(of: card(.hanbali), name: "schooldiff_hanbali", sizes: [.standard], devices: [.iPhoneSE])
    }

    /// G3-14: on Schools compared the page names the schools once, so each card shows its topic and rows only.
    @Test func withoutTheKickerForSchoolsCompared() {
        let card = SchoolDiffCard(topic: "Topic text", rows: rows, userSchool: nil, showsKicker: false).padding(20)
        assertSnapshot(of: card, name: "schooldiff_nokicker", sizes: [.standard, .ax5])
    }

    @Test("G1-41 the highlight is a fill and a label, and only for the user's school")
    func highlightRules() {
        let diff = SchoolDiffCard(heading: "H", topic: "T", rows: rows, userSchool: .maliki)
        #expect(diff.isHighlighted(rows[1]))
        #expect(!diff.isHighlighted(rows[0]))
        #expect(!diff.isHighlighted(rows[2]))
        #expect(SchoolDiffCard.highlightLabel == "Your school")
    }

    @Test func groupedChipsHighlightWhenEitherSchoolIsTheUsers() {
        let diff = SchoolDiffCard(heading: "H", topic: "T", rows: rows, userSchool: .hanbali)
        #expect(diff.isHighlighted(rows[2]))
    }

    @Test func unsureAndNilHighlightNothing() {
        for school in [TagSchool.unsure, nil] {
            let diff = SchoolDiffCard(heading: "H", topic: "T", rows: rows, userSchool: school)
            #expect(rows.allSatisfy { !diff.isHighlighted($0) })
        }
    }

    @Test func everyRowIsAttributedToItsSchools() {
        #expect(SchoolDiffCard.attribution(for: rows[2]) == "Shafiʿi, Hanbali")
        #expect(SchoolDiffCard.attribution(for: rows[0]) == "Hanafi")
    }

    // G1-48: a comparison with no title shows the topic alone, with no empty heading line above it.
    private func height(of view: some View) -> CGFloat {
        let renderer = ImageRenderer(content: view.frame(width: 402))
        renderer.proposedSize = ProposedViewSize(width: 402, height: nil)
        return renderer.uiImage?.size.height ?? 0
    }

    @Test func aMissingHeadingLeavesNoEmptyLine() {
        UsoolFonts.register()
        let titled = SchoolDiffCard(heading: "Heading text", topic: "Topic text", rows: rows, userSchool: nil)
        let untitled = SchoolDiffCard(heading: nil, topic: "Topic text", rows: rows, userSchool: nil)
        #expect(height(of: untitled) > 0)
        #expect(height(of: untitled) < height(of: titled))
    }

    @Test func anUntitledComparisonKeepsItsTopicAndRows() {
        assertSnapshot(
            of: SchoolDiffCard(heading: nil, topic: "Topic text", rows: rows, userSchool: .maliki).padding(20),
            name: "schooldiff_untitled"
        )
    }
}
