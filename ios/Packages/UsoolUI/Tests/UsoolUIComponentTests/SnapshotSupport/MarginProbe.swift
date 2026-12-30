import SwiftUI
import UsoolDesign

/// Counts what a view paints into the margin beside it, so "nothing runs past the row" is a measurement.
@MainActor
enum MarginProbe {
    /// Renders `content` with `margin` points of empty space each side on `device` at `textSize`, and returns how many
    /// pixels in the right margin differ from the background (0 when everything stays inside the row), or nil if the
    /// view did not render.
    static func paintedPixelsInRightMargin(
        of content: some View,
        margin: CGFloat = UsoolSpace.scale[10],
        device: SnapshotDevice = .iPhoneSE,
        textSize: SnapshotTextSize = .ax5
    ) -> Int? {
        let framed = content.padding(.horizontal, margin)
        guard
            let png = SnapshotRenderer.render(framed, device: device, textSize: textSize),
            let pixels = SnapshotPixels(pngData: png)
        else { return nil }
        let scale = Int(SnapshotSettings.scale)
        guard pixels.width == Int(device.width) * scale else { return nil }
        let background = Array(pixels.bytes[0..<4])
        var painted = 0
        for row in 0..<pixels.height {
            for column in (pixels.width - Int(margin) * scale)..<pixels.width {
                let index = (row * pixels.width + column) * 4
                if Array(pixels.bytes[index..<index + 4]) != background { painted += 1 }
            }
        }
        return painted
    }
}
