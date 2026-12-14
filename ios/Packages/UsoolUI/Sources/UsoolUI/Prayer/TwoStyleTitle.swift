import SwiftUI
import UsoolDesign

/// A title in two type styles on one line ("ʿAsr · 2:24 PM", "ʿAsr · Afternoon"). `UsoolText` sets one style per
/// view; this sets the same things for two runs, so the title is not a special case: each run gets its style's font
/// and its tracking (never below the no-ligature floor, as `UsoolText` does), the tracking and the line spacing scale
/// with Dynamic Type, and the text wraps instead of truncating.
struct TwoStyleTitle: View {
    struct Run: Equatable {
        let text: String
        let style: UsoolFont.Style
        let weight: UsoolFonts.SansWeight?
        let color: Color
    }

    private let first: Run
    private let second: Run
    @ScaledMetric private var firstTracking: CGFloat
    @ScaledMetric private var secondTracking: CGFloat
    @ScaledMetric private var lineSpacing: CGFloat

    init(first: Run, second: Run) {
        self.first = first
        self.second = second
        _firstTracking = ScaledMetric(wrappedValue: UsoolFont.tracking(first.style), relativeTo: first.style.relativeTo)
        _secondTracking = ScaledMetric(
            wrappedValue: UsoolFont.tracking(second.style), relativeTo: second.style.relativeTo
        )
        _lineSpacing = ScaledMetric(
            wrappedValue: UsoolFont.lineSpacing(first.style), relativeTo: first.style.relativeTo
        )
    }

    /// The tracking `UsoolText` applies: the style's, and never below the floor that switches ligatures off.
    static func effectiveTracking(_ scaled: CGFloat) -> CGFloat { max(scaled, UsoolFont.ligatureFreeTracking) }

    static func attributed(
        first: Run, second: Run, firstTracking: CGFloat, secondTracking: CGFloat
    ) -> AttributedString {
        var one = AttributedString(first.text)
        one.font = UsoolFont.font(first.style, weight: first.weight)
        one.tracking = effectiveTracking(firstTracking)
        one.foregroundColor = first.color
        var two = AttributedString(second.text)
        two.font = UsoolFont.font(second.style, weight: second.weight)
        two.tracking = effectiveTracking(secondTracking)
        two.foregroundColor = second.color
        return one + two
    }

    var body: some View {
        Text(
            Self.attributed(
                first: first, second: second, firstTracking: firstTracking, secondTracking: secondTracking
            )
        )
            .lineSpacing(lineSpacing)
            .fixedSize(horizontal: false, vertical: true)
    }
}
