import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("DataTable")
struct DataTableTests {
    private let columns = ["Prayer", "Units", "First two", "Sittings"]
    private let rows = [
        ["Fajr", "2", "Cell text", "Cell text"],
        ["Dhuhr", "4", "Cell text", "Cell text"],
        ["Maghrib", "3", "Cell text", "Cell text"],
    ]

    private var table: some View {
        DataTable(columns: columns, rows: rows).padding(20)
    }

    @Test func fourColumnsAtDefaultStackedAtAX3() {
        assertSnapshot(of: table, name: "datatable_four_columns")
    }

    @Test func stackedRowsAtAX5() {
        assertSnapshot(of: table, name: "datatable_four_columns", sizes: [.ax5])
    }

    @Test func twoColumnsOnTheSmallPhone() {
        let two = DataTable(
            columns: ["Generally", "Animals"],
            rows: [["Permitted", "Cell text"], ["Forbidden", "Cell text"]]
        )
        assertSnapshot(of: two.padding(20), name: "datatable_two_columns", sizes: [.standard], devices: [.iPhoneSE])
    }

    @Test("G1-42 the table switches to stacked rows at accessibility sizes only")
    func layoutSwitchesAtAccessibilitySizes() {
        #expect(DataTable.layout(for: .large) == .table)
        #expect(DataTable.layout(for: .xxxLarge) == .table)
        #expect(DataTable.layout(for: .accessibility1) == .stacked)
        #expect(DataTable.layout(for: .accessibility5) == .stacked)
    }

    @Test func eachRowIsReadWithItsColumnNames() {
        let label = DataTable.rowLabel(columns: columns, row: rows[0])
        #expect(label == "Fajr. Units: 2. First two: Cell text. Sittings: Cell text")
    }

    @Test func aShortRowDoesNotCrashTheLabel() {
        #expect(DataTable.rowLabel(columns: columns, row: ["Fajr"]) == "Fajr")
    }

    @Test("G1-42 the column names are one header element, so no visible text is hidden from assistive technology")
    func headerIsReadOnce() {
        #expect(DataTable.headerLabel(columns: columns) == "Prayer, Units, First two, Sittings")
    }
}
