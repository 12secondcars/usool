import SwiftUI
import UsoolDesign

/// The line that ends every page where the schools differ ("This page follows the Maliki school ... All four are
/// sound ..."). The words come from the content pack and are shown as given; this view only styles them and
/// renders the Markdown emphasis (the book title is italic).
public struct SchoolFooter: View {
    private let text: String
    @ScaledMetric(relativeTo: .caption) private var lineSpacing = UsoolFont.lineSpacing(.captionS)

    public init(_ text: String) { self.text = text }

    static func attributed(_ markdown: String) -> AttributedString {
        let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnly)
        return (try? AttributedString(markdown: markdown, options: options)) ?? AttributedString(markdown)
    }

    public var body: some View {
        Text(Self.attributed(text))
            .font(UsoolFont.font(.captionS))
            .lineSpacing(lineSpacing)
            .foregroundStyle(UsoolColor.Text.muted)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, UsoolSpace.scale[6])
            .padding(.vertical, UsoolSpace.scale[5])
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: UsoolRadius.m, style: .continuous).fill(UsoolColor.Surface.canvas)
            )
            .accessibilityElement(children: .combine)
    }
}

#if DEBUG
#Preview("Standard footer") {
    SchoolFooter(PreviewSamples.schoolFooter)
        .padding(20)
        .background(UsoolColor.Surface.card)
}

#Preview("Standard footer, AX3") {
    ScrollView {
        SchoolFooter(PreviewSamples.schoolFooter).padding(20)
    }
    .background(UsoolColor.Surface.card)
    .dynamicTypeSize(.accessibility3)
}
#endif
