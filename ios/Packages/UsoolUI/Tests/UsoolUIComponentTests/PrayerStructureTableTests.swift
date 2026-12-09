import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("PrayerStructureTable")
struct PrayerStructureTableTests {
    private var rows: [PrayerStructureRow] {
        PreviewSamples.structureRows.map {
            PrayerStructureRow(prayer: $0[0], units: $0[1], firstTwo: $0[2], sittings: $0[3])
        }
    }

    private var table: PrayerStructureTable {
        PrayerStructureTable(columns: PreviewSamples.structureColumns, rows: rows, note: PreviewSamples.structureNote)
    }

    @Test func tableAtDefaultAndStackedAtAX3() {
        assertSnapshot(of: table.padding(20), name: "structure_table")
    }

    /// Two rows only: five stacked rows at AX5 are taller than the renderer's texture limit.
    @Test func stackedAtAX5OnBothPhones() {
        let short = PrayerStructureTable(
            columns: PreviewSamples.structureColumns, rows: Array(rows.prefix(2)), note: PreviewSamples.structureNote
        )
        assertSnapshot(of: short.padding(20), name: "structure_ax5", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE])
    }

    @Test("PRD-6.9 the table becomes stacked rows at AX1 and above")
    func stacksFromAX1() {
        #expect(PrayerStructureTable.layout(for: .large) == .table)
        #expect(PrayerStructureTable.layout(for: .xxxLarge) == .table)
        #expect(PrayerStructureTable.layout(for: .accessibility1) == .stacked)
        #expect(PrayerStructureTable.layout(for: .accessibility3) == .stacked)
        #expect(PrayerStructureTable.layout(for: .accessibility5) == .stacked)
    }

    @Test("A11Y-3 each row is one element that names its columns")
    func rowLabelNamesEachColumn() {
        let label = PrayerStructureTable.rowLabel(columns: PreviewSamples.structureColumns, row: rows[0])
        #expect(label == "Fajr. Units: 2. First two: Aloud. Sittings: Final sitting after unit 2")
    }

    @Test func rowLabelSurvivesMissingColumnNames() {
        let row = PrayerStructureRow(prayer: "A", units: "2", firstTwo: "B", sittings: "C")
        #expect(PrayerStructureTable.rowLabel(columns: [], row: row) == "A. 2. B. C")
    }

    @Test("G1-42 the column names are one header element, so no visible text is hidden from assistive technology")
    func headerIsReadOnce() {
        #expect(
            PrayerStructureTable.headerLabel(columns: PreviewSamples.structureColumns)
                == PreviewSamples.structureColumns.joined(separator: ", ")
        )
    }
}
