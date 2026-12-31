import SwiftUI
import Testing
import UIKit
@testable import UsoolDesign

private struct RGB {
    let red: Double, green: Double, blue: Double

    init(_ color: Color) {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        UIColor(color).getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        (self.red, self.green, self.blue) = (Double(red), Double(green), Double(blue))
    }
}

private func hex(_ color: Color) -> UInt32 {
    let rgb = RGB(color)
    return (UInt32((rgb.red * 255).rounded()) << 16) | (UInt32((rgb.green * 255).rounded()) << 8)
        | UInt32((rgb.blue * 255).rounded())
}

/// WCAG 2.2 relative luminance and contrast ratio.
private func luminance(_ color: Color) -> Double {
    func channel(_ value: Double) -> Double { value <= 0.03928 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4) }
    let rgb = RGB(color)
    return 0.2126 * channel(rgb.red) + 0.7152 * channel(rgb.green) + 0.0722 * channel(rgb.blue)
}

private func contrast(_ first: Color, _ second: Color) -> Double {
    let lighter = max(luminance(first), luminance(second)), darker = min(luminance(first), luminance(second))
    return (lighter + 0.05) / (darker + 0.05)
}

@Suite("Tokens")
struct TokenTests {
    @Test func brandAndAccessibleShadesMatchTheDesignSystem() {
        #expect(hex(UsoolColor.Brand.green) == 0x009000)
        #expect(hex(UsoolColor.Brand.gold) == 0xAF934C)
        #expect(hex(UsoolColor.Green.s700) == 0x007A00)
        #expect(hex(UsoolColor.Gold.s700) == 0x7A6635)
        #expect(hex(UsoolColor.Surface.canvas) == 0xFAF8F3)
        #expect(hex(UsoolColor.Border.default) == 0xE1DFD7)
        #expect(hex(UsoolColor.School.hanafi.solid) == 0x1A5F8D)
        // The focus ring is brand.blue (03 §3.1, §6), not a stand-in colour.
        #expect(hex(UsoolColor.Brand.blue) == 0x1A5F8D)
        #expect(hex(UsoolColor.Ring.focus) == hex(UsoolColor.Brand.blue))
        #expect(hex(UsoolColor.Ring.focus) == 0x1A5F8D)
        #expect(hex(UsoolColor.School.hanbali.fill) == 0xF0EEE8)
    }

    @Test func shapeAndMotionTokens() {
        #expect(UsoolRadius.xl == 20)
        #expect(UsoolRadius.xxl == 22)
        #expect(UsoolSpace.scale.first == 0)
        #expect(UsoolSpace.scale.last == 64)
        #expect(UsoolMotion.pressOpacity == 0.82)
        #expect(UsoolFontName.sans == "PlusJakartaSans")
        #expect(UsoolFontName.arabic == "Amiri")
    }

    @Test(arguments: [("green.700", UsoolColor.Green.s700), ("gold.700", UsoolColor.Gold.s700)])
    func accessibleTextShadesPassAAOnCanvasAndCard(name: String, color: Color) {
        let onCanvas = contrast(color, UsoolColor.Surface.canvas)
        let onCard = contrast(color, UsoolColor.Surface.card)
        #expect(onCanvas >= 4.5, "\(name) on canvas is \(onCanvas)")
        #expect(onCard >= 4.5, "\(name) on card is \(onCard)")
    }

    @Test func whiteTextOnGreen700Passes() {
        #expect(contrast(UsoolColor.Brand.white, UsoolColor.Green.s700) >= 4.5)
    }

    @Test func mutedTextPassesOnCanvas() {
        #expect(contrast(UsoolColor.Text.muted, UsoolColor.Surface.canvas) >= 4.5)
    }

    @Test func noTypeStyleIsBelow12Points() {
        for style in UsoolFont.Style.allCases {
            #expect(style.size >= 12, "\(style) is \(style.size)")
        }
        for style in UsoolFont.ArabicStyle.allCases {
            #expect(style.size >= 12, "\(style) is \(style.size)")
        }
    }

    @Test func typeScaleMatchesSection32() {
        #expect(UsoolFont.Style.allCases.count == 14)
        #expect(UsoolFont.Style.transliterationL.size == 24)
        #expect(UsoolFont.Style.display.size == 30)
        #expect(UsoolFont.Style.titleL.size == 26)
        #expect(UsoolFont.Style.bodyXS.size == 13.5)
        #expect(UsoolFont.Style.captionS.size == 12.5)
        #expect(UsoolFont.Style.kicker.size == 12)
        #expect(UsoolFont.Style.kicker.isUppercase)
        #expect(!UsoolFont.Style.micro.isUppercase)
        #expect(UsoolFont.Style.bodyL.lineHeight == 1.6)
        #expect(UsoolFont.Style.display.trackingEm == -0.02)
    }

    @Test func arabicScaleMatchesSection33() {
        #expect(UsoolFont.ArabicStyle.allCases.count == 4)
        #expect(UsoolFont.ArabicStyle.quran.lineHeight == 1.9)
        #expect(UsoolFont.ArabicStyle.l.size == 28)
        #expect(UsoolFont.ArabicStyle.m.size == 24)
        #expect(UsoolFont.ArabicStyle.s.size == 22)
        #expect(UsoolFont.arabicLineSpacing(.m) > 0)
    }

    @Test func lineHeightAndTrackingFollowTheFormulas() {
        #expect(abs(UsoolFont.lineHeightPoints(.body) - 1.55 * 15) < 0.0001)
        #expect(abs(UsoolFont.tracking(.titleL) - (-0.02 * 26)) < 0.0001)
    }
}
