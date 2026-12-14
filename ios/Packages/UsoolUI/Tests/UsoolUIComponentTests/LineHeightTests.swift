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

    @Test func everyLatinStyleHasTheLineHeightOfTheTable() {
        for style in UsoolFont.Style.allCases {
            for textSize in Self.sizes {
                let (type, category, label) = (textSize.type, textSize.category, textSize.label)
                let size = Self.scaledSize(style.size, relativeTo: style.relativeTo, at: category)
                let expected = style.lineHeight * size
                let measured = Self.pitch({ UsoolText(verbatim: $0, style: style) }, at: type)
                #expect(
                    abs(measured - expected) <= Self.tolerance,
                    "\(style) at \(label): expected \(expected) pt between baselines, measured \(measured)"
                )
            }
        }
    }

    @Test func richTextUsesTheSamePitchAsUsoolText() {
        for style in [UsoolFont.Style.bodyS, .caption, .bodyXS] {
            let rich = Self.pitch({ RichText($0, style: style) }, at: .large)
            let plain = Self.pitch({ UsoolText(verbatim: $0, style: style) }, at: .large)
            #expect(abs(rich - plain) <= Self.tolerance, "\(style): RichText \(rich) vs UsoolText \(plain)")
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
