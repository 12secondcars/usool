import SwiftUI
import UsoolDesign

/// The container the Heart screen's vices, virtues and character traits sit in. The prototype draws them as rows of
/// one bordered list, not as separate cards: one white surface (the standard card's fill, 1 pt border and radius 20),
/// inset 16 pt at the sides, with a 1 pt rule between one row and the next (and none after the last, where the
/// prototype's rule would double the border).
///
/// It draws only what it is given: any number of rows, whatever they are. It holds no text of its own. The rows
/// (`ViceCard`, `VirtueCard`) carry their own vertical padding, so the list adds none.
public struct HeartEntryList<Content: View>: View {
    static var inset: CGFloat { UsoolSpace.scale[8] }
    static var cornerRadius: CGFloat { CardVariant.standard.cornerRadius }

    private let content: Content

    public init(@ViewBuilder content: () -> Content) {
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
        .padding(.horizontal, Self.inset)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(shape.fill(CardVariant.standard.fill))
        .overlay {
            if let border = CardVariant.standard.borderColor {
                shape.strokeBorder(border, lineWidth: CardVariant.standard.borderWidth)
            }
        }
        .accessibilityElement(children: .contain)
    }
}
