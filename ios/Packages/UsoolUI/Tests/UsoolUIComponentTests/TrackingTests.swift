import SwiftUI
import Testing
import UIKit
import UsoolDesign
@testable import UsoolUI

/// G2-50. The table's negative tracking (-0.01 em on `titleM`, `titleS` and `headline`, -0.02 em on `display` and
/// `titleL`) must reach the screen. A non-zero tracking, negative as well as positive, already turns off the "fi" and
/// "fl" ligatures (PRD §9 #14), so the hairline floor is only needed where the table has no tracking at all.
///
/// Measured on a rendered title, by width through `UIHostingController`. Tracking adds the same amount after every
/// glyph, so when no ligature is drawn the width moves by exactly `glyphs × change in tracking`. A ligature merges
/// two glyphs into one, so the width then moves by less.
@MainActor
@Suite("Tracking")
struct TrackingTests {
    private static let sample = "Hanafi five fifth flow fi fl"

    /// Widths come from `sizeThatFits`, which rounds to the device pixel (1/3 pt). That is why the comparisons below
    /// use a tolerance (0.4 pt over about 28 glyphs) and not an exact match, except where both sides are the same
    /// drawing (0.05 pt).
    private static func width(_ view: some View, size: DynamicTypeSize = .large) -> CGFloat {
        UsoolFonts.register()
        let host = UIHostingController(rootView: view.fixedSize().environment(\.dynamicTypeSize, size))
        return host.sizeThatFits(in: CGSize(width: 10_000, height: 10_000)).width
    }

    private static func plain(_ style: UsoolFont.Style, tracking: CGFloat, size: DynamicTypeSize = .large) -> CGFloat {
        Self.width(Text(verbatim: Self.sample).font(UsoolFont.font(style)).tracking(tracking), size: size)
    }

    private static var glyphs: CGFloat { CGFloat(Self.sample.count) }

    @Test func positiveSpacingUsesKerningAndTheRestTracking() {
        #expect(UsoolTrackingModifier.usesKerning(base: UsoolFont.tracking(.kicker)))
        #expect(UsoolFont.tracking(.kicker) > 0)
        for style in [UsoolFont.Style.display, .titleL, .titleM, .titleS, .headline] {
            #expect(!UsoolTrackingModifier.usesKerning(base: UsoolFont.tracking(style)), "\(style)")
        }
        // The ligature-free hairline (a style with no tracking) stays `tracking`.
        #expect(!UsoolTrackingModifier.usesKerning(base: 0))
    }

    @Test func negativeTrackingNarrowsTitlesAsTheTableSays() {
        for style in [UsoolFont.Style.display, .titleL, .titleM, .titleS, .headline] {
            let drawn = Self.width(UsoolText(verbatim: Self.sample, style: style))
            let atZero = Self.plain(style, tracking: 0)
            #expect(drawn < atZero - 1, "\(style): \(drawn) pt drawn, \(atZero) pt at tracking 0")
            // And it is the table's tracking, not just some narrowing: the same text at `trackingEm × size`.
            let table = Self.plain(style, tracking: UsoolFont.tracking(style))
            #expect(abs(drawn - table) < 0.05, "\(style): \(drawn) pt drawn, \(table) pt at the table's tracking")
        }
    }

    /// Why the floor is only for tracking 0: moving from the table's tracking to +0.01 pt changes the width by exactly
    /// `glyphs × (0.01 - table)` (no ligature at either), while moving from 0 to +0.01 pt changes it by more than
    /// 0.01 per glyph, because at 0 the font draws "fi" and "fl" as single glyphs and the tracking turns them into two.
    @Test func ligatureEvidence() {
        for style in [UsoolFont.Style.display, .titleL, .titleM, .titleS, .headline] {
            let table = UsoolFont.tracking(style)
            let negative = Self.plain(style, tracking: table)
            let hairline = Self.plain(style, tracking: 0.01)
            let zero = Self.plain(style, tracking: 0)
            #expect(
                abs((hairline - negative) - Self.glyphs * (0.01 - table)) < 0.4,
                "\(style): negative \(negative), hairline \(hairline)"
            )
            #expect(abs((hairline - zero) - Self.glyphs * 0.01) > 0.5, "\(style): zero \(zero), hairline \(hairline)")
        }
    }

    /// The tracking scales with Dynamic Type; at AX3 a title is still narrower than its zero-tracking width.
    @Test func titlesStillNarrowAtAccessibilitySize() {
        for style in [UsoolFont.Style.titleL, .titleM] {
            let drawn = Self.width(UsoolText(verbatim: Self.sample, style: style), size: .accessibility3)
            let atZero = Self.plain(style, tracking: 0, size: .accessibility3)
            #expect(drawn < atZero - 1, "\(style): \(drawn) pt drawn, \(atZero) pt at tracking 0 (AX3)")
        }
    }

    /// `RichText` tracks through the same modifier, so a title style narrows like `UsoolText`.
    @Test func richTextNarrowsTitlesLikeUsoolText() {
        for style in [UsoolFont.Style.titleL, .titleM, .headline] {
            let rich = Self.width(RichText(Self.sample, style: style))
            let text = Self.width(UsoolText(verbatim: Self.sample, style: style))
            let atZero = Self.plain(style, tracking: 0)
            #expect(rich < atZero - 1, "\(style): \(rich) pt rich, \(atZero) pt at tracking 0")
            #expect(abs(rich - text) < 0.4, "\(style): \(rich) pt rich, \(text) pt UsoolText")
        }
    }

    @Test func stylesWithNoTrackingStillGetTheHairline() {
        for style in [UsoolFont.Style.body, .bodyL, .caption] {
            let drawn = Self.width(UsoolText(verbatim: Self.sample, style: style))
            let hairline = Self.plain(style, tracking: UsoolFont.ligatureFreeTracking)
            #expect(abs(drawn - hairline) < 0.05, "\(style): \(drawn) pt drawn, \(hairline) pt with the hairline")
        }
    }
}
