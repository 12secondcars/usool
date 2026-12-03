import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("ChecklistCard")
struct ChecklistCardTests {
    private var gallery: some View {
        VStack(spacing: 12) {
            ChecklistCard(
                title: "Before you start",
                items: [
                    "First item in the list.",
                    "A second item that is long enough to wrap onto another line.",
                    "A **bold** word.",
                ]
            )
            ChecklistCard(
                items: ["First item.", "Second item.", "Third item."], style: .numbered,
                note: "A closing note that says what the list means."
            )
        }
        .padding(20)
    }

    @Test func bulletsAndNumbersAtDefaultAndAX3() {
        assertSnapshot(of: gallery, name: "checklistcard_variants")
    }

    @Test func wrapsWithoutClippingAtAX5() {
        let card = ChecklistCard(
            title: "Before you start", items: ["First item in the list.", "Second item in the list."]
        )
        assertSnapshot(of: card.padding(20), name: "checklistcard_bullets", sizes: [.ax5])
    }

    @Test func numberedMarkersCountFromOne() {
        let list = MarkedList(items: ["a", "b", "c"], marker: .numbered)
        #expect((0..<3).map(list.markerText(at:)) == ["1.", "2.", "3."])
    }

    @Test func bulletMarkerIsADot() {
        #expect(MarkedList(items: ["a"], marker: .bullet).markerText(at: 0) == "•")
    }
}
