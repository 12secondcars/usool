import SwiftUI
import UsoolDesign

/// Reads a rendered picture for the contrast of the marks drawn in a region: the solid core of a foreground colour
/// against the surfaces drawn within a few pixels of it (H-42 (j), G2-77).
@MainActor
struct SectionContrastMeasure {
    let probe: PixelProbe

    /// Every fill and border the kit draws behind or around text and marks. A pixel of one of these beside a mark is
    /// background; one that is not in the group's own list is reported as unexpected.
    static var knownSurfaces: [PixelProbe.RGB] {
        [
            UsoolColor.Surface.canvas, UsoolColor.Surface.card, UsoolColor.Surface.goldTint,
            UsoolColor.Surface.greenTint, UsoolColor.Surface.blueTint, UsoolColor.Surface.muted, UsoolColor.track,
            UsoolColor.Border.default, UsoolColor.Border.subtle, UsoolColor.Border.radioOff, UsoolColor.Brand.gold,
            UsoolColor.Green.s700, UsoolColor.Brand.green,
        ].map { PixelProbe.RGB($0) }
    }

    struct Result {
        /// Device pixels in the region within tolerance of the foreground colour.
        var cores = 0
        /// Separate stretches of rows that hold such pixels (a lower bound for the runs drawn there).
        var bands = 0
        /// The lowest contrast between a core pixel and a surface pixel within `radius` of it.
        var worst = Double.infinity
        /// Surfaces seen beside the marks that the group did not list.
        var unexpected: [PixelProbe.RGB] = []
        /// How many core pixels had a surface pixel within `radius` (the ones `worst` is taken over).
        var judged = 0
    }

    func measure(
        region: CGRect, excluding: CGRect? = nil, foreground: PixelProbe.RGB, surfaces: [PixelProbe.RGB],
        tolerance: Int = 6, radius: Int = 6
    ) -> Result {
        let scale = probe.scale
        let first = max(Int(region.minX * scale), 0), last = min(Int(region.maxX * scale), probe.pixels.width - 1)
        let top = max(Int(region.minY * scale), 0), bottom = min(Int(region.maxY * scale), probe.pixels.height - 1)
        var result = Result()
        guard first <= last, top <= bottom else { return result }
        let skip = excluding.map {
            (Int($0.minX * scale), Int($0.maxX * scale), Int($0.minY * scale), Int($0.maxY * scale))
        }
        let known = Self.knownSurfaces.filter { !$0.isClose(to: foreground, tolerance: 2) }
        // A surface pixel sits in a flat area: the eight pixels 2 away are the same colour. An anti-aliased edge of a
        // glyph can match a token colour by chance (the gold outline's colour is halfway from `Gold.s700` to white)
        // but never sits in a flat area, so it is not a surface.
        var cache: [Int: PixelProbe.RGB?] = [:]
        func surface(_ column: Int, _ row: Int) -> PixelProbe.RGB? {
            let key = row * probe.pixels.width + column
            if let cached = cache[key] { return cached }
            let found = flatSurface(column: column, row: row, among: known)
            cache[key] = .some(found)
            return found
        }
        var rowsWithCore: [Int] = []
        for row in top...bottom {
            var rowHasCore = false
            for column in first...last {
                if let skip, column >= skip.0, column <= skip.1, row >= skip.2, row <= skip.3 { continue }
                guard isStrokeInterior(column, row, foreground, tolerance) else { continue }
                result.cores += 1
                rowHasCore = true
                judge(at: (column, row), radius: radius, surfaces: surfaces, surface: surface, into: &result)
            }
            if rowHasCore { rowsWithCore.append(row) }
        }
        result.bands = Self.bands(of: rowsWithCore)
        return result
    }

    /// A core is inside a stroke: the pixel and the four beside it are the colour. The soft edge of dark text passes
    /// through every grey on its way to the surface (including `Text.muted`), so a pixel alone proves nothing.
    private func isStrokeInterior(_ column: Int, _ row: Int, _ colour: PixelProbe.RGB, _ tolerance: Int) -> Bool {
        guard column > 0, row > 0, column < probe.pixels.width - 1, row < probe.pixels.height - 1 else { return false }
        guard probe.color(column: column, row: row).isClose(to: colour, tolerance: tolerance) else { return false }
        return [(1, 0), (-1, 0), (0, 1), (0, -1)].allSatisfy { beside in
            probe.color(column: column + beside.0, row: row + beside.1).isClose(to: colour, tolerance: tolerance)
        }
    }

