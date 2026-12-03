import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("IconButton")
struct IconButtonTests {
    private var gallery: some View {
        HStack(spacing: 8) {
            IconButton(systemName: "questionmark.circle", accessibilityLabel: "Replay the app tour", action: {})
            IconButton(systemName: "person.2", accessibilityLabel: "Your circle", action: {})
            IconButton(
                systemName: "chevron.left", accessibilityLabel: "Back to the path",
                style: .muted, action: {}
            )
            IconButton(systemName: "xmark", accessibilityLabel: "Close", isEnabled: false, action: {})
        }
        .padding(20)
    }

    @Test func bothStylesAndTheDisabledStateAtDefaultAndAX3() {
        assertSnapshot(of: gallery, name: "iconbutton_styles")
    }

    @Test func pressedState() {
        let view = IconButtonBody(systemName: "person.2", style: .bordered, isPressed: true, isEnabled: true)
            .padding(20)
        assertSnapshot(of: view, name: "iconbutton_pressed", sizes: [.standard])
    }

    @Test func hitAreaIsAtLeast44Points() {
        #expect(IconButton.hitSize >= 44)
        #expect(IconButton.diameter >= 44)
    }

    @Test func theLabelIsRequiredAndKept() {
        let button = IconButton(systemName: "person.2", accessibilityLabel: "Your circle", action: {})
        #expect(button.labelText == "Your circle")
    }

    @Test func firesWhenEnabledAndNotWhenDisabled() {
        var taps = 0
        IconButton(systemName: "xmark", accessibilityLabel: "Close", action: { taps += 1 }).trigger()
        IconButton(systemName: "xmark", accessibilityLabel: "Close", isEnabled: false, action: { taps += 1 }).trigger()
        #expect(taps == 1)
    }

    @Test func iconMeetsNonTextContrastOnItsFill() {
        #expect(Contrast.ratio(IconButton.Style.bordered.iconColor, IconButton.Style.bordered.fill) >= 3)
        #expect(Contrast.ratio(IconButton.Style.muted.iconColor, IconButton.Style.muted.fill) >= 3)
    }
}
