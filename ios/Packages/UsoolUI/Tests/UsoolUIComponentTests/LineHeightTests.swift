import SwiftUI
import Testing
import UIKit
import UsoolDesign
@testable import UsoolUI

/// G2-26. Measures the real distance between two baselines as the app draws it, and holds it to 03 §3.2
/// (`lineHeight × size`) and §3.3. It lives in UsoolUI rather than UsoolDesign because the pitch is only
/// real once `UsoolText` and `ArabicText` have applied the spacing to a rendered `Text`.
///
/// Method: the height of "A⏎A" minus the height of "A", hosted at the 402 pt phone width. Both are one block of
/// text, so the difference is exactly one line pitch.
@MainActor
@Suite("Line height")
struct LineHeightTests {
    private static let tolerance: CGFloat = 0.5

    private static let uiTextStyles: [Font.TextStyle: UIFont.TextStyle] = [
        .largeTitle: .largeTitle, .title: .title1, .title2: .title2, .title3: .title3, .headline: .headline,
        .body: .body, .callout: .callout, .subheadline: .subheadline, .footnote: .footnote, .caption: .caption1,
    ]

    /// The size the style's font has at a text size, from UIKit's own table (the one `Font.custom(relativeTo:)` uses).
    private static func scaledSize(
        _ size: CGFloat, relativeTo style: Font.TextStyle, at category: UIContentSizeCategory
    ) -> CGFloat {
        UIFontMetrics(forTextStyle: uiTextStyles[style] ?? .body)
            .scaledValue(for: size, compatibleWith: UITraitCollection(preferredContentSizeCategory: category))
    }

    private static func height(_ view: some View, at type: DynamicTypeSize) -> CGFloat {
        UsoolFonts.register()
        let host = UIHostingController(
            rootView: view.frame(width: 402, alignment: .leading).environment(\.dynamicTypeSize, type)
        )
        return host.sizeThatFits(in: CGSize(width: 402, height: 10_000)).height
    }

    private static func pitch<Content: View>(_ make: (String) -> Content, at type: DynamicTypeSize) -> CGFloat {
        height(make("A\nA"), at: type) - height(make("A"), at: type)
    }

    private struct TextSize {
        let type: DynamicTypeSize
        let category: UIContentSizeCategory
        let label: String
    }

    /// AX3 is `accessibilityExtraLarge` in UIKit's names (AX1 is `accessibilityMedium`).
    private static let sizes = [
        TextSize(type: .large, category: .large, label: "default"),
        TextSize(type: .accessibility3, category: .accessibilityExtraLarge, label: "AX3"),
    ]

