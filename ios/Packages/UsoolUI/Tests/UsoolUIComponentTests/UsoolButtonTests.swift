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

    /// The title whose widest single word is the widest of every full-width `UsoolButton` title, on a 375 pt screen.
    @Test func longTitleWrapsAtAX5() throws {
        let widest = try widestWordTitle()
        let view = UsoolButtonBody(
            title: LocalizedStringKey(widest.title), variant: .primary, isPressed: false, isEnabled: true
        )
        .padding(20)
        assertSnapshot(of: view, name: "usoolbutton_long_title", sizes: [.ax5], devices: [.iPhoneSE])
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
        let label = try #require(brightestPixel(in: probe, columns: 120..<280, rows: 30..<66))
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
        let drawn = probe.color(x: 40, y: 48)
        #expect(drawn == want, "drew \(drawn), want \(want) not faded over \(canvas)")
        let live = try #require(PixelProbe(UsoolButton("Continue", action: {}).disabled(true).padding(20)))
        #expect(live.color(x: 40, y: 48) == want)
    }

    private let inset: CGFloat = 20

    // MARK: The title with the widest word

    /// The full-width titles `UsoolButton` draws: the app catalog's primary and on-dark buttons (opening, welcome,
    /// the two permission asks, the walkthrough, the empty-state and error actions). The UsoolUI catalog's own
    /// full-width titles are `NextLessonButton`'s ("Next: ...", "Check your understanding", the end-of-path title);
    /// they are drawn by `NextLessonButton`, which caps its text, so they are not in this list.
    private static let primaryButtonKeySuffixes = [".action", ".cta", ".allow", ".begin", ".openWalkthrough"]

    struct WidestWord {
        let key: String
        let title: String
        let word: String
        let width: CGFloat
    }

    /// Across the app's String Catalog, the title with the widest single word at AX5 in the bold body L the button
    /// draws, found by measuring every word with the bundled font.
    private func widestWordTitle() throws -> WidestWord {
        let strings = try CatalogReader.strings(at: CatalogReader.app)
        let keys = strings.keys.filter { key in Self.primaryButtonKeySuffixes.contains { key.hasSuffix($0) } }.sorted()
        #expect(keys.count >= 7, "found \(keys)")
        var best: WidestWord?
        for key in keys {
            let title = try CatalogReader.english(key, in: strings)
            for word in title.split(separator: " ").map(String.init) {
                let width = PillLabelCheck.width(of: word, at: .accessibility5)
                if best == nil || width > best!.width { best = WidestWord(key: key, title: title, word: word, width: width) }
            }
        }
        return try #require(best)
    }

    /// 03 §8: text scales to AX5 without clipping and nothing breaks mid-word. At AX5 on a 375 pt screen the title with
    /// the widest word stays inside its shape, wraps only between words, and keeps the 56 pt minimum.
    @Test func aLongTitleAtAX5StaysInsideItsShapeAndNeverBreaksMidWord() throws {
        let widest = try widestWordTitle()
        let view = UsoolButtonBody(
            title: LocalizedStringKey(widest.title), variant: .primary, isPressed: false, isEnabled: true
        )
        .padding(inset)
        let check = try #require(
            PillLabelCheck(
                view: view, title: widest.title, device: .iPhoneSE, renderedAt: .ax5, labelSize: .accessibility5,
                fill: PixelProbe.RGB(UsoolColor.Green.s700), ink: PixelProbe.RGB(UsoolColor.Text.onDark),
                radius: UsoolButton.Variant.primary.height / 2,
                horizontalPadding: UsoolButtonChrome<EmptyView>.horizontalPadding(isAccessibilitySize: true)
            )
        )
        #expect(
            check.widestWord.word == widest.word && abs(check.widestWord.width - widest.width) < 0.5,
            "the widest word is \(widest.word) at \(widest.width) pt, measured again as \(check.widestWord)"
        )
        #expect(
            widest.width <= check.labelWidth,
            "\(widest.key) \"\(widest.title)\": \"\(widest.word)\" is \(widest.width) pt, the label is \(check.labelWidth)"
        )
        #expect(check.outsideShape == 0, "\(check.outsideShape) label pixels outside the shape \(check.shape)")
        #expect(check.outsideFill == 0, "\(check.outsideFill) label pixels outside the drawn fill")
        #expect(check.shape.height >= UsoolButton.Variant.primary.height)
        let screen = SnapshotDevice.iPhoneSE.width
        #expect(abs(check.shape.width - (screen - 2 * inset)) <= 1, "button width \(check.shape.width)")
        #expect(
            check.drawnLines == check.wrappedLines,
            "drew \(check.drawnLines) lines, word wrap gives \(check.wrappedLines)"
        )
    }

    private func brightestPixel(
        in probe: PixelProbe, columns: Range<Int>, rows: Range<Int>
    ) -> PixelProbe.RGB? {
        var best: PixelProbe.RGB?
        for row in rows {
            for column in columns {
                let color = probe.color(x: CGFloat(column), y: CGFloat(row))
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
