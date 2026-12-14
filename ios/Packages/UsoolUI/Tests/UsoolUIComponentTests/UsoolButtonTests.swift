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

    /// The longest real full-width title in the String Catalog (not an invented one), on a 375 pt screen.
    @Test func longTitleWrapsAtAX5() throws {
        let view = UsoolButtonBody(
            title: LocalizedStringKey(try longestPrimaryButtonTitle()),
            variant: .primary, isPressed: false, isEnabled: true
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

    /// The longest title of a full-width button (primary or on-dark) in the String Catalog, found by reading it.
    private func longestPrimaryButtonTitle() throws -> String {
        var url = URL(fileURLWithPath: #filePath)
        for _ in 0..<5 { url.deleteLastPathComponent() }
        url.appendPathComponent("Usool/Resources/Localizable.xcstrings")
        let catalog = try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any]
        let strings = try #require(catalog?["strings"] as? [String: [String: Any]])
        let keys = [
            "opening.begin", "welcome.cta", "permissions.notifications.allow", "permissions.location.allow",
            "today.openWalkthrough", "empty.pathDone.action", "empty.circleNoLocation.action",
        ]
        let titles = try keys.map { key -> String in
            let localizations = try #require(strings[key]?["localizations"] as? [String: Any])
            let english = try #require((localizations["en"] as? [String: Any])?["stringUnit"] as? [String: Any])
            return try #require(english["value"] as? String)
        }
        return try #require(titles.max { $0.count < $1.count })
    }

    private func hostedWidth(_ text: String, textSize: SnapshotTextSize) -> CGFloat {
        UsoolFonts.register()
        let label = UsoolText(verbatim: text, style: .bodyL, weight: .bold, color: UsoolColor.Text.primary)
        let host = UIHostingController(rootView: label.fixedSize().environment(\.dynamicTypeSize, textSize.dynamicType))
        return host.sizeThatFits(in: CGSize(width: 4000, height: 4000)).width
    }

    /// 03 §8: text scales to AX5 without clipping and nothing breaks mid-word. At AX5 on a 375 pt screen the longest
    /// real full-width button title stays inside its shape, wraps only between words, and keeps the 56 pt minimum.
    @Test func aLongTitleAtAX5StaysInsideItsShapeAndNeverBreaksMidWord() throws {
        let title = try longestPrimaryButtonTitle()
        let words = title.split(separator: " ").map(String.init)
        let black = Color.black
        let view = UsoolButtonBody(
            title: LocalizedStringKey(title), variant: .primary, isPressed: false, isEnabled: true
        )
        .padding(20)
        let probe = try #require(PixelProbe(view, device: .iPhoneSE, textSize: .ax5, background: black))

        // The shape: the green fill's bounds. Every label pixel (white) must lie inside the rounded rectangle.
        let green = probe.points(near: PixelProbe.RGB(UsoolColor.Green.s700), tolerance: 6)
        let shape = try #require(bounds(of: green))
        let ink = probe.points(near: PixelProbe.RGB(UsoolColor.Text.onDark), tolerance: 60)
        #expect(!ink.isEmpty)
        let radius = UsoolButton.Variant.primary.height / 2
        let outside = ink.filter { !Self.isInside($0, shape: shape, radius: radius) }
        #expect(outside.isEmpty, "\(outside.count) label pixels outside the shape \(shape)")
        // As drawn: in each row the label sits between the fill's own left and right edges.
        var edges: [Int: ClosedRange<CGFloat>] = [:]
        for point in green {
            let row = Int(point.y * probe.scale)
            let known = edges[row]
            edges[row] = min(known?.lowerBound ?? point.x, point.x)...max(known?.upperBound ?? point.x, point.x)
        }
        let escaped = ink.filter { point in
            guard let edge = edges[Int(point.y * probe.scale)] else { return true }
            return point.x < edge.lowerBound - 1 || point.x > edge.upperBound + 1
        }
        #expect(escaped.isEmpty, "\(escaped.count) label pixels outside the drawn fill")
        #expect(shape.height >= 56)
        #expect(abs(shape.width - 335) <= 1, "button width \(shape.width)")

        // No word is split: every word fits the label width, and the lines drawn equal the lines a word wrap gives.
        let labelWidth = shape.width - 2 * UsoolButtonChrome<EmptyView>.horizontalPadding(isAccessibilitySize: true)
        for word in words {
            #expect(hostedWidth(word, textSize: .ax5) <= labelWidth, "\(word) is wider than the label (\(labelWidth))")
        }
        let expectedLines = wrappedLineCount(words: words, labelWidth: labelWidth)
        let rows = Set(ink.map { Int($0.y * probe.scale) }).sorted()
        var drawnLines = 0
        var previous: Int?
        for row in rows {
            if previous == nil || row - previous! > 1 { drawnLines += 1 }
            previous = row
        }
        #expect(drawnLines == expectedLines, "drew \(drawnLines) lines, word wrap gives \(expectedLines)")
    }

    /// Lines a word wrap gives at `labelWidth`: words stay whole, so a line breaks only at a space.
    private func wrappedLineCount(words: [String], labelWidth: CGFloat) -> Int {
        var lines = 1
        var line = ""
        for word in words {
            let candidate = line.isEmpty ? word : line + " " + word
            if hostedWidth(candidate, textSize: .ax5) <= labelWidth {
                line = candidate
            } else {
                lines += 1
                line = word
            }
        }
        return lines
    }

    private func bounds(of points: [CGPoint]) -> CGRect? {
        guard let first = points.first else { return nil }
        var (minX, maxX, minY, maxY) = (first.x, first.x, first.y, first.y)
        for point in points {
            minX = min(minX, point.x)
            maxX = max(maxX, point.x)
            minY = min(minY, point.y)
            maxY = max(maxY, point.y)
        }
        return CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }

    private static func isInside(_ point: CGPoint, shape: CGRect, radius: CGFloat) -> Bool {
        let inner = shape.insetBy(dx: radius, dy: radius)
        let deltaX = max(inner.minX - point.x, 0, point.x - inner.maxX)
        let deltaY = max(inner.minY - point.y, 0, point.y - inner.maxY)
        return deltaX * deltaX + deltaY * deltaY <= (radius + 0.5) * (radius + 0.5)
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