    /// Takes the contrast of the core pixel at (`column`, `row`) against every flat surface pixel within `radius`.
    private func judge(
        at point: (column: Int, row: Int), radius: Int, surfaces: [PixelProbe.RGB],
        surface: (Int, Int) -> PixelProbe.RGB?, into result: inout Result
    ) {
        let (column, row) = point
        let pixel = probe.color(column: column, row: row)
        var seen = false
        for down in -radius...radius {
            for across in -radius...radius {
                let nearColumn = column + across, nearRow = row + down
                guard nearColumn >= 0, nearRow >= 0, nearColumn < probe.pixels.width, nearRow < probe.pixels.height,
                    let near = surface(nearColumn, nearRow)
                else { continue }
                seen = true
                result.worst = min(result.worst, pixel.contrast(with: near))
                let listed = surfaces.contains { near.isClose(to: $0, tolerance: 2) }
                if !listed && !result.unexpected.contains(near) { result.unexpected.append(near) }
            }
        }
        if seen { result.judged += 1 }
    }

    /// Separate stretches of rows (a gap of more than 2 rows starts a new one).
    private static func bands(of rows: [Int]) -> Int {
        var count = 0
        var previous = -1_000_000
        for row in rows {
            if row - previous > 2 { count += 1 }
            previous = row
        }
        return count
    }

    /// The colour at (`column`, `row`) when it is one of `surfaces` and the eight pixels 2 away are the same colour.
    private func flatSurface(column: Int, row: Int, among surfaces: [PixelProbe.RGB]) -> PixelProbe.RGB? {
        guard column >= 2, row >= 2, column < probe.pixels.width - 2, row < probe.pixels.height - 2 else { return nil }
        let here = probe.color(column: column, row: row)
        guard surfaces.contains(where: { here.isClose(to: $0, tolerance: 2) }) else { return nil }
        for down in [-2, 0, 2] {
            for across in [-2, 0, 2] where !(across == 0 && down == 0) {
                guard probe.color(column: column + across, row: row + down).isClose(to: here, tolerance: 2) else {
                    return nil
                }
            }
        }
        return here
    }

    /// The rectangle (points) of a solid fill of `colour`: pixels whose four neighbours 10 device pixels away in the
    /// cardinal directions are the same colour, so a stroke of text never counts.
    func solidBounds(of colour: PixelProbe.RGB, in region: CGRect) -> CGRect? {
        let scale = probe.scale
        let first = max(Int(region.minX * scale), 0), last = min(Int(region.maxX * scale), probe.pixels.width - 1)
        let top = max(Int(region.minY * scale), 0), bottom = min(Int(region.maxY * scale), probe.pixels.height - 1)
        guard first <= last, top <= bottom else { return nil }
        let step = 10
        var minX = Int.max, minY = Int.max, maxX = -1, maxY = -1
        for row in top...bottom {
            for column in first...last {
                guard probe.color(column: column, row: row).isClose(to: colour, tolerance: 2) else { continue }
                let neighbours = [(step, 0), (-step, 0), (0, step), (0, -step)]
                let solid = neighbours.allSatisfy { across, down in
                    let nearColumn = column + across, nearRow = row + down
                    guard nearColumn >= 0, nearRow >= 0, nearColumn < probe.pixels.width,
                        nearRow < probe.pixels.height
                    else { return false }
                    return probe.color(column: nearColumn, row: nearRow).isClose(to: colour, tolerance: 2)
                }
                if solid {
                    minX = min(minX, column); maxX = max(maxX, column)
                    minY = min(minY, row); maxY = max(maxY, row)
                }
            }
        }
        guard maxX >= 0 else { return nil }
        let pad = CGFloat(step)
        return CGRect(
            x: (CGFloat(minX) - pad) / scale, y: (CGFloat(minY) - pad) / scale,
            width: (CGFloat(maxX - minX) + 2 * pad) / scale, height: (CGFloat(maxY - minY) + 2 * pad) / scale
        )
    }
}
