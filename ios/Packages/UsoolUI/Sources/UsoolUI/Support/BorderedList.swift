import SwiftUI
import UsoolDesign

/// How far a `BorderedList` insets its rows at the sides, from the frame each screen is drawn from.
public enum BorderedListInset {
    /// The Words and Names frames: `padding: 0 14px`.
    public static var wordsAndNames: CGFloat { UsoolSpace.scale[7] }
    /// The Heart frame.
    public static var heart: CGFloat { UsoolSpace.scale[8] }
}

/// How a `BorderedList` lays its rows out. The caller chooses; the list never decides from the number of rows.
public enum BorderedListStack: Sendable {
    /// A `VStack`: every row is built and laid out at once, and the list has its exact height. The default, for the
    /// Heart and Words lists, which are short.
    case eager
    /// A `LazyVStack`: in a scroll view only the rows near the screen are built. For a long list (the 99 Names).
    /// Apple's advice is to start with a standard stack and to go lazy only when profiling shows a gain, because a
    /// lazy stack trades some layout correctness for it: outside a scroll view it reports an estimated height, and
    /// the height of a list it has not fully laid out is an estimate too.
    case lazy
}

private struct BorderedListInsetKey: EnvironmentKey {
    static let defaultValue: CGFloat = 0
}

private struct InsideBorderedListKey: EnvironmentKey {
    static let defaultValue = false
}

extension ContainerValues {
    /// Whether a row of a `BorderedList` marks itself highlighted (the word a lesson's link landed on). The list reads
    /// it from the row it is drawing, so it works on either stack without knowing how tall the list is.
    @Entry var borderedListHighlighted: Bool = false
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
/// Laziness is the caller's choice (`stack`). The default is `.eager`, a plain `VStack`: every row is built, the list
/// has its exact height, and its snapshots and measuring tests are exact. A screen with a long list asks for `.lazy`
/// (the G3 Names screen, 99 rows), which lays the rows out in a `LazyVStack` so that in a scroll view only the rows
/// near the screen have their body evaluated (`BorderedListLazinessTests`: the rows on the screen and a few past it,
/// never the last Name, at the default size and at AX5). The Heart and Words screens stay eager. Apple's guidance is
/// to start with a standard stack and go lazy only where profiling shows a gain, and Apple notes that lazy stacks
/// trade some layout correctness (a lazy stack outside a scroll view reports an estimated height: measured, 25 pt
/// too tall for three rows). Pass the rows as the content, for example a `ForEach`; do not pass a lazy stack of your
/// own, which would count as one row and get no rules. The screen keeps its scroll view and its scroll ids.
///
/// The container clips what is inside it to its rounded shape and draws its border beneath the rows. A row that tints
/// itself (a highlighted word) fills the first or last row's corner correctly under that clip, but its 2 pt border
/// cannot be drawn by the row: a rectangle's corner is cut by the list's curve and the border would stop where the
/// curve starts. So the row says it is highlighted (the container value `borderedListHighlighted`), and the list draws
/// the border over that row, across the list's width, with the list's own corner radius on the corners the row
/// shares with the list: the top two for the first row, the bottom two for the last, none for a row between. The list
/// knows which row is first and last from the identity of the subviews it is given, read only for a highlighted row,
/// so it needs neither the list's total height nor a preference, and a plain row makes the lazy stack resolve nothing
/// past the screen. The rules are drawn the same way: every row has one under it, the stack is pulled up by one
/// hairline so the last one falls outside the container and is clipped, and nothing asks which row is last.
///
/// Why not hand each row its position through the environment: an environment value set on a subview of
/// `Group(subviews:)` does not reach the row's own body (checked: every row read the default). A container value
/// is the channel that does go the other way, from the row to the list.
///
/// - Parameters:
///   - inset: the space at the left and right of the rows, `BorderedListInset` for the screen it is for.
///   - stack: `.eager` (the default) or `.lazy`.
public struct BorderedList<Content: View>: View {
    static var cornerRadius: CGFloat { CardVariant.standard.cornerRadius }

    private let inset: CGFloat
    private let stack: BorderedListStack
    private let content: Content

    public init(inset: CGFloat, stack: BorderedListStack = .eager, @ViewBuilder content: () -> Content) {
        self.inset = inset
        self.stack = stack
        self.content = content()
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous)
        Group(subviews: content) { rows in
            switch stack {
            case .eager: VStack(alignment: .leading, spacing: 0) { items(rows) }
            case .lazy: LazyVStack(alignment: .leading, spacing: 0) { items(rows) }
            }
        }
        // The last row's rule is drawn like the others, then falls below the container and is clipped.
        .padding(.bottom, -UsoolDivider.thickness)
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
        .clipShape(shape)
        .accessibilityElement(children: .contain)
    }

    /// Each row with the rule under it and, on a highlighted row, its border, as one item so a lazy stack builds them
    /// together. The rule under the last row is clipped by the container (see `body`). Rows are identified by the
    /// subview they are, not by their position.
    private func items(_ rows: SubviewsCollection) -> some View {
        ForEach(rows) { row in
            VStack(alignment: .leading, spacing: 0) {
                row.overlay {
                    if row.containerValues.borderedListHighlighted {
                        Self.highlightBorder(
                            isFirst: row.id == rows.first?.id, isLast: row.id == rows.last?.id, inset: inset
                        )
                    }
                }
                UsoolDivider()
            }
        }
    }

    /// The border of a highlighted row: the full width of the list, the row's height, with the list's radius on the
    /// corners the row shares with the list.
    static func highlightBorderShape(isFirst: Bool, isLast: Bool) -> UnevenRoundedRectangle {
        UnevenRoundedRectangle(
            topLeadingRadius: isFirst ? cornerRadius : 0, bottomLeadingRadius: isLast ? cornerRadius : 0,
            bottomTrailingRadius: isLast ? cornerRadius : 0, topTrailingRadius: isFirst ? cornerRadius : 0,
            style: .continuous
        )
    }

    private static func highlightBorder(isFirst: Bool, isLast: Bool, inset: CGFloat) -> some View {
        highlightBorderShape(isFirst: isFirst, isLast: isLast)
            .strokeBorder(UsoolColor.Green.s700, lineWidth: BorderedListHighlight.borderWidth)
            .padding(.horizontal, -inset)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// The highlighted row's border, shared by the list and by a highlighted row that is not in a list.
enum BorderedListHighlight {
    static var borderWidth: CGFloat { 2 }
}
