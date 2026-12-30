import SwiftUI
import UsoolDesign

/// A title in two type styles on one line ("ʿAsr · 2:24 PM", "ʿAsr · Afternoon"). `UsoolText` sets one style per
/// view; this sets the same things for two runs, so the title is not a special case: each run gets its style's font
/// and its tracking by the one rule `UsoolText` uses (`UsoolTrackingModifier.tracking`: the table's own tracking,
/// negative included, and the no-ligature hairline only where the table has none), the tracking scales with Dynamic
/// Type by the exact ratio, the line is the font's own (rule B: the frame declares no line height for a title), and
/// the text wraps instead of truncating.
struct TwoStyleTitle: View {
    struct Run: Equatable {
        let text: String
        let style: UsoolFont.Style
        let weight: UsoolFonts.SansWeight?
        let color: Color
    }

    private let first: Run
    private let second: Run
    @ScaledMetric private var firstReference: CGFloat
    @ScaledMetric private var secondReference: CGFloat

    init(first: Run, second: Run) {
        self.first = first
        self.second = second
        _firstReference = ScaledMetric(
            wrappedValue: UsoolTrackingModifier.scaleReference, relativeTo: first.style.relativeTo
        )
        _secondReference = ScaledMetric(
            wrappedValue: UsoolTrackingModifier.scaleReference, relativeTo: second.style.relativeTo
        )
    }

    /// `firstReference` and `secondReference` are each run's scaled `UsoolTrackingModifier.scaleReference`.
    static func attributed(
        first: Run, second: Run, firstReference: CGFloat, secondReference: CGFloat
    ) -> AttributedString {
        var one = AttributedString(first.text)
        one.font = UsoolFont.font(first.style, weight: first.weight)
        one.tracking = UsoolTrackingModifier.tracking(base: UsoolFont.tracking(first.style), reference: firstReference)
        one.foregroundColor = first.color
        var two = AttributedString(second.text)
        two.font = UsoolFont.font(second.style, weight: second.weight)
        two.tracking = UsoolTrackingModifier.tracking(
            base: UsoolFont.tracking(second.style), reference: secondReference
        )
        two.foregroundColor = second.color
        return one + two
    }

    var body: some View {
        Text(
            Self.attributed(
                first: first, second: second, firstReference: firstReference, secondReference: secondReference
            )
        )
            .fixedSize(horizontal: false, vertical: true)
    }
}
