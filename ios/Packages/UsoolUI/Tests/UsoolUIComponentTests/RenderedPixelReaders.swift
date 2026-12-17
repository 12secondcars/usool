import SwiftUI

/// The pixel readers added for G2-43 and G2-48, kept together in one place so they can move into the design-change
/// branch's `PixelProbe` with `RenderedPixels`. They only use `RenderedPixels.color(left:top:)` and `matches`.
extension RenderedPixels {
    /// The smallest rectangle, in points, holding every pixel of `color` inside `region` (the whole picture when nil).
    func bounds(of color: Color, in region: CGRect? = nil) -> CGRect? {
        let scale = SnapshotSettings.scale
        let first = region.map { max(Int($0.minX * scale), 0) } ?? 0
        let last = region.map { min(Int($0.maxX * scale), width - 1) } ?? width - 1
        let top = region.map { max(Int($0.minY * scale), 0) } ?? 0
        let bottom = region.map { min(Int($0.maxY * scale), height - 1) } ?? height - 1
        var minX = Int.max, minY = Int.max, maxX = -1, maxY = -1
        guard first <= last, top <= bottom else { return nil }
        for row in top...bottom {
            for column in first...last
            where Self.matches(self.color(left: CGFloat(column) / scale, top: CGFloat(row) / scale), color) {
                minX = min(minX, column); maxX = max(maxX, column)
                minY = min(minY, row); maxY = max(maxY, row)
            }
        }
        guard maxX >= 0 else { return nil }
        return CGRect(
            x: CGFloat(minX) / scale, y: CGFloat(minY) / scale, width: CGFloat(maxX - minX + 1) / scale,
            height: CGFloat(maxY - minY + 1) / scale
        )
    }

    /// How many pixels of `color` there are in `region`, in square points times 9 (device pixels at 3x).
    func pixelCount(of color: Color, in region: CGRect) -> Int {
        let scale = SnapshotSettings.scale
        var count = 0
        let first = max(Int(region.minX * scale), 0), last = min(Int(region.maxX * scale), width - 1)
        let top = max(Int(region.minY * scale), 0), bottom = min(Int(region.maxY * scale), height - 1)
        guard first <= last, top <= bottom else { return 0 }
        for row in top...bottom {
            for column in first...last
            where Self.matches(self.color(left: CGFloat(column) / scale, top: CGFloat(row) / scale), color) {
                count += 1
            }
        }
        return count
    }
}
