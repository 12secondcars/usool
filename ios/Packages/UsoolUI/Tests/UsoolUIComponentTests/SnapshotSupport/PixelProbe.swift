import SwiftUI
import UIKit
import UsoolDesign

/// A rendered view whose pixels can be read back, so a test checks what is drawn, not a constant.
@MainActor
struct PixelProbe {
    struct RGB: Equatable, CustomStringConvertible {
        let red: Int, green: Int, blue: Int
        var description: String { "rgb(\(red), \(green), \(blue))" }

        init(red: Int, green: Int, blue: Int) {
            (self.red, self.green, self.blue) = (red, green, blue)
        }

        init(_ color: Color) {
            var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
            UIColor(color).getRed(&red, green: &green, blue: &blue, alpha: &alpha)
            self.init(
                red: Int((red * 255).rounded()), green: Int((green * 255).rounded()), blue: Int((blue * 255).rounded())
            )
        }

        /// This colour at `opacity` over `canvas`, rounded per channel.
        func blended(_ opacity: Double, over canvas: RGB) -> RGB {
            func mix(_ top: Int, _ below: Int) -> Int {
                Int((Double(top) * opacity + Double(below) * (1 - opacity)).rounded())
            }
            return RGB(red: mix(red, canvas.red), green: mix(green, canvas.green), blue: mix(blue, canvas.blue))
        }

        func isClose(to other: RGB, tolerance: Int = 1) -> Bool {
            abs(red - other.red) <= tolerance && abs(green - other.green) <= tolerance
                && abs(blue - other.blue) <= tolerance
        }
    }

    let pixels: SnapshotPixels
    let scale: CGFloat

    init?(
        _ view: some View,
        device: SnapshotDevice = .iPhone17,
        textSize: SnapshotTextSize = .standard,
        background: Color = UsoolColor.Surface.canvas
    ) {
        guard
            let png = SnapshotRenderer.render(view, device: device, textSize: textSize, background: background),
            let pixels = SnapshotPixels(pngData: png)
        else { return nil }
        self.pixels = pixels
        self.scale = SnapshotSettings.scale
    }

    var pointSize: CGSize { CGSize(width: CGFloat(pixels.width) / scale, height: CGFloat(pixels.height) / scale) }

    private func rgb(px: Int, py: Int) -> RGB {
        let index = (py * pixels.width + px) * 4
        return RGB(red: Int(pixels.bytes[index]), green: Int(pixels.bytes[index + 1]), blue: Int(pixels.bytes[index + 2]))
    }

    func color(x: CGFloat, y: CGFloat) -> RGB {
        rgb(px: min(max(Int(x * scale), 0), pixels.width - 1), py: min(max(Int(y * scale), 0), pixels.height - 1))
    }

    /// Bounds (in points) of every pixel that differs from `background`, within `rect` (the whole image by default).
    func inkBounds(differingFrom background: RGB, in rect: CGRect? = nil, tolerance: Int = 24) -> CGRect? {
        let area = rect ?? CGRect(origin: .zero, size: pointSize)
        var minX = Int.max, minY = Int.max, maxX = -1, maxY = -1
        let x0 = max(Int(area.minX * scale), 0), x1 = min(Int(area.maxX * scale), pixels.width)
        let y0 = max(Int(area.minY * scale), 0), y1 = min(Int(area.maxY * scale), pixels.height)
        guard x0 < x1, y0 < y1 else { return nil }
        for py in y0..<y1 {
            for px in x0..<x1 where !rgb(px: px, py: py).isClose(to: background, tolerance: tolerance) {
                minX = min(minX, px)
                maxX = max(maxX, px)
                minY = min(minY, py)
                maxY = max(maxY, py)
            }
        }
        guard maxX >= 0 else { return nil }
        return CGRect(
            x: CGFloat(minX) / scale, y: CGFloat(minY) / scale,
            width: CGFloat(maxX - minX + 1) / scale, height: CGFloat(maxY - minY + 1) / scale
        )
    }
}
