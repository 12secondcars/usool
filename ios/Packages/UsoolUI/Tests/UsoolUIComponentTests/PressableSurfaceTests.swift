import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

/// The press dim (03 §6) is measured on rendered pixels: each colour of a pressed control is its unpressed colour
/// at 0.82 over what is behind it, so the fade is one layer. Faded child by child, a border over a fill would blend
/// twice where they overlap.
@MainActor
@Suite("PressableSurface")
struct PressableSurfaceTests {
    private static let backgrounds: [(name: String, color: Color)] = [
        ("canvas", UsoolColor.Surface.canvas),
        // Black makes a double blend 37 levels off, far above rounding.
        ("black", Color.black),
    ]

    private func card(pressed: Bool) -> some View {
        DimensionCardFace(name: "Islam", subLabel: "Practice", progress: 0.3, isPressed: pressed)
    }

    private func disc(pressed: Bool) -> some View {
        DhikrCounterFace(count: 3, isPressed: pressed).frame(maxWidth: .infinity, alignment: .leading)
    }

    private func expectBlended(
        _ pressed: PixelProbe, _ unpressed: PixelProbe, at point: CGPoint, behind background: Color,
        _ what: String
    ) {
        let before = unpressed.color(x: point.x, y: point.y)
        let after = pressed.color(x: point.x, y: point.y)
        let expected = before.blended( UsoolMotion.pressOpacity, over: .init(background))
        #expect(after.distance(to: expected) <= 2, "\(what): \(after) is not \(before) at 0.82 over the background")
    }

    @Test(arguments: [0, 1])
    func aPressedCardsBorderAndFillAreEachTheUnpressedColourAt082(index: Int) throws {
        let (name, background) = Self.backgrounds[index]
        let unpressed = try #require(PixelProbe(card(pressed: false), background: background))
        let pressed = try #require(PixelProbe(card(pressed: true), background: background))
        let middle = unpressed.pointSize.height / 2
        expectBlended(pressed, unpressed, at: CGPoint(x: 0.5, y: middle), behind: background, "border over \(name)")
        expectBlended(pressed, unpressed, at: CGPoint(x: 6, y: middle), behind: background, "fill over \(name)")
    }

    @Test func theDimIsVisibleOnBlackSoTheBlendCheckCanFail() throws {
        let unpressed = try #require(PixelProbe(card(pressed: false), background: .black))
        let pressed = try #require(PixelProbe(card(pressed: true), background: .black))
        let fill = unpressed.color(x: 6, y: unpressed.pointSize.height / 2)
        #expect(fill.distance(to: pressed.color(x: 6, y: pressed.pointSize.height / 2)) > 30)
    }

    @Test(arguments: [0, 1])
    func aPressedDiscsRingAndFillAreEachTheUnpressedColourAt082(index: Int) throws {
        let (name, background) = Self.backgrounds[index]
        let unpressed = try #require(PixelProbe(disc(pressed: false), background: background))
        let pressed = try #require(PixelProbe(disc(pressed: true), background: background))
        expectBlended(pressed, unpressed, at: CGPoint(x: 28, y: 1), behind: background, "ring over \(name)")
        expectBlended(pressed, unpressed, at: CGPoint(x: 28, y: 6), behind: background, "fill over \(name)")
    }
}
