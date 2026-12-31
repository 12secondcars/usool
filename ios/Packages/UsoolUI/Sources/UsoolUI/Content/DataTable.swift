import SwiftUI
import UsoolDesign

/// A 2 to 4 column table inside a card. The first column names the row and is bold. At accessibility text sizes
/// the columns would be unreadable, so each row becomes a stack of "Column: value" lines instead. Every cell is
/// a finished string from the content pack. Each row is one VoiceOver element that reads its column names.
public struct DataTable: View {
    enum Layout: Equatable { case table, stacked }

    private let columns: [String]
    private let rows: [[String]]
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    public init(columns: [String], rows: [[String]]) {
        self.columns = columns
        self.rows = rows
    }

    static func layout(for size: DynamicTypeSize) -> Layout { size.isAccessibilitySize ? .stacked : .table }

    /// "Fajr. Units: 2. First two: Cell text". The first cell is the row's name; the rest carry their column name.
    static func rowLabel(columns: [String], row: [String]) -> String {
        guard let first = row.first else { return "" }
        let rest = row.dropFirst().enumerated().map { offset, cell in
            let name = columns.indices.contains(offset + 1) ? columns[offset + 1] : ""
            return name.isEmpty ? cell : "\(name): \(cell)"
        }
        return ([first] + rest).joined(separator: ". ")
    }

    /// The column names, read once as the table's header row: "Prayer, Units, First two, Sittings".
    static func headerLabel(columns: [String]) -> String { columns.joined(separator: ", ") }

    private func cell(_ text: String, isFirst: Bool) -> some View {
        UsoolText(
            verbatim: text, style: .captionS, weight: isFirst ? .extrabold : nil,
            color: isFirst ? UsoolColor.Text.primary : UsoolColor.Text.body, lineHeight: .declared
        )
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var tableLayout: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[4]) {
            HStack(alignment: .top, spacing: UsoolSpace.scale[3]) {
                ForEach(Array(columns.enumerated()), id: \.offset) { _, name in
                    UsoolText(
                        verbatim: name, style: .micro, weight: .semibold, color: UsoolColor.Text.muted,
                        lineHeight: .declared
                    )
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: Self.headerLabel(columns: columns)))
            .accessibilityAddTraits([.isHeader, .isStaticText])
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                UsoolDivider()
                HStack(alignment: .top, spacing: UsoolSpace.scale[3]) {
                    ForEach(Array(row.enumerated()), id: \.offset) { index, text in
                        cell(text, isFirst: index == 0)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: Self.rowLabel(columns: columns, row: row)))
                .accessibilityAddTraits(.isStaticText)
            }
        }
    }

    private var stackedLayout: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[6]) {
            ForEach(Array(rows.enumerated()), id: \.offset) { position, row in
                if position > 0 { UsoolDivider() }
                VStack(alignment: .leading, spacing: UsoolSpace.scale[2]) {
                    if let first = row.first {
                        UsoolText(verbatim: first, style: .bodyS, weight: .extrabold, lineHeight: .declared)
                    }
                    ForEach(Array(row.dropFirst().enumerated()), id: \.offset) { offset, text in
                        VStack(alignment: .leading, spacing: 0) {
                            if columns.indices.contains(offset + 1) {
                                UsoolText(
                                    verbatim: columns[offset + 1], style: .micro, weight: .semibold,
                                    color: UsoolColor.Text.muted, lineHeight: .declared
                                )
                            }
                            UsoolText(
                                verbatim: text, style: .captionS, color: UsoolColor.Text.body, lineHeight: .declared
                            )
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: Self.rowLabel(columns: columns, row: row)))
                .accessibilityAddTraits(.isStaticText)
            }
        }
    }

    public var body: some View {
        Card {
            switch Self.layout(for: dynamicTypeSize) {
            case .table: tableLayout
            case .stacked: stackedLayout
            }
        }
    }
}

#Preview("Four columns") {
    DataTable(
        columns: ["Prayer", "Units", "First two", "Sittings"],
        rows: [["Fajr", "2", "Cell text", "Cell text"], ["Dhuhr", "4", "Cell text", "Cell text"]]
    )
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Two columns") {
    DataTable(
        columns: ["Generally", "Animals"],
        rows: [["Permitted", "Cell text"], ["Forbidden", "Cell text"]]
    )
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Stacked, AX3") {
    ScrollView {
        DataTable(
            columns: ["Prayer", "Units", "First two", "Sittings"],
            rows: [["Fajr", "2", "Cell text", "Cell text"], ["Dhuhr", "4", "Cell text", "Cell text"]]
        )
        .padding(20)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility3)
}
