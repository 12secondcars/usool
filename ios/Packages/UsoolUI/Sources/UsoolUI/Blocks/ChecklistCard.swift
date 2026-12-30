import SwiftUI
import UsoolDesign

/// Items with a marker on the left: a dot, or a number for an ordered list. Inline bold and italic are honoured.
struct MarkedList: View {
    enum Marker: Sendable {
        case bullet, numbered
    }

    let items: [String]
    let marker: Marker
    var style: UsoolFont.Style = .bodyXS
    var color: Color = UsoolColor.Text.body
    @ScaledMetric(relativeTo: .body) private var markerWidth: CGFloat = 20

    func markerText(at index: Int) -> String {
        marker == .bullet ? "•" : "\(index + 1)."
    }

    var body: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[3]) {
            ForEach(items.indices, id: \.self) { index in
                HStack(alignment: .firstTextBaseline, spacing: 0) {
                    UsoolText(verbatim: markerText(at: index), style: style, color: color, lineHeight: .declared)
                        .frame(width: markerWidth, alignment: .leading)
                        .accessibilityHidden(marker == .bullet)
                    RichText(items[index], style: style, color: color)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}

/// A white card holding a short list: "Before you start", "What breaks wudu". An optional title sits on top and an
/// optional closing note below. Text comes in from reviewed content.
public struct ChecklistCard: View {
    public enum Style: Sendable {
        case bullets, numbered
    }

    private let title: String?
    private let items: [String]
    private let style: Style
    private let note: String?

    public init(title: String? = nil, items: [String], style: Style = .bullets, note: String? = nil) {
        self.title = title
        self.items = items
        self.style = style
        self.note = note
    }

    public var body: some View {
        Card {
            VStack(alignment: .leading, spacing: UsoolSpace.scale[5]) {
                if let title {
                    UsoolText(verbatim: title, style: .bodyS, weight: .extrabold)
                        .accessibilityAddTraits(.isHeader)
                }
                MarkedList(items: items, marker: style == .bullets ? .bullet : .numbered)
            }
            if let note {
                RichText(note, style: .bodyXS, color: UsoolColor.Text.secondary)
            }
        }
    }
}

#if DEBUG
#Preview("Bullets with a title") {
    ChecklistCard(
        title: "Before you start",
        items: [
            "First item in the list.",
            "A second item that is long enough to wrap onto another line of text.",
            "A **bold** word.",
        ]
    )
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Numbered with a note") {
    ChecklistCard(
        items: ["First item.", "Second item.", "Third item."], style: .numbered,
        note: "A closing note that says what the list means, with one **bold** word."
    )
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Bullets, AX5") {
    ScrollView {
        ChecklistCard(title: "Before you start", items: ["First item in the list.", "Second item in the list."])
            .padding(20)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility5)
}
#endif
