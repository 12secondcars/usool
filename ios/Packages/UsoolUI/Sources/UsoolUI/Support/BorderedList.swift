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

extension EnvironmentValues {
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
/// carry their own vertical padding (12 pt), so the container adds none. The screen supplies the rows, so it keeps its
/// own lazy stack and scroll ids.
///
/// The container clips what is inside it to its rounded shape and draws its border beneath the rows, so a row that
/// tints itself (a highlighted word) fills the first or last row's corner correctly and its own border covers the
/// list's.
///
/// - Parameter inset: the space at the left and right of the rows, `BorderedListInset` for the screen it is for.
public struct BorderedList<Content: View>: View {
    static var cornerRadius: CGFloat { CardVariant.standard.cornerRadius }

    private let inset: CGFloat
    private let content: Content

    public init(inset: CGFloat, @ViewBuilder content: () -> Content) {
        self.inset = inset
        self.content = content()
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous)
        Group(subviews: content) { rows in
            VStack(alignment: .leading, spacing: 0) {
                ForEach(rows.indices, id: \.self) { index in
                    rows[index]
                    if index < rows.count - 1 {
                        UsoolDivider()
                    }
                }
            }
        }
        .environment(\.borderedListInset, inset)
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
}