    @Test func underDeclaredLineHeightEveryLatinStyleHasTheLineHeightOfTheTable() {
        for style in UsoolFont.Style.allCases {
            for textSize in Self.sizes {
                let (type, category, label) = (textSize.type, textSize.category, textSize.label)
                let size = Self.scaledSize(style.size, relativeTo: style.relativeTo, at: category)
                let expected = style.lineHeight * size
                let measured = Self.pitch({ UsoolText(verbatim: $0, style: style, lineHeight: .declared) }, at: type)
                #expect(
                    abs(measured - expected) <= Self.tolerance,
                    "\(style) at \(label): expected \(expected) pt between baselines, measured \(measured)"
                )
            }
        }
    }

    // MARK: Rule B, labels keep the font's own line (G2-26b)

    private static func naturalFont(_ style: UsoolFont.Style, scaledTo category: UIContentSizeCategory) -> UIFont {
        UsoolFonts.register()
        let size = scaledSize(style.size, relativeTo: style.relativeTo, at: category)
        return UIFont(name: "\(UsoolFontName.sans)-Regular", size: size) ?? .systemFont(ofSize: size)
    }

    /// The font's own line, from the font itself (ascender, descender and line gap), at a text size.
    private static func naturalLine(_ style: UsoolFont.Style, at category: UIContentSizeCategory) -> CGFloat {
        let font = naturalFont(style, scaledTo: category)
        return font.ascender - font.descender + font.leading
    }

    /// SwiftUI rounds a font's ascent and descent separately to the device pixel (1/3 pt at 3x) when it lays out a
    /// line, so a measured line can differ from UIKit's float metrics by up to two pixels (0.67 pt) plus the
    /// scaled-size rounding. 1 pt is the tightest bound that holds at every style and size; the plain-Text check
    /// below is exact.
    private static let naturalTolerance: CGFloat = 1

    @Test func byDefaultEveryLatinStyleKeepsTheFontsOwnLine() {
        for style in UsoolFont.Style.allCases {
            for textSize in Self.sizes {
                let natural = Self.naturalLine(style, at: textSize.category)
                let single = Self.height(UsoolText(verbatim: "A", style: style), at: textSize.type)
                let pitch = Self.pitch({ UsoolText(verbatim: $0, style: style) }, at: textSize.type)
                #expect(
                    abs(single - natural) <= Self.naturalTolerance,
                    "\(style) at \(textSize.label): one line is \(single) pt, the font's own line is \(natural)"
                )
                #expect(
                    abs(pitch - natural) <= Self.naturalTolerance,
                    "\(style) at \(textSize.label): wrapped pitch \(pitch) pt, the font's own line is \(natural)"
                )
            }
        }
    }

    /// The default adds nothing: a `UsoolText` is exactly as tall as a plain `Text` in the same font, which is what
    /// every label drew before the line-height work (1fccdb4).
    @Test func byDefaultUsoolTextIsAsTallAsAPlainText() {
        for style in UsoolFont.Style.allCases {
            for textSize in Self.sizes {
                let plain = { (string: String) in
                    Text(verbatim: string).font(UsoolFont.font(style, weight: nil)).tracking(0.01)
                        .fixedSize(horizontal: false, vertical: true)
                }
                let single = Self.height(UsoolText(verbatim: "A", style: style), at: textSize.type)
                let pitch = Self.pitch({ UsoolText(verbatim: $0, style: style) }, at: textSize.type)
                #expect(abs(single - Self.height(plain("A"), at: textSize.type)) < 0.05, "\(style) \(textSize.label)")
                #expect(abs(pitch - Self.pitch(plain, at: textSize.type)) < 0.05, "\(style) \(textSize.label) pitch")
            }
        }
    }

    /// Space above and below the label's glyph box (ascender above the baseline, descender below it) inside its
    /// pill, read from the rendered image. The label is "HEH": flat capitals, so the ink ends on the baseline.
    private struct Centring {
        let above: CGFloat
        let below: CGFloat
    }

    private static func centring(of view: some View, style: UsoolFont.Style, probeColumn: Int) throws -> Centring {
        let data = try #require(SnapshotRenderer.render(view, textSize: .standard, background: .white))
        let pixels = try #require(SnapshotPixels(pngData: data))
        let scale = Int(SnapshotSettings.scale)
        func pixel(_ col: Int, _ row: Int) -> [Int] {
            (0..<3).map { Int(pixels.bytes[(row * pixels.width + col) * 4 + $0]) }
        }
        let column = probeColumn * scale
        let rows = (0..<pixels.height).filter { pixel(column, $0) != [255, 255, 255] }
        let pillTop = try #require(rows.first)
        let pillBottom = try #require(rows.last)
        let fill = pixel(column, (pillTop + pillBottom) / 2)
        func isInk(_ col: Int, _ row: Int) -> Bool {
            zip(pixel(col, row), fill).map { abs($0 - $1) }.reduce(0, +) > 240
        }
        let inside = (column + 4 * scale)..<(pixels.width - column - 4 * scale)
        let inkBottom = try #require((pillTop...pillBottom).last { row in inside.contains { isInk($0, row) } })
        let font = naturalFont(style, scaledTo: .large)
        let baseline = CGFloat(inkBottom + 1) / CGFloat(scale)
        return Centring(
            above: baseline - font.ascender - CGFloat(pillTop) / CGFloat(scale),
            below: CGFloat(pillBottom + 1) / CGFloat(scale) - (baseline - font.descender)
        )
    }

    @Test func aPrimaryButtonLabelIsCentredInItsPill() throws {
        let button = UsoolButtonBody(title: "HEH", variant: .primary, isPressed: false, isEnabled: true).padding(20)
        let result = try Self.centring(of: button, style: .bodyL, probeColumn: 20 + 30)
        #expect(
            abs(result.above - result.below) <= 1,
            "primary button: \(result.above) pt above the glyph box, \(result.below) pt below"
        )
    }

    @Test func aTagLabelIsCentredInItsPill() throws {
        let tag = Tag(verbatim: "HEH", variant: .neutral).padding(20).frame(maxWidth: .infinity, alignment: .leading)
        let result = try Self.centring(of: tag, style: .micro, probeColumn: 20 + 7)
        #expect(
            abs(result.above - result.below) <= 1,
            "tag: \(result.above) pt above the glyph box, \(result.below) pt below"
        )
    }

    /// A card with a one-line title is as tall as before the first line-height build (1fccdb4): its padding plus the
    /// font's own line.
    @Test func aCardWithAOneLineTitleKeepsItsHeight() {
        for style in [UsoolFont.Style.headline, .bodyS, .titleS] {
            let card = Card { UsoolText(verbatim: "Dhuhr", style: style) }
            let expected = 2 * CardVariant.standard.padding + Self.naturalLine(style, at: .large)
            let measured = Self.height(card, at: .large)
            #expect(abs(measured - expected) <= Self.tolerance, "\(style): card \(measured) pt, expected \(expected)")
        }
    }

    @Test func richTextUsesTheSamePitchAsUsoolText() {
        for style in [UsoolFont.Style.bodyS, .caption, .bodyXS] {
            let rich = Self.pitch({ RichText($0, style: style) }, at: .large)
            let plain = Self.pitch({ UsoolText(verbatim: $0, style: style, lineHeight: .declared) }, at: .large)
            #expect(abs(rich - plain) <= Self.tolerance, "\(style): RichText \(rich) vs UsoolText \(plain)")
        }
    }

    /// G2-34: the step title is an `<h2>` with `line-height` declared (Prayer.dc.html:44), so a wrapped title is set on
    /// the table's `titleS` pitch, not the font's own line. A third line adds exactly one pitch to the step's height
    /// (the title is the tallest part of the heading at both sizes once it has two lines).
    @Test func aPrayerStepTitleHasTheDeclaredPitchOfTitleS() {
        let ax5 = TextSize(type: .accessibility5, category: .accessibilityExtraExtraExtraLarge, label: "AX5")
        for textSize in Self.sizes + [ax5] {
            let step = { (title: String) in
                PrayerStep(label: "Step 1 of 12 · Standing", posture: .standing, title: title, text: "Body")
            }
            let pitch = Self.height(step("A\nA\nA"), at: textSize.type) - Self.height(step("A\nA"), at: textSize.type)
            let style = UsoolFont.Style.titleS
            let size = Self.scaledSize(style.size, relativeTo: style.relativeTo, at: textSize.category)
            let expected = style.lineHeight * size
            #expect(
                abs(pitch - expected) <= Self.tolerance,
                "step title at \(textSize.label): expected \(expected) pt between baselines, measured \(pitch)"
            )
            // The declared pitch (1.25 × size) and the font's own line differ by about half a point at accessibility
            // sizes (0.39 pt at AX3, 0.49 pt at AX5), so the measured pitch must be closer to the declared one.
            if textSize.type.isAccessibilitySize {
                let natural = Self.naturalLine(style, at: textSize.category)
                #expect(
                    abs(expected - natural) > 0.3, "\(textSize.label): the two pitches are \(expected) and \(natural)"
                )
                #expect(
                    abs(pitch - expected) < abs(pitch - natural),
                    "step title at \(textSize.label): \(pitch) pt, declared \(expected), natural \(natural)"
                )
            }
        }
    }

    @Test func schoolFooterUsesTheCaptionSPitch() {
        let measured = Self.pitch({ SchoolFooter($0) }, at: .large)
        let expected = UsoolFont.Style.captionS.lineHeight * UsoolFont.Style.captionS.size
        #expect(abs(measured - expected) <= Self.tolerance, "SchoolFooter pitch \(measured), expected \(expected)")
    }

    /// Arabic is measured, not changed (G2-26 step 4): Amiri keeps its generous spacing so tashkeel never collides.
    /// The pitch must never be tighter than 03 §3.3 asks for.
    @Test func arabicIsNeverTighterThanTheTable() {
        for style in UsoolFont.ArabicStyle.allCases {
            for textSize in Self.sizes {
                let (type, category, label) = (textSize.type, textSize.category, textSize.label)
                let size = Self.scaledSize(style.size, relativeTo: style.relativeTo, at: category)
                let expected = style.lineHeight * size
                let measured = Self.pitch({ ArabicText($0, style: style) }, at: type)
                #expect(measured >= expected - Self.tolerance, "\(style) at \(label): \(measured) < \(expected)")
            }
        }
    }
}
