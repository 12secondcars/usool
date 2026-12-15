import SwiftUI
import UsoolDesign

/// The press, focus and Reduce Motion behaviour shared by the tappable controls on Today: dims to 0.82 while pressed
/// (03 §6), draws the focus ring around the control's shape, and does not animate when Reduce Motion is on.
struct PressableSurfaceChrome<Content: View>: View {
    let shape: AnyShape
    let isPressed: Bool
    let content: Content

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

    /// The hit shape, focus ring, 0.82 fade, Reduce Motion rule and enabled rule are the shared ones in
    /// `Pressable.swift`.
    var body: some View {
        content.usoolPressable(shape: shape, isPressed: isPressed)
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

    func makeBody(configuration: Configuration) -> some View {
        PressableSurfaceChrome(shape: shape, isPressed: configuration.isPressed) {
            configuration.label
        }
    }
}
