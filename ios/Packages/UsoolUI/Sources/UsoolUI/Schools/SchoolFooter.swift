import SwiftUI
import UsoolDesign

/// The line that ends every page where the schools differ ("This page follows the Maliki school ... All four are
/// sound ..."). The words come from the content pack and are shown as given; this view only styles them and
/// renders the Markdown emphasis (the book title is italic).
public struct SchoolFooter: View {
    /// Where the note sits: inside a lesson's card (a canvas inset), or on the page itself (a white box with a
    /// border, Schools compared, G3-14).
    public enum Placement: Sendable { case card, page }

    private let text: String
    private let placement: Placement

    public init(_ text: String, placement: Placement = .card) {
        self.text = text
        self.placement = placement
    }

    static func attributed(_ markdown: String) -> AttributedString {
        let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnly)
        return (try? AttributedString(markdown: markdown, options: options)) ?? AttributedString(markdown)
    }

    public var body: some View {
        Text(Self.attributed(text))
            .font(UsoolFont.font(.captionS))
            .usoolLineHeight(.captionS)
            .foregroundStyle(UsoolColor.Text.muted)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, UsoolSpace.scale[6])
            .padding(.vertical, UsoolSpace.scale[5])
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                let shape = RoundedRectangle(cornerRadius: UsoolRadius.m, style: .continuous)
                switch placement {
                case .card: shape.fill(UsoolColor.Surface.canvas)
                case .page: shape.fill(UsoolColor.Surface.card).overlay(shape.strokeBorder(UsoolColor.Border.default))
                }
            }
            .accessibilityElement(children: .combine)
    }
}

#if DEBUG
#Preview("Standard footer") {
    SchoolFooter(PreviewSamples.schoolFooter)
        .padding(20)
        .background(UsoolColor.Surface.card)
}

#Preview("On the page") {
    SchoolFooter(PreviewSamples.schoolFooter, placement: .page)
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Standard footer, AX3") {
    ScrollView {
        SchoolFooter(PreviewSamples.schoolFooter).padding(20)
    }
    .background(UsoolColor.Surface.card)
    .dynamicTypeSize(.accessibility3)
}
#endif
