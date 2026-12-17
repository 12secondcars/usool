import SwiftUI
import UsoolDesign

/// How far a `BorderedList` insets its rows at the sides, from the frame each screen is drawn from.
public enum BorderedListInset {
    /// The Words and Names frames: `padding: 0 14px`.
    public static var wordsAndNames: CGFloat { UsoolSpace.scale[7] }
    /// The Heart frame.
    public static var heart: CGFloat { UsoolSpace.scale[8] }
}

private struct BorderedListInsetKey: EnvironmentKey {
    static let defaultValue: CGFloat = 0
}

private struct InsideBorderedListKey: EnvironmentKey {
    static let defaultValue = false
}

/// The bounds of the rows that mark themselves highlighted, in the order they appear. A highlighted row reports its
/// bounds up to the `BorderedList` it sits in, and the list draws the row's 2 pt border (see `BorderedList`).
struct BorderedListHighlightKey: PreferenceKey {
    static let defaultValue: [Anchor<CGRect>] = []
    static func reduce(value: inout [Anchor<CGRect>], nextValue: () -> [Anchor<CGRect>]) { value += nextValue() }
}

extension EnvironmentValues {
    /// Whether the view is a row of a `BorderedList`. A highlighted row outside one draws its own border.
    var isInBorderedList: Bool {
        get { self[InsideBorderedListKey.self] }
        set { self[InsideBorderedListKey.self] = newValue }
    }

    /// The side inset of the `BorderedList` a row sits in (0 outside one). A row that tints itself (the highlighted
    /// word) reads it to reach the list's edges.
    var borderedListInset: CGFloat {
        get { self[BorderedListInsetKey.self] }
        set { self[BorderedListInsetKey.self] = newValue }
    }
}

/// The one bordered container the Heart, Words and Names screens draw their rows in. The prototype draws these as
/// rows of one list, not as separate cards: one white surface (the standard card's fill, 1 pt `border.default` and
/// radius 20), inset at the sides, with a 1 pt hairline (`border.subtle`) between one row and the next. There is no
/// hairline after the last row: the prototype draws one there, where it doubles the container's own border.
///
/// It draws only what it is given: any number of rows, whatever they are, and it holds no text of its own. The rows
/// carry their own vertical padding (12 pt), so the container adds none.
///
/// The rows are built lazily when there are many: the container resolves them with `Group(subviews:)` and, above
/// `lazyThreshold` rows, lays them out in a `LazyVStack` inside its chrome, each row with the rule under it (none
/// under the last), so in a scroll view only the rows near the screen have their body evaluated (the 99 Names,
/// `BorderedListLazinessTests`: 7 of 99 rows built at the default size, 2 at AX5). Up to the threshold (the Heart and
/// Words lists, 7 to 16 rows) it uses a plain `VStack`: a `LazyVStack` outside a scroll view reports an estimated
/// height (measured: 25 pt too tall for three rows, and rows rounded up in a rendered picture), which the exact
/// layout of a short list, its snapshots and its measuring tests must not have. Pass the rows as the content, for
/// example a `ForEach`; do not pass a lazy stack of your own, which would count as one row and get no rules. The
/// screen keeps its scroll view and its scroll ids.
///
/// The container clips what is inside it to its rounded shape and draws its border beneath the rows. A row that tints
/// itself (a highlighted word) fills the first or last row's corner correctly under that clip, but its 2 pt border
/// cannot be drawn by the row: a rectangle's corner is cut by the list's curve and the border would stop where the
/// curve starts. So the row reports its bounds (`BorderedListHighlightKey`) and the list draws the border on top of
/// the rows, as a shape across the list's width whose outer corners are the list's own where the row touches the top
/// or the bottom of the list, and square elsewhere.
///
/// Why not hand each row its position through the environment: an environment value set on a subview of
/// `Group(subviews:)` does not reach the row's own body (checked: every row read the default), so the list works from
/// geometry instead.
///
/// - Parameter inset: the space at the left and right of the rows, `BorderedListInset` for the screen it is for.
public struct BorderedList<Content: View>: View {
    static var cornerRadius: CGFloat { CardVariant.standard.cornerRadius }
    /// More rows than this are built lazily; this many or fewer are laid out eagerly and exactly.
    static var lazyThreshold: Int { 24 }

    private let inset: CGFloat
    private let content: Content

    public init(inset: CGFloat, @ViewBuilder content: () -> Content) {
        self.inset = inset
        self.content = content()
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous)
        Group(subviews: content) { rows in
            if rows.count > Self.lazyThreshold {
                LazyVStack(alignment: .leading, spacing: 0) { items(rows) }
            } else {
                VStack(alignment: .leading, spacing: 0) { items(rows) }
            }
        }
        .environment(\.borderedListInset, inset)
        .environment(\.isInBorderedList, true)
        .padding(.horizontal, inset)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            shape.fill(CardVariant.standard.fill)
            if let border = CardVariant.standard.borderColor {
                shape.strokeBorder(border, lineWidth: CardVariant.standard.borderWidth)
            }
        }
        .overlayPreferenceValue(BorderedListHighlightKey.self) { anchors in
            GeometryReader { proxy in
                ForEach(anchors.indices, id: \.self) { index in
                    Self.highlightBorder(of: proxy[anchors[index]], in: proxy.size)
                }
            }
        }
        .clipShape(shape)
        .accessibilityElement(children: .contain)
    }

    /// Each row with the rule under it (none under the last), as one item so a lazy stack builds them together.
    private func items(_ rows: SubviewsCollection) -> some View {
        ForEach(rows.indices, id: \.self) { index in
            VStack(alignment: .leading, spacing: 0) {
                rows[index]
                if index < rows.count - 1 {
                    UsoolDivider()
                }
            }
        }
    }

    /// The border of a highlighted row: the full width of the list, the row's height, with the list's radius on the
    /// corners the row shares with the list.
    static func highlightBorderShape(
        rowTop: CGFloat, rowBottom: CGFloat, listHeight: CGFloat
    ) -> UnevenRoundedRectangle {
        let touchesTop = rowTop < 0.5
        let touchesBottom = rowBottom > listHeight - 0.5
        return UnevenRoundedRectangle(
            topLeadingRadius: touchesTop ? cornerRadius : 0, bottomLeadingRadius: touchesBottom ? cornerRadius : 0,
            bottomTrailingRadius: touchesBottom ? cornerRadius : 0, topTrailingRadius: touchesTop ? cornerRadius : 0,
            style: .continuous
        )
    }

    private static func highlightBorder(of row: CGRect, in size: CGSize) -> some View {
        highlightBorderShape(rowTop: row.minY, rowBottom: row.maxY, listHeight: size.height)
            .strokeBorder(UsoolColor.Green.s700, lineWidth: BorderedListHighlight.borderWidth)
            .frame(width: size.width, height: row.height)
            .position(x: size.width / 2, y: row.midY)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// The highlighted row's border, shared by the list and by a highlighted row that is not in a list.
enum BorderedListHighlight {
    static var borderWidth: CGFloat { 2 }
}
