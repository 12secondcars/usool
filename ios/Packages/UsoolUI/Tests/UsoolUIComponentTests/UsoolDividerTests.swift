import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("UsoolDivider")
struct UsoolDividerTests {
    private var sample: some View {
        VStack(alignment: .leading, spacing: 12) {
            UsoolText(verbatim: "Above", style: .body)
            UsoolDivider()
            UsoolText(verbatim: "Below", style: .body)
        }
        .padding(20)
    }

    @Test func dividerBetweenTwoLinesAtDefaultAndAX3() {
        assertSnapshot(of: sample, name: "usooldivider_between_text")
    }

    @Test func thereIsOneDividerColourAndItIsBorderSubtle() {
        #expect(UsoolDivider.color == UsoolColor.Border.subtle)
        #expect(UsoolDivider.thickness == 1)
    }
}
