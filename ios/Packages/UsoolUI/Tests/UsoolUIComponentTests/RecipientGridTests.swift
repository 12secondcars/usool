import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("RecipientGrid")
struct RecipientGridTests {
    private var grid: RecipientGrid {
        RecipientGrid(title: PreviewSamples.recipientsTitle, items: PreviewSamples.recipientsItems)
    }

    @Test func defaultAndAX3() {
        assertSnapshot(of: grid.padding(20), name: "recipients_grid")
    }

    @Test func atAX5OnBothPhones() {
        assertSnapshot(of: grid.padding(20), name: "recipients_ax5", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE])
    }

    @Test("G1-44 every category is shown, in order")
    func itemsKeepTheirOrder() {
        #expect(grid.items == PreviewSamples.recipientsItems)
        #expect(grid.items.count == 8)
    }

    @Test("A11Y-3 the title is a heading")
    func titleIsAHeading() {
        #expect(RecipientGrid.titleTraits.contains(.isHeader))
    }
}
