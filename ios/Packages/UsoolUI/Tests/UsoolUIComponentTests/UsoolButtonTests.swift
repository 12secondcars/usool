import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("UsoolButton")
struct UsoolButtonTests {
    private func gallery(isPressed: Bool = false, isEnabled: Bool = true) -> some View {
        VStack(spacing: 16) {
            ForEach(UsoolButton.Variant.allCases, id: \.self) { variant in
                UsoolButtonBody(title: "Continue", variant: variant, isPressed: isPressed, isEnabled: isEnabled)
                    .padding(variant == .onDark ? 12 : 0)
                    .background(variant == .onDark ? UsoolColor.Brand.black : Color.clear)
            }
        }
        .padding(20)
    }

    @Test func primarySecondaryOnDarkAndGhostAtDefaultAndAX3() {
        assertSnapshot(of: gallery(), name: "usoolbutton_variants")
    }

    @Test func pressedStateShowsTheReducedOpacity() {
        assertSnapshot(of: gallery(isPressed: true), name: "usoolbutton_pressed", sizes: [.standard])
    }

    @Test func disabledState() {
        assertSnapshot(of: gallery(isEnabled: false), name: "usoolbutton_disabled", sizes: [.standard])
    }

    @Test func longTitleWrapsAtAX5() {
        let view = UsoolButtonBody(
            title: "Check your understanding of this lesson",
            variant: .primary, isPressed: false, isEnabled: true
        )
        .padding(20)
        assertSnapshot(of: view, name: "usoolbutton_long_title", sizes: [.ax5])
    }

    @Test func primaryUsesGreen700NeverBrandGreen() {
        #expect(UsoolButton.Variant.primary.fill == UsoolColor.Green.s700)
        #expect(UsoolButton.Variant.primary.fill != UsoolColor.Brand.green)
        #expect(Contrast.ratio(UsoolButton.Variant.primary.foreground, UsoolColor.Green.s700) >= 4.5)
    }

    @Test func everyVariantMeetsContrast() {
        for variant in UsoolButton.Variant.allCases {
            #expect(Contrast.ratio(variant.foreground, variant.fill ?? UsoolColor.Surface.canvas) >= 4.5, "\(variant)")
        }
    }

    @Test func heightsAndPressOpacityFollowTheDesignSystem() {
        #expect(UsoolButton.Variant.primary.height == 56)
        #expect(UsoolButton.Variant.secondary.height == 44)
        #expect(UsoolButton.Variant.ghost.height >= 44)
        #expect(UsoolButtonStyle.opacity(isPressed: true, isEnabled: true) == 0.82)
        #expect(UsoolButtonStyle.opacity(isPressed: false, isEnabled: true) == 1)
        #expect(UsoolButtonStyle.opacity(isPressed: false, isEnabled: false) == 1)
    }

    @Test func disabledIsGreyWithMutedTextAndStillMeetsContrast() {
        #expect(UsoolButton.Variant.disabledFill == UsoolColor.Surface.muted)
        #expect(UsoolButton.Variant.disabledForeground == UsoolColor.Text.muted)
        #expect(Contrast.ratio(UsoolButton.Variant.disabledForeground, UsoolButton.Variant.disabledFill) >= 4.5)
        #expect(Contrast.ratio(UsoolButton.Variant.disabledForeground, UsoolColor.Surface.canvas) >= 4.5)
    }

    @Test func theActionFiresWhenEnabled() {
        var taps = 0
        UsoolButton("Continue", action: { taps += 1 }).trigger()
        #expect(taps == 1)
    }

    @Test func aDisabledButtonBlocksTheAction() {
        var taps = 0
        UsoolButton("Continue", isEnabled: false, action: { taps += 1 }).trigger()
        #expect(taps == 0)
    }
}
