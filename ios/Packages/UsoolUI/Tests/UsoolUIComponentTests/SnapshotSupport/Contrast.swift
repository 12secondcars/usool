import SwiftUI
import UIKit

/// WCAG 2.2 contrast ratio between two colours (used by component tests that pair text with its fill).
enum Contrast {
    private struct RGB {
        let red: Double, green: Double, blue: Double

        init(_ color: Color) {
            var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
            UIColor(color).getRed(&red, green: &green, blue: &blue, alpha: &alpha)
            (self.red, self.green, self.blue) = (Double(red), Double(green), Double(blue))
        }
    }

    private static func luminance(_ color: Color) -> Double {
        func channel(_ value: Double) -> Double {
            value <= 0.03928 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        let rgb = RGB(color)
        return 0.2126 * channel(rgb.red) + 0.7152 * channel(rgb.green) + 0.0722 * channel(rgb.blue)
    }

    static func ratio(_ first: Color, _ second: Color) -> Double {
        let lighter = max(luminance(first), luminance(second))
        let darker = min(luminance(first), luminance(second))
        return (lighter + 0.05) / (darker + 0.05)
    }
}
