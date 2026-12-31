#if DEBUG
import SwiftUI
import UIKit
import UsoolDesign

/// Finds where a catalog section is painted, so `AuditPartPlan` can start each part in a gap with nothing in it.
///
/// The page's own accessibility tree does not hold everything that is drawn: a hairline divider and a progress bar
/// are in the tree the audit reads, not in the one the page reads. A part that began in the middle of a 25 pt gap
/// began inside the divider that sits there, and the audit judged the divider against the navigation bar's pixels
/// (DataTable at AX5, G2-78). What is painted does not depend on how it is exposed, so the page looks at the pixels:
/// it scrolls through a tall section, renders each screenful, and keeps the rows that are not one flat colour.
enum AuditPaintScan {
    /// Rows to the point in the captures.
    static let rowsPerPoint: CGFloat = 2
    /// The margin left out on each side, in points: a card's side borders are painted on every row of the card, and
    /// would make a gap inside a card look like ink. It reaches past the border of a card nested in a component's
    /// own padding (TourOverlay's preview card: the page's 20 pt and the overlay's 20 pt), which at 30 pt made the
    /// start list one band with no gap; its section was then cut inside a lesson button and the audit never
    /// finished that part. Built from those two paddings, and 4 pt more, so it follows them if either changes.
    @MainActor static var sideMargin: CGFloat {
        AuditSectionsPage<EmptyView>.contentPadding + TourOverlay<EmptyView>.horizontalPadding + UsoolSpace.scale[2]
    }
    /// Blank rows narrower than this do not split a band: the leading between lines of one paragraph.
    static let joinGap: CGFloat = 2
    /// How far a channel may differ from the row's first pixel and still be the same flat colour.
    static let tolerance = 3

    /// The painted bands of a run of rows, in points from the top of the run. `painted` has one flag per row.
    static func bands(painted: [Bool], pointsPerRow: CGFloat, joinGap: CGFloat) -> [AuditPartPlan.Span] {
        var bands: [AuditPartPlan.Span] = []
        var start: Int?
        var lastPainted = 0
        for (row, isPainted) in painted.enumerated() {
            if isPainted {
                if start == nil { start = row }
                lastPainted = row
            } else if let open = start, CGFloat(row - lastPainted) * pointsPerRow >= joinGap {
                bands.append(AuditPartPlan.Span(
                    top: CGFloat(open) * pointsPerRow, bottom: CGFloat(lastPainted + 1) * pointsPerRow))
                start = nil
            }
        }
        if let open = start {
            bands.append(AuditPartPlan.Span(
                top: CGFloat(open) * pointsPerRow, bottom: CGFloat(lastPainted + 1) * pointsPerRow))
        }
        return bands
    }

    /// Whether a row of RGBA pixels holds anything but one flat colour.
    static func isPainted(row: [UInt8], tolerance: Int) -> Bool {
        guard row.count >= 8 else { return false }
        let first = Array(row[0..<4])
        var index = 4
        while index + 3 < row.count {
            for channel in 0..<3 where abs(Int(row[index + channel]) - Int(first[channel])) > tolerance { return true }
            index += 4
        }
        return false
    }

    /// The scroll view that holds the page: the one whose content is as tall as the page says.
    @MainActor
    static func scrollView(contentHeight: CGFloat) -> UIScrollView? {
        let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows)
        var queue: [UIView] = windows
        while !queue.isEmpty {
            let view = queue.removeFirst()
            if let scroll = view as? UIScrollView, scroll.window != nil, !scroll.isHidden,
                abs(scroll.contentSize.height - contentHeight) < 3 {
                return scroll
            }
            queue += view.subviews
        }
        return nil
    }

    /// The painted bands of the content from `top` for `height` points, in points from `top`. Moves the scroll view
    /// through the run, a screenful at a time; the caller puts it back.
    @MainActor
    static func bands(in scroll: UIScrollView, top: CGFloat, height: CGFloat) async -> [AuditPartPlan.Span] {
        var painted = [Bool](repeating: false, count: Int((height * rowsPerPoint).rounded(.up)))
        let screen = scroll.bounds.height
        let furthest = max(0, scroll.contentSize.height - screen)
        var offset = top
        while offset < top + height {
            let landed = min(offset, furthest)
            scroll.setContentOffset(CGPoint(x: 0, y: landed), animated: false)
            try? await Task.sleep(for: .milliseconds(150))
            let rows = captureRows(of: scroll)
            for (index, isPainted) in rows.enumerated() {
                let row = Int(((landed - top) * rowsPerPoint).rounded()) + index
                if row >= 0, row < painted.count, isPainted { painted[row] = true }
            }
            if landed >= furthest { break }
            offset += screen
        }
        return bands(painted: painted, pointsPerRow: 1 / rowsPerPoint, joinGap: joinGap)
    }

    /// One flag per captured row of what the scroll view shows now.
    @MainActor
    private static func captureRows(of scroll: UIScrollView) -> [Bool] {
        let format = UIGraphicsImageRendererFormat()
        format.scale = rowsPerPoint
        format.opaque = true
        let size = scroll.bounds.size
        let image = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            scroll.drawHierarchy(in: CGRect(origin: .zero, size: size), afterScreenUpdates: true)
        }
        guard let cgImage = image.cgImage else { return [] }
        let (width, height) = (cgImage.width, cgImage.height)
        var data = [UInt8](repeating: 0, count: width * height * 4)
        let drew = data.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(
                data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else { return false }
            context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        guard drew else { return [] }
        let margin = Int(sideMargin * rowsPerPoint)
        return (0..<height).map { row in
            let first = (row * width + margin) * 4
            let end = (row * width + max(margin, width - margin)) * 4
            return isPainted(row: Array(data[first..<end]), tolerance: tolerance)
        }
    }
}
#endif
