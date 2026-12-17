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

    private static func width(_ view: some View) -> CGFloat {
        UsoolFonts.register()
        let host = UIHostingController(rootView: view.fixedSize().environment(\.dynamicTypeSize, .large))
        return host.sizeThatFits(in: CGSize(width: 10_000, height: 10_000)).width
    }

    private static func plain(_ style: UsoolFont.Style, tracking: CGFloat) -> CGFloat {
        Self.width(Text(verbatim: Self.sample).font(UsoolFont.font(style)).tracking(tracking))
    }

    private static var glyphs: CGFloat { CGFloat(Self.sample.count) }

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

    /// Why the floor is only for tracking 0: moving from -0.22 pt to +0.01 pt changes the width by exactly
    /// 0.23 pt per glyph (no ligature at either), while moving from 0 to +0.01 pt changes it by more than 0.01 per
    /// glyph, because at 0 the font draws "fi" and "fl" as single glyphs and the tracking turns them into two.
    @Test func ligatureEvidence() {
        let negative = Self.plain(.titleM, tracking: -0.22)
        let hairline = Self.plain(.titleM, tracking: 0.01)
        let zero = Self.plain(.titleM, tracking: 0)
        #expect(abs((hairline - negative) - Self.glyphs * 0.23) < 0.4, "negative \(negative), hairline \(hairline)")
        #expect(abs((hairline - zero) - Self.glyphs * 0.01) > 0.5, "zero \(zero), hairline \(hairline)")
    }

    @Test func stylesWithNoTrackingStillGetTheHairline() {
        for style in [UsoolFont.Style.body, .bodyL, .caption] {
            let drawn = Self.width(UsoolText(verbatim: Self.sample, style: style))
            let hairline = Self.plain(style, tracking: UsoolFont.ligatureFreeTracking)
            #expect(abs(drawn - hairline) < 0.05, "\(style): \(drawn) pt drawn, \(hairline) pt with the hairline")
        }
    }
}
