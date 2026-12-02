import SwiftUI
import UsoolDesign

/// Plain button that only dims to 0.82 while pressed (03 §6), for tabs and other custom-drawn buttons.
struct PressOpacityButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? UsoolMotion.pressOpacity : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: UsoolMotion.fast), value: configuration.isPressed)
    }
}
