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
        #expect(UsoolPressFade.opacity(isPressed: true, isEnabled: true) == 0.82)
        #expect(UsoolPressFade.opacity(isPressed: false, isEnabled: true) == 1)
        #expect(UsoolPressFade.opacity(isPressed: false, isEnabled: false) == 1)
    }

    /// The prototype's `button:active{opacity:.82}` fades the whole control as one layer: the fill and the label
    /// are each the unpressed colour blended at 0.82 over the canvas, and the label is not tinted twice.
    @Test func aPressedPrimaryButtonFadesAsOneLayer() throws {
        let canvas = PixelProbe.RGB(UsoolColor.Surface.canvas)
        let view = UsoolButtonBody(title: "Continue", variant: .primary, isPressed: true, isEnabled: true)
            .padding(20)
        let probe = try #require(PixelProbe(view))
        let fill = PixelProbe.RGB(UsoolColor.Green.s700).blended(UsoolMotion.pressOpacity, over: canvas)
        #expect(probe.color(x: 40, y: 48).isClose(to: fill), "fill drew \(probe.color(x: 40, y: 48)), want \(fill)")
        // The label is white on green: the brightest pixel inside the button is the label's core.
        let label = try #require(brightestPixel(in: probe, x: 120..<280, y: 30..<66))
        let wantLabel = PixelProbe.RGB(UsoolColor.Text.onDark).blended(UsoolMotion.pressOpacity, over: canvas)
        #expect(label.isClose(to: wantLabel), "label drew \(label), want \(wantLabel)")
    }

    @Test func aPressedButtonLeavesNoDarkerEdge() throws {
        let canvas = PixelProbe.RGB(UsoolColor.Surface.canvas)
        let view = UsoolButtonBody(title: "Not now", variant: .secondary, isPressed: true, isEnabled: true).padding(20)
        let probe = try #require(PixelProbe(view))
        // Secondary has a 1 pt border on a white fill. As one faded layer the border is the border colour at 0.82.
        let border = PixelProbe.RGB(UsoolColor.Border.default).blended(UsoolMotion.pressOpacity, over: canvas)
        let edge = probe.color(x: 201, y: 20.5)
        #expect(edge.isClose(to: border, tolerance: 3), "edge drew \(edge), want \(border)")
    }

    @Test func aButtonInsideDisabledDrawsItsDisabledState() throws {
        let canvas = PixelProbe.RGB(UsoolColor.Surface.canvas)
        let view = UsoolButtonBody(title: "Continue", variant: .primary, isPressed: true, isEnabled: true)
            .disabled(true)
            .padding(20)
        let probe = try #require(PixelProbe(view))
        let want = PixelProbe.RGB(UsoolButton.Variant.disabledFill)
        #expect(probe.color(x: 40, y: 48) == want, "drew \(probe.color(x: 40, y: 48)), want \(want) not faded over \(canvas)")
        let live = try #require(PixelProbe(UsoolButton("Continue", action: {}).disabled(true).padding(20)))
        #expect(live.color(x: 40, y: 48) == want)
    }

    private func brightestPixel(in probe: PixelProbe, x: Range<Int>, y: Range<Int>) -> PixelProbe.RGB? {
        var best: PixelProbe.RGB?
        for py in y {
            for px in x {
                let color = probe.color(x: CGFloat(px), y: CGFloat(py))
                if best == nil || color.red + color.green + color.blue > best!.red + best!.green + best!.blue {
                    best = color
                }
            }
        }
        return best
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
