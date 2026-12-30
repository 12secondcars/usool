import SwiftUI
import UsoolDesign

/// The one place the type table's tracking reaches a `Text` (G2-50, G2-63). `UsoolText` and `RichText` both use it, so
/// a style tracks the same wherever it is drawn.
///
/// The table's own tracking (-0.01 em on `titleM`, `titleS` and `headline`, -0.02 em on `display` and `titleL`) is
/// applied where it is non-zero. Any non-zero tracking already turns the "fi" and "fl" ligatures off (PRD §9 #14),
/// so `UsoolFont.ligatureFreeTracking` stands in only where the table has none.
///
/// The tracking scales with Dynamic Type. `ScaledMetric` rounds what it returns to the device pixel (1/3 pt), which
/// would turn -0.22 pt into -0.33 pt, so it scales a large reference and the tracking is multiplied by the exact ratio.
struct UsoolTrackingModifier: ViewModifier {
    /// The reference `@ScaledMetric` scales: a large one, so the device-pixel rounding it applies is negligible.
    static let scaleReference: CGFloat = 1000

    private let baseTracking: CGFloat
    @ScaledMetric private var reference: CGFloat

    init(style: UsoolFont.Style) {
        baseTracking = UsoolFont.tracking(style)
        _reference = ScaledMetric(wrappedValue: Self.scaleReference, relativeTo: style.relativeTo)
    }

    /// The one rule: the style's own tracking scaled by the exact ratio `reference / scaleReference`, or the
    /// ligature-free hairline where the style has none. `TwoStyleTitle` uses it too, for each of its runs.
    static func tracking(base: CGFloat, reference: CGFloat) -> CGFloat {
        base == 0 ? UsoolFont.ligatureFreeTracking : base * reference / scaleReference
    }

    private var tracking: CGFloat { Self.tracking(base: baseTracking, reference: reference) }

    /// Positive spacing (the kicker's 0.06 em) is `kerning`, the rest `tracking` (H-42 i). With `tracking` the catalog
    /// audit reported the tracked kickers ('TAB 2 OF 5 · BOTTOM BAR', 'YOUR FIRST THREE LESSONS', 'WHEN YOU OBEY') as
    /// clipped; with `kerning` it does not. Frame, ink and accessibility label measure the same either way and no
    /// snapshot moves, so why the audit differs is not known (G2-77). Kickers are capitals, so the "fi" and "fl"
    /// ligatures `kerning` keeps do not occur. The titles' negative tracking and the ligature-free hairline stay
    /// `tracking`.
    static func usesKerning(base: CGFloat) -> Bool { base > 0 }

    @ViewBuilder func body(content: Content) -> some View {
        if Self.usesKerning(base: baseTracking) {
            content.kerning(tracking)
        } else {
            content.tracking(tracking)
        }
    }
}

extension View {
    /// Tracking for `style` from the type table, scaled with Dynamic Type; the ligature-free hairline where the table
    /// has none. Apply to text drawn in a `UsoolFont` style.
    func usoolTracking(_ style: UsoolFont.Style) -> some View {
        modifier(UsoolTrackingModifier(style: style))
    }
}
