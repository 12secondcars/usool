import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("JumpMenu")
struct JumpMenuTests {
    private let items = [
        JumpMenu.Item(id: 1, label: "1. Ar-Rahmaan"), JumpMenu.Item(id: 2, label: "2. Ar-Raheem"),
    ]

    @Test func theFaceAtDefaultAndAX5() {
        assertSnapshot(
            of: JumpMenuBody(title: "Go to a Name", isPressed: false).padding(20)
                .background(UsoolColor.Surface.canvas),
            name: "jumpmenu", sizes: [.standard, .ax5]
        )
    }

    @Test func pressedState() {
        assertSnapshot(
            of: JumpMenuBody(title: "Go to a Name", isPressed: true).padding(20)
                .background(UsoolColor.Surface.canvas),
            name: "jumpmenu_pressed", sizes: [.standard]
        )
    }

    @Test func hitAreaIsAtLeast44Points() {
        #expect(JumpMenu.height >= 44)
    }

    @Test func textMeetsContrastOnTheCard() {
        #expect(Contrast.ratio(JumpMenu.foreground, JumpMenu.fill) >= 4.5)
    }

    @Test func choosingARowJumpsToItsId() {
        var jumped: [Int] = []
        let menu = JumpMenu(title: "Go to a Name", items: items) { jumped.append($0) }
        menu.choose(items[1])
        #expect(jumped == [2])
    }

    @Test func itIsOneControlNamedByItsTitle() throws {
        let nodes = accessibilityNodes(of: JumpMenu(title: "Go to a Name", items: items) { _ in })
        let control = try #require(nodes.first)
        #expect(nodes.count == 1)
        #expect(control.label == "Go to a Name")
    }
}
