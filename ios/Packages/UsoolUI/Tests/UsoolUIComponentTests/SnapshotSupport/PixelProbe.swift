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

    private func rgb(column: Int, row: Int) -> RGB {
        let index = (row * pixels.width + column) * 4
        return RGB(
            red: Int(pixels.bytes[index]), green: Int(pixels.bytes[index + 1]), blue: Int(pixels.bytes[index + 2])
        )
    }

    /// The pixel at a point (in points, origin top left).
    func color(x pointX: CGFloat, y pointY: CGFloat) -> RGB {
        rgb(
            column: min(max(Int(pointX * scale), 0), pixels.width - 1),
            row: min(max(Int(pointY * scale), 0), pixels.height - 1)
        )
    }

    /// Every pixel (as its centre point, in points) whose colour is within `tolerance` of `color`.
    func points(near color: RGB, tolerance: Int = 24) -> [CGPoint] {
        var found: [CGPoint] = []
        for row in 0..<pixels.height {
            for column in 0..<pixels.width {
                guard rgb(column: column, row: row).isClose(to: color, tolerance: tolerance) else { continue }
                found.append(CGPoint(x: (CGFloat(column) + 0.5) / scale, y: (CGFloat(row) + 0.5) / scale))
            }
        }
        return found
    }
}
