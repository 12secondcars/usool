import SwiftUI
import UsoolDesign

/// The press, focus and Reduce Motion behaviour shared by the tappable controls on Today: dims to 0.82 while pressed
/// (03 §6), draws the focus ring around the control's shape, and does not animate when Reduce Motion is on.
struct PressableSurfaceChrome<Content: View>: View {
    let shape: AnyShape
    let isPressed: Bool
    let content: Content
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(shape: AnyShape, isPressed: Bool, @ViewBuilder content: () -> Content) {
        self.shape = shape
        self.isPressed = isPressed
        self.content = content()
    }

    init(cornerRadius: CGFloat, isPressed: Bool, @ViewBuilder content: () -> Content) {
        self.init(
            shape: AnyShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)),
            isPressed: isPressed, content: content
        )
    }

    var body: some View {
        content
            .contentShape(shape)
            .usoolFocusRing(shape)
            .opacity(PressableSurfaceStyle.opacity(isPressed: isPressed))
            .animation(reduceMotion ? nil : .easeOut(duration: UsoolMotion.fast), value: isPressed)
    }
}

struct PressableSurfaceStyle: ButtonStyle {
    let shape: AnyShape

    init(cornerRadius: CGFloat) {
        shape = AnyShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }

    init(shape: AnyShape) {
        self.shape = shape
    }

    static func opacity(isPressed: Bool) -> Double {
        isPressed ? UsoolMotion.pressOpacity : 1
    }

    func makeBody(configuration: Configuration) -> some View {
        PressableSurfaceChrome(shape: shape, isPressed: configuration.isPressed) {
            configuration.label
        }
    }
}
