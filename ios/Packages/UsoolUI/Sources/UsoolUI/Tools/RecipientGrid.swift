import SwiftUI
import UsoolDesign

/// "Who can receive it": the categories of zakah recipients as wrapping chips. The title and every category are
/// finished strings from the content pack; this view describes nothing itself.
public struct RecipientGrid: View {
    static var titleTraits: AccessibilityTraits { .isHeader }

    private let title: String
    let items: [String]

    public init(title: String, items: [String]) {
        self.title = title
        self.items = items
    }

    private var chipShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: UsoolRadius.m, style: .continuous)
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[4]) {
            UsoolText(verbatim: title, style: .bodyS, weight: .extrabold)
                .accessibilityAddTraits(Self.titleTraits)
                .accessibilityHeading(.h3)
            FlowLayout(spacing: UsoolSpace.scale[3]) {
                ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                    UsoolText(verbatim: item, style: .captionS, weight: .semibold)
                        .padding(.horizontal, UsoolSpace.scale[5])
                        .padding(.vertical, UsoolSpace.scale[3])
                        .background(chipShape.fill(UsoolColor.Surface.card))
                        .overlay(chipShape.strokeBorder(UsoolColor.Border.default, lineWidth: 1))
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
    }
}

#if DEBUG
#Preview("Eight categories") {
    RecipientGrid(title: PreviewSamples.recipientsTitle, items: PreviewSamples.recipientsItems)
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Two categories") {
    RecipientGrid(title: "Title", items: ["Recipient name", "Another recipient name"])
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("AX5") {
    ScrollView {
        RecipientGrid(title: PreviewSamples.recipientsTitle, items: PreviewSamples.recipientsItems)
            .padding(20)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility5)
}
#endif
