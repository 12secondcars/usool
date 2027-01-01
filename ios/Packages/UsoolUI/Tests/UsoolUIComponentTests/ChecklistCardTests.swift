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

    @Test func aTintedNoteSitsOnGreenAtDefaultAndAX3() {
        let card = ChecklistCard(
            title: "Getting an accurate reading",
            items: ["Lay the phone flat, screen up.", "Move the phone in a slow figure-eight."],
            note: "A closing reassurance that sits on a green tint.", noteIsTinted: true
        )
        assertSnapshot(of: card.padding(20), name: "checklistcard_tinted_note")
        #expect(Contrast.ratio(ChecklistCard.tintedNoteText, ChecklistCard.tintedNoteFill) >= 4.5)
        #expect(ChecklistCard.tintedNoteFill == UsoolColor.Surface.greenTint)
    }

    @Test func numberedMarkersCountFromOne() {
        let list = MarkedList(items: ["a", "b", "c"], marker: .numbered)
        #expect((0..<3).map(list.markerText(at:)) == ["1.", "2.", "3."])
    }

    @Test func bulletMarkerIsADot() {
        #expect(MarkedList(items: ["a"], marker: .bullet).markerText(at: 0) == "•")
    }
}
