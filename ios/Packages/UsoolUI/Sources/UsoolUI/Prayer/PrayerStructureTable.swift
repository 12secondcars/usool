import SwiftUI
import UsoolDesign

/// One prayer in the structure table. Every cell is a finished string from the content pack.
public struct PrayerStructureRow: Hashable, Sendable {
    public let prayer: String
    public let units: String
    public let firstTwo: String
    public let sittings: String

    public init(prayer: String, units: String, firstTwo: String, sittings: String) {
        self.prayer = prayer
        self.units = units
        self.firstTwo = firstTwo
        self.sittings = sittings
    }
}

/// The five prayers by number of units, whether the first two are aloud or silent, and where the sittings fall,
/// with the explanation of "aloud" and "silent" underneath. From accessibility text sizes (AX1 and up) the columns
/// would be unreadable, so each prayer becomes a stack of "Column: value" lines. Each row is one VoiceOver element
/// that reads its column names.
public struct PrayerStructureTable: View {
    enum Layout: Equatable { case table, stacked }

    private let columns: [String]
    private let rows: [PrayerStructureRow]
    private let note: String?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .caption) private var prayerWidth: CGFloat = 62
    @ScaledMetric(relativeTo: .caption) private var unitsWidth: CGFloat = 40
    @ScaledMetric(relativeTo: .caption) private var firstTwoWidth: CGFloat = 54

    /// - Parameter columns: the four column names, in the order prayer, units, first two, sittings.
    public init(columns: [String], rows: [PrayerStructureRow], note: String? = nil) {
        self.columns = columns
        self.rows = rows
        self.note = note
    }

    static func layout(for size: DynamicTypeSize) -> Layout { size.isAccessibilitySize ? .stacked : .table }

    private static func cells(_ row: PrayerStructureRow) -> [String] {
        [row.prayer, row.units, row.firstTwo, row.sittings]
    }

    /// "Fajr. Units: 2. First two: Aloud. Sittings: Final sitting after unit 2".
    static func rowLabel(columns: [String], row: PrayerStructureRow) -> String {
        let rest = cells(row).dropFirst().enumerated().map { offset, cell in
            let name = columns.indices.contains(offset + 1) ? columns[offset + 1] : ""
            return name.isEmpty ? cell : "\(name): \(cell)"
        }
        return ([row.prayer] + rest).joined(separator: ". ")
    }

    /// The column names, read once as the table's header row: "Prayer, Units, First two, Sittings".
    static func headerLabel(columns: [String]) -> String { columns.joined(separator: ", ") }

    private func columnName(_ index: Int) -> String { columns.indices.contains(index) ? columns[index] : "" }

    private func header(_ index: Int, width: CGFloat?, alignment: Alignment) -> some View {
        UsoolText(
            verbatim: columnName(index), style: .micro, weight: .semibold, color: UsoolColor.Text.muted,
            lineHeight: .declared
        )
            .frame(width: width, alignment: alignment)
            .frame(maxWidth: width == nil ? .infinity : nil, alignment: alignment)
    }

    private func cell(_ text: String, width: CGFloat?, alignment: Alignment, bold: Bool = false) -> some View {
        UsoolText(
            verbatim: text, style: .captionS, weight: bold ? .extrabold : nil,
            color: bold ? UsoolColor.Text.primary : UsoolColor.Text.body,
            alignment: alignment == .center ? .center : .leading, lineHeight: .declared
        )
        .frame(width: width, alignment: alignment)
        .frame(maxWidth: width == nil ? .infinity : nil, alignment: alignment)
    }

    private var tableLayout: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[4]) {
            HStack(alignment: .top, spacing: UsoolSpace.scale[3]) {
                header(0, width: prayerWidth, alignment: .leading)
                header(1, width: unitsWidth, alignment: .center)
                header(2, width: firstTwoWidth, alignment: .leading)
                header(3, width: nil, alignment: .leading)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: Self.headerLabel(columns: columns)))
            .accessibilityAddTraits([.isHeader, .isStaticText])
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                UsoolDivider()
                HStack(alignment: .top, spacing: UsoolSpace.scale[3]) {
                    cell(row.prayer, width: prayerWidth, alignment: .leading, bold: true)
                    cell(row.units, width: unitsWidth, alignment: .center)
                    cell(row.firstTwo, width: firstTwoWidth, alignment: .leading)
                    cell(row.sittings, width: nil, alignment: .leading)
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
                    UsoolText(verbatim: row.prayer, style: .bodyS, weight: .extrabold, lineHeight: .declared)
                    ForEach(Array(Self.cells(row).dropFirst().enumerated()), id: \.offset) { offset, text in
                        VStack(alignment: .leading, spacing: 0) {
                            if !columnName(offset + 1).isEmpty {
                                UsoolText(
                                    verbatim: columnName(offset + 1), style: .micro, weight: .semibold,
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
            if let note {
                UsoolText(verbatim: note, style: .captionS, color: UsoolColor.Text.muted, lineHeight: .declared)
            }
        }
    }
}

#if DEBUG
private let previewRows = PreviewSamples.structureRows.map {
    PrayerStructureRow(prayer: $0[0], units: $0[1], firstTwo: $0[2], sittings: $0[3])
}

#Preview("Table") {
    PrayerStructureTable(
        columns: PreviewSamples.structureColumns, rows: previewRows, note: PreviewSamples.structureNote
    )
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Without a note") {
    PrayerStructureTable(columns: PreviewSamples.structureColumns, rows: Array(previewRows.prefix(2)))
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Stacked, AX3") {
    ScrollView {
        PrayerStructureTable(
            columns: PreviewSamples.structureColumns, rows: previewRows, note: PreviewSamples.structureNote
        )
        .padding(20)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility3)
}
#endif
