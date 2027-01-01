import SwiftUI
import UsoolDesign

/// A term with its Arabic, as `Lesson.dc.html` draws the three dimensions: the Arabic in a 52 pt green tile at the
/// card's left, beside the term with its gloss ("Islam · the body") and the text. At accessibility sizes the tile
/// stands above the words. The Arabic comes from reviewed content; this view never edits it.
public struct ArabicTermCard: View {
    static let tileSize: CGFloat = 52

    private let arabic: String
    private let name: String
    private let gloss: String?
    private let text: String?
    @ScaledMetric(relativeTo: .title3) private var tile = ArabicTermCard.tileSize
    @Environment(\.dynamicTypeSize) private var typeSize

    /// - Parameters:
    ///   - name: the term as the heading shows it, numbered already if the list is numbered.
    public init(arabic: String, name: String, gloss: String?, text: String?) {
        self.arabic = arabic
        self.name = name
        self.gloss = gloss
        self.text = text
    }

    /// The compact card: 16 pt at the sides, as the frame's 16 pt.
    public var body: some View {
        Card(compact: true) {
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: UsoolSpace.scale[6]) {
                    tileView
                    words
                }
            } else {
                HStack(alignment: .top, spacing: UsoolSpace.scale[7]) {
                    tileView
                    words
                }
            }
        }
    }

    private var tileView: some View {
        ArabicText(arabic, style: .s, color: UsoolColor.Green.s700, isCentered: true)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .frame(width: tile, height: tile)
            .background(
                RoundedRectangle(cornerRadius: UsoolRadius.l, style: .continuous).fill(UsoolColor.Surface.greenTint)
            )
    }

    /// The term in the heading's weight, then " · gloss" smaller and muted, as one text so it wraps as one line.
    private var heading: Text {
        var term = AttributedString(name)
        term.font = UsoolFont.font(.bodyL, weight: .extrabold)
        term.foregroundColor = UsoolColor.Text.primary
        if let gloss {
            var rest = AttributedString(" · \(gloss)")
            rest.font = UsoolFont.font(.caption, weight: .semibold)
            rest.foregroundColor = UsoolColor.Text.muted
            term += rest
        }
        return Text(term)
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[2]) {
            heading
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            if let text { RichText(text, style: .bodyXS) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#if DEBUG
#Preview("Three terms") {
    VStack(spacing: 10) {
        ArabicTermCard(arabic: PreviewSamples.termIslam, name: "Term", gloss: "its gloss", text: "A line about it.")
        ArabicTermCard(arabic: PreviewSamples.termIman, name: "Term", gloss: "its gloss", text: "A line about it.")
        ArabicTermCard(arabic: PreviewSamples.termIhsan, name: "Term", gloss: nil, text: nil)
    }
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("AX5") {
    ArabicTermCard(arabic: PreviewSamples.termIslam, name: "Term", gloss: "its gloss", text: "A line about it.")
        .padding(20)
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility5)
}
#endif
