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

    /// Where the pixel tests look. The view is the button with `inset` points of canvas around it, so the button's
    /// shape is the rendered size less the inset on every side, and the points below come from that, not from numbers.
    private let inset: CGFloat = 20

    private func shape(in probe: PixelProbe) -> CGRect {
        CGRect(
            x: inset, y: inset, width: probe.pointSize.width - 2 * inset, height: probe.pointSize.height - 2 * inset
        )
    }

    /// The pressed fill and the pressed label are each the unpressed colour blended at 0.82 over the canvas. This does
    /// not prove the fade is one layer (it passes with the compositing group removed, because the fill and the label
    /// do not overlap); `aPressedButtonLeavesNoDarkerEdge`, on a black background, is the guard for that.
    @Test func aPressedPrimaryButtonsFillAndLabelAreTheUnpressedColoursBlendedAt082OverTheCanvas() throws {
        let canvas = PixelProbe.RGB(UsoolColor.Surface.canvas)
        let view = UsoolButtonBody(title: "Continue", variant: .primary, isPressed: true, isEnabled: true)
            .padding(inset)
        let probe = try #require(PixelProbe(view))
        let button = shape(in: probe)
        // Half way along the left padding, on the middle row: fill, clear of the label and of the corner.
        let padding = UsoolButtonChrome<EmptyView>.horizontalPadding(isAccessibilitySize: false)
        let fillPoint = CGPoint(x: button.minX + padding / 2, y: button.midY)
        let fill = PixelProbe.RGB(UsoolColor.Green.s700).blended(UsoolMotion.pressOpacity, over: canvas)
        let drawnFill = probe.color(x: fillPoint.x, y: fillPoint.y)
        #expect(drawnFill.isClose(to: fill), "fill drew \(drawnFill), want \(fill)")
        // The label is white on green: the brightest pixel inside the button is the label's core. It is centred, so
        // look at the middle of the button, between the two paddings.
        let label = try #require(
            brightestPixel(in: probe, within: button.insetBy(dx: padding + button.width / 4, dy: 0))
        )
        let wantLabel = PixelProbe.RGB(UsoolColor.Text.onDark).blended(UsoolMotion.pressOpacity, over: canvas)
        #expect(label.isClose(to: wantLabel), "label drew \(label), want \(wantLabel)")
    }

    /// Secondary has a 1 pt border on a white fill. Pressed, the whole button is one layer at 0.82, so the border pixel
    /// is the border colour at 0.82 over what is behind the button. On black that is far from what a per-layer fade
    /// gives (the border at 0.82 over the faded white fill), so the test can tell them apart.
    @Test func aPressedButtonLeavesNoDarkerEdge() throws {
        let black = PixelProbe.RGB(red: 0, green: 0, blue: 0)
        let view = UsoolButtonBody(title: "Not now", variant: .secondary, isPressed: true, isEnabled: true)
            .padding(inset)
        let probe = try #require(PixelProbe(view, background: .black))
        let button = shape(in: probe)
        let border = PixelProbe.RGB(UsoolColor.Border.default).blended(UsoolMotion.pressOpacity, over: black)
        let fadedFill = PixelProbe.RGB(UsoolColor.Surface.card).blended(UsoolMotion.pressOpacity, over: black)
        let perLayer = PixelProbe.RGB(UsoolColor.Border.default).blended(UsoolMotion.pressOpacity, over: fadedFill)
        #expect(abs(border.red - perLayer.red) >= 20, "the fades must differ widely: \(border), \(perLayer)")
        // The middle of the top edge, in the border's own 1 pt row (the button is centred, its top is the inset).
        let edge = probe.color(x: probe.pointSize.width / 2, y: button.minY + 0.5)
        #expect(edge.isClose(to: border, tolerance: 3), "edge drew \(edge), want \(border), per layer \(perLayer)")
    }

    private typealias Ring = FocusRing<RoundedRectangle>

    /// 03 §6: a focused control has a 3 pt ring 2 pt outside its shape. The press fade composites the control as one
    /// layer; this checks the compositing does not clip the ring, which is drawn outside the shape.
    @Test func aFocusedPrimaryButtonShowsTheWholeRing() throws {
        let view = UsoolButtonBody(title: "Continue", variant: .primary, isPressed: false, isEnabled: true)
            .environment(\.usoolForcesFocusRing, true)
            .padding(inset)
        let probe = try #require(PixelProbe(view))
        let button = shape(in: probe)
        let ring = PixelProbe.RGB(UsoolColor.Ring.focus)
        let points = probe.points(near: ring, tolerance: 12)
        #expect(!points.isEmpty, "no ring pixels drawn")
        // The ring reaches offset + line width beyond the shape on every side.
        let reach = Ring.offset + Ring.lineWidth
        let outer = button.insetBy(dx: -reach, dy: -reach)
        let columns = points.map(\.x), rows = points.map(\.y)
        let spanX = (columns.min() ?? 0)...(columns.max() ?? 0), spanY = (rows.min() ?? 0)...(rows.max() ?? 0)
        #expect(abs(spanX.lowerBound - outer.minX) <= 1 && abs(spanX.upperBound - outer.maxX) <= 1, "x \(spanX)")
        #expect(abs(spanY.lowerBound - outer.minY) <= 1 && abs(spanY.upperBound - outer.maxY) <= 1, "y \(spanY)")
        // Whole: the ring's area is near a 3 pt stroke along the centre line (antialiased edge pixels fall outside the
        // colour tolerance, so the drawn count is a little under).
        let radius = UsoolButton.Variant.primary.height / 2
        let line = reach - Ring.lineWidth / 2
        let centre = button.insetBy(dx: -line, dy: -line)
        let length = 2 * (centre.width - 2 * radius) + 2 * (centre.height - 2 * radius) + 2 * .pi * radius
        let expectedArea = length * Ring.lineWidth
        let drawnArea = CGFloat(points.count) / (probe.scale * probe.scale)
        #expect(abs(drawnArea - expectedArea) / expectedArea <= 0.15, "ring \(drawnArea) pt², want \(expectedArea)")
        // The middle of the top and of the left side are in the ring.
        let top = probe.color(x: button.midX, y: button.minY - line)
        let left = probe.color(x: button.minX - line, y: button.midY)
        #expect(top.isClose(to: ring, tolerance: 12), "top \(top)")
        #expect(left.isClose(to: ring, tolerance: 12), "left \(left)")
    }

    @Test func aButtonInsideDisabledDrawsItsDisabledState() throws {
        let canvas = PixelProbe.RGB(UsoolColor.Surface.canvas)
        let view = UsoolButtonBody(title: "Continue", variant: .primary, isPressed: true, isEnabled: true)
            .disabled(true)
            .padding(inset)
        let probe = try #require(PixelProbe(view))
        let button = shape(in: probe)
        let padding = UsoolButtonChrome<EmptyView>.horizontalPadding(isAccessibilitySize: false)
        let want = PixelProbe.RGB(UsoolButton.Variant.disabledFill)
        let drawn = probe.color(x: button.minX + padding / 2, y: button.midY)
        #expect(drawn == want, "drew \(drawn), want \(want) not faded over \(canvas)")
        let live = try #require(PixelProbe(UsoolButton("Continue", action: {}).disabled(true).padding(inset)))
        #expect(live.color(x: button.minX + padding / 2, y: button.midY) == want)
    }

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
                if width > best?.width ?? 0 { best = WidestWord(key: key, title: title, word: word, width: width) }
            }
        }
        return try #require(best)
    }

    /// 03 §8: text scales to AX5 without clipping and nothing breaks mid-word. At AX5 on a 375 and a 402 pt
    /// screen the title with the widest word stays inside its shape, wraps only between words, and keeps the 56 pt
    /// minimum.
    @Test(arguments: [SnapshotDevice.iPhoneSE, SnapshotDevice.iPhone17])
    func aLongTitleAtAX5StaysInsideItsShapeAndNeverBreaksMidWord(device: SnapshotDevice) throws {
        let widest = try widestWordTitle()
        let view = UsoolButtonBody(
            title: LocalizedStringKey(widest.title), variant: .primary, isPressed: false, isEnabled: true
        )
        .padding(inset)
        let check = try #require(
            PillLabelCheck(
                view: view, title: widest.title, device: device, renderedAt: .ax5, labelSize: .accessibility5,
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
            "\(widest.key): \"\(widest.word)\" is \(widest.width) pt, the label is \(check.labelWidth)"
        )
        #expect(check.outsideShape == 0, "\(check.outsideShape) label pixels outside the shape \(check.shape)")
        #expect(check.outsideFill == 0, "\(check.outsideFill) label pixels outside the drawn fill")
        #expect(check.shape.height >= UsoolButton.Variant.primary.height)
        let screen = device.width
        #expect(abs(check.shape.width - (screen - 2 * inset)) <= 1, "button width \(check.shape.width)")
        #expect(
            check.drawnLines == check.wrappedLines,
            "drew \(check.drawnLines) lines, word wrap gives \(check.wrappedLines)"
        )
    }

    private func brightestPixel(in probe: PixelProbe, within area: CGRect) -> PixelProbe.RGB? {
        var best: PixelProbe.RGB?
        let step = 1 / probe.scale
        for row in 0..<Int(area.height / step) {
            for column in 0..<Int(area.width / step) {
                let color = probe.color(x: area.minX + CGFloat(column) * step, y: area.minY + CGFloat(row) * step)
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
