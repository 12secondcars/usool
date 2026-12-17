import SwiftUI
import Testing
import UsoolDesign

/// Whether the area a view's background covers is the whole rendered image.
///
/// `SnapshotRenderer` puts the canvas colour behind the view, so every pixel of a correct render is covered. An opaque
/// render hides a gap (transparent pixels come out black), which is how bands of pure black at the top and bottom of a
/// baseline went unnoticed. This renders the same view again, not opaque, and counts the rows and columns along each
/// edge that have any pixel the background did not cover. Checking the pixels is more robust than comparing the image
/// height with a laid-out height: the two heights come from two layout passes and can agree while the background still
/// covers less than the image.
struct FrameCoverage {
    let uncoveredTopRows: Int
    let uncoveredBottomRows: Int
    let uncoveredLeftColumns: Int
    let uncoveredRightColumns: Int

    /// A pixel counts as covered from alpha 254. A layout height one floating-point step under a whole device
    /// pixel (3202.9999999999995) draws its last row at 254 of 255, covered to the eye; a real gap is transparent.
    static let coveredAlpha: UInt8 = 254

    var isCovered: Bool {
        uncoveredTopRows == 0 && uncoveredBottomRows == 0 && uncoveredLeftColumns == 0 && uncoveredRightColumns == 0
    }

    var description: String {
        "uncovered edge rows and columns: top \(uncoveredTopRows), bottom \(uncoveredBottomRows), "
            + "left \(uncoveredLeftColumns), right \(uncoveredRightColumns) (device pixels)"
    }

    init(_ pixels: SnapshotPixels) {
        func isCovered(column: Int, row: Int) -> Bool {
            pixels.bytes[(row * pixels.width + column) * 4 + 3] >= Self.coveredAlpha
        }
        func rowIsCovered(_ row: Int) -> Bool { (0..<pixels.width).allSatisfy { isCovered(column: $0, row: row) } }
        /// How many rows from an edge have an uncovered pixel, stopping at the first fully covered row.
        func uncoveredRun(from start: Int, step: Int) -> Int {
            var run = 0
            var row = start
            while run < pixels.height, !rowIsCovered(row) {
                run += 1
                row += step
            }
            return run
        }
        uncoveredTopRows = uncoveredRun(from: 0, step: 1)
        uncoveredBottomRows = uncoveredRun(from: pixels.height - 1, step: -1)
        // Columns are read over the rows that are covered, so a band at the top is not counted again as a column.
        let upper = pixels.height - uncoveredBottomRows
        let rows = uncoveredTopRows < upper ? uncoveredTopRows..<upper : 0..<0
        func columnIsCovered(_ column: Int) -> Bool { rows.allSatisfy { isCovered(column: column, row: $0) } }
        func uncoveredColumns(from start: Int, step: Int) -> Int {
            var run = 0
            var column = start
            while run < pixels.width, !columnIsCovered(column) {
                run += 1
                column += step
            }
            return run
        }
        uncoveredLeftColumns = rows.isEmpty ? 0 : uncoveredColumns(from: 0, step: 1)
        uncoveredRightColumns = rows.isEmpty ? 0 : uncoveredColumns(from: pixels.width - 1, step: -1)
    }

    /// Renders `view` as the snapshot does, but not opaque, and reads the edges. Nil when it did not render or the
    /// image could not be read, and then an issue is recorded, so a check that could not run never passes quietly.
    @MainActor
    static func measure(
        _ view: some View, device: SnapshotDevice = .iPhone17, textSize: SnapshotTextSize = .standard,
        background: Color = UsoolColor.Surface.canvas, sourceLocation: SourceLocation = #_sourceLocation
    ) -> FrameCoverage? {
        guard
            let png = SnapshotRenderer.render(
                view, device: device, textSize: textSize, background: background, isOpaque: false
            ),
            let pixels = SnapshotPixels(pngData: png)
        else {
            Issue.record(
                "FrameCoverage: the view did not render, so its edges were not checked", sourceLocation: sourceLocation
            )
            return nil
        }
        return FrameCoverage(pixels)
    }
}
