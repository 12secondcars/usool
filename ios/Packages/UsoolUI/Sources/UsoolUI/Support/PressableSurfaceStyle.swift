import SwiftUI
import UsoolDesign

/// The press, focus and Reduce Motion behaviour shared by the tappable cards on Today: dims to 0.82 while pressed
/// (03 §6), draws the focus ring around the card's shape, and does not animate when Reduce Motion is on.
struct PressableSurfaceChrome<Content: View>: View {
    let cornerRadius: CGFloat
    let isPressed: Bool
    @ViewBuilder let content: Content
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content
            .contentShape(shape)
            .usoolFocusRing(shape)
            .opacity(PressableSurfaceStyle.opacity(isPressed: isPressed))
            .animation(reduceMotion ? nil : .easeOut(duration: UsoolMotion.fast), value: isPressed)
    }
}

struct PressableSurfaceStyle: ButtonStyle {
    let cornerRadius: CGFloat

    static func opacity(isPressed: Bool) -> Double {
        isPressed ? UsoolMotion.pressOpacity : 1
    }

    func makeBody(configuration: Configuration) -> some View {
        PressableSurfaceChrome(cornerRadius: cornerRadius, isPressed: configuration.isPressed) {
            configuration.label
        }
    }
}
