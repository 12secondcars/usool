import SwiftUI

/// Sets the distance between baselines to `lineHeight × size` from 03 §3.2, with the platform's own line-height API
/// (iOS 26, `View.lineHeight(_:)` and `AttributedString.LineHeight.exact(points:)`). The points scale with Dynamic
/// Type exactly as the style's font does, because both follow the same system text style.
struct UsoolLineHeight: ViewModifier {
    /// The distance between baselines at the default text size, kept readable so a test can see what a view applies.
    let base: CGFloat
    @ScaledMetric private var points: CGFloat

    init(base: CGFloat, relativeTo textStyle: Font.TextStyle) {
        self.base = base
        _points = ScaledMetric(wrappedValue: base, relativeTo: textStyle)
    }

    init(style: UsoolFont.Style) {
        self.init(base: UsoolFont.lineHeightPoints(style), relativeTo: style.relativeTo)
    }

    func body(content: Content) -> some View {
        content.lineHeight(.exact(points: points))
    }
}

extension View {
    /// The table's line height for a Latin type style (03 §3.2), for prose the design declares a line height for
    /// (rule B, ADR 025). Reach it through `UsoolText(lineHeight: .declared)`, `RichText` or `SchoolFooter`. Labels and
    /// other single-line UI text do not use it: they keep the font's own line, as the prototype's CSS `normal` does.
    public func usoolLineHeight(_ style: UsoolFont.Style) -> some View {
        modifier(UsoolLineHeight(style: style))
    }
}
