import SwiftUI
import UsoolDesign

/// One line of a school comparison: the schools that hold this position (several when they agree) and the
/// position text from the content pack.
public struct SchoolDiffRow: Identifiable, Hashable, Sendable {
    public let schools: [TagSchool]
    public let text: String

    public init(schools: [TagSchool], text: String) {
        self.schools = schools
        self.text = text
    }

    public var id: String { schools.map(\.title).joined(separator: "+") + "|" + text }
}

extension TagSchool {
    /// The school's name as people read it. Every row is attributed with this, so a ruling never floats free.
    var title: String {
        switch self {
        case .hanafi: String(localized: "Hanafi", bundle: .module)
        case .maliki: String(localized: "Maliki", bundle: .module)
        case .shafii: String(localized: "Shafiʿi", bundle: .module)
        case .hanbali: String(localized: "Hanbali", bundle: .module)
        case .unsure: String(localized: "Not sure yet", bundle: .module)
        }
    }
}

/// A topic and what each of the four schools says. The heading is optional: a comparison the pack gives no title
/// shows its topic alone. Schools that agree share one row ("Shafiʿi", "Hanbali"
/// chips stacked beside one position). The user's own school row is highlighted with its fill, a 2 pt outline
/// and the words "Your school", so colour is never the only signal. With no school, or "not sure yet", nothing
/// is highlighted.
public struct SchoolDiffCard: View {
    private let heading: String?
    private let topic: String
    private let rows: [SchoolDiffRow]
    private let userSchool: TagSchool?
    private let showsKicker: Bool
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .caption) private var chipWidth: CGFloat = 66

    /// `showsKicker: false` leaves out "The four schools" where the page already says it (Schools compared, G3-14).
    public init(
        heading: String? = nil, topic: String, rows: [SchoolDiffRow], userSchool: TagSchool?, showsKicker: Bool = true
    ) {
        self.heading = heading
        self.topic = topic
        self.rows = rows
        self.userSchool = userSchool
        self.showsKicker = showsKicker
    }

    static var highlightLabel: String { String(localized: "Your school", bundle: .module) }

    static func attribution(for row: SchoolDiffRow) -> String {
        row.schools.map(\.title).joined(separator: ", ")
    }

    func isHighlighted(_ row: SchoolDiffRow) -> Bool {
        guard let userSchool, userSchool != .unsure else { return false }
        return row.schools.contains(userSchool)
    }

    private func chip(_ school: TagSchool, highlighted: Bool) -> some View {
        UsoolText(
            verbatim: school.title, style: .micro, weight: .extrabold,
            color: school.colors.solid, alignment: .center
        )
            .padding(.vertical, UsoolSpace.scale[2])
            .padding(.horizontal, UsoolSpace.scale[3])
            .frame(width: dynamicTypeSize.isAccessibilitySize ? nil : chipWidth)
            .background(
                RoundedRectangle(cornerRadius: UsoolRadius.s, style: .continuous)
                    .fill(highlighted ? UsoolColor.Surface.card : school.colors.fill)
            )
    }

    private func rowView(_ row: SchoolDiffRow) -> some View {
        let highlighted = isHighlighted(row)
        let accent = row.schools.first(where: { $0 == userSchool })?.colors
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: UsoolSpace.scale[3]))
            : AnyLayout(HStackLayout(alignment: .top, spacing: UsoolSpace.scale[5]))
        let chips = AnyLayout(VStackLayout(alignment: .leading, spacing: UsoolSpace.scale[2]))
        let shape = RoundedRectangle(cornerRadius: UsoolRadius.m, style: .continuous)
        return layout {
            chips { ForEach(row.schools, id: \.self) { chip($0, highlighted: highlighted) } }
            VStack(alignment: .leading, spacing: UsoolSpace.scale[1]) {
                if highlighted {
                    UsoolText(
                        verbatim: Self.highlightLabel, style: .micro,
                        color: accent?.solid ?? UsoolColor.Text.primary
                    )
                }
                UsoolText(verbatim: row.text, style: .bodyXS, color: UsoolColor.Text.body, lineHeight: .declared)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(highlighted ? UsoolSpace.scale[4] : 0)
        .background { if highlighted, let accent { shape.fill(accent.fill) } }
        .overlay { if highlighted, let accent { shape.strokeBorder(accent.solid, lineWidth: 2) } }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: spokenRow(row, highlighted: highlighted)))
    }

    private func spokenRow(_ row: SchoolDiffRow, highlighted: Bool) -> String {
        let head = Self.attribution(for: row)
        return highlighted
            ? "\(head). \(Self.highlightLabel). \(row.text)"
            : "\(head). \(row.text)"
    }

    public var body: some View {
        Card {
            if showsKicker || heading != nil {
                VStack(alignment: .leading, spacing: UsoolSpace.scale[1]) {
                    if showsKicker {
                        UsoolText("The four schools", style: .kicker, color: UsoolColor.Gold.s700)
                    }
                    if let heading {
                        UsoolText(verbatim: heading, style: .headline)
                            .accessibilityAddTraits(.isHeader)
                    }
                }
            }
            UsoolText(verbatim: topic, style: .bodyS, weight: .extrabold)
            VStack(alignment: .leading, spacing: UsoolSpace.scale[4]) {
                ForEach(rows) { rowView($0) }
            }
        }
    }
}

#if DEBUG
private func previewRows() -> [SchoolDiffRow] {
    [
        SchoolDiffRow(schools: [.hanafi], text: PreviewSamples.position),
        SchoolDiffRow(schools: [.maliki], text: PreviewSamples.position),
        SchoolDiffRow(schools: [.shafii, .hanbali], text: PreviewSamples.position),
    ]
}

#Preview("No school chosen") {
    SchoolDiffCard(heading: "Heading text", topic: "Topic text", rows: previewRows(), userSchool: nil)
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("No heading") {
    SchoolDiffCard(heading: nil, topic: "Topic text", rows: previewRows(), userSchool: .maliki)
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Without the kicker (Schools compared)") {
    SchoolDiffCard(topic: "Topic text", rows: previewRows(), userSchool: nil, showsKicker: false)
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Not sure yet") {
    SchoolDiffCard(heading: "Heading text", topic: "Topic text", rows: previewRows(), userSchool: .unsure)
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Hanafi highlighted") {
    SchoolDiffCard(heading: "Heading text", topic: "Topic text", rows: previewRows(), userSchool: .hanafi)
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Maliki highlighted") {
    SchoolDiffCard(heading: "Heading text", topic: "Topic text", rows: previewRows(), userSchool: .maliki)
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Shafiʿi highlighted (grouped row)") {
    SchoolDiffCard(heading: "Heading text", topic: "Topic text", rows: previewRows(), userSchool: .shafii)
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Hanbali highlighted, AX3") {
    ScrollView {
        SchoolDiffCard(heading: "Heading text", topic: "Topic text", rows: previewRows(), userSchool: .hanbali)
            .padding(20)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility3)
}
#endif
