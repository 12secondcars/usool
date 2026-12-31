import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("PillLink")
struct PillLinkTests {
    @Test func theLinkAtDefaultAndAX3() {
        assertSnapshot(of: PillLink("How to pray", action: {}).padding(20), name: "pilllink")
    }

    @Test func pressedState() {
        assertSnapshot(
            of: PillLinkBody(title: "How to pray", isPressed: true).padding(20), name: "pilllink_pressed",
            sizes: [.standard]
        )
    }

    @Test func hitAreaIsAtLeast44Points() {
        #expect(PillLink.height >= 44)
    }

    @Test func whiteTextMeetsContrastOnTheGreen() {
        #expect(Contrast.ratio(PillLink.foreground, PillLink.fill) >= 4.5)
    }

    @Test func firesItsAction() {
        var taps = 0
        PillLink("How to pray", action: { taps += 1 }).trigger()
        #expect(taps == 1)
    }

    @Test func itIsOneButtonNamedByItsTitle() throws {
        let nodes = accessibilityNodes(of: PillLink("How to pray", action: {}))
        let button = try #require(nodes.first)
        #expect(nodes.count == 1)
        #expect(button.label == "How to pray")
        #expect(button.traits.contains(.button))
    }
}
