import SwiftUI
import UsoolDesign

/// The one rule for "is this control enabled": its own flag and every ancestor's `.disabled`. The shared pressable
/// modifier applies it to the fade; the button chrome and `ChoiceControl` need the answer for their colours and
/// their action too, so they call the same function and the rule is written once.
enum UsoolEnabled {
    static func combined(_ own: Bool, _ environment: Bool) -> Bool { own && environment }
}

/// The one pressed state for every tappable control (03 §6). The prototype's `button:active { opacity: .82 }` fades
/// the whole control as one layer, so the control is composited first (`compositingGroup()`, declared in SwiftUICore
/// as `func compositingGroup() -> some View`) and only then given the pressed opacity. Without it SwiftUI fades the
/// fill, the stroke and the label separately and the border and text look darker than the fill.
///
/// It also sets the hit shape, draws the focus ring, animates only when Reduce Motion is off, and treats the control
/// as disabled when either its own flag or an ancestor's `.disabled` says so.
struct UsoolPressable<PressShape: Shape>: ViewModifier {
    let shape: PressShape
    let isPressed: Bool
    let isEnabled: Bool
    @Environment(\.isEnabled) private var environmentEnabled

    func body(content: Content) -> some View {
        content
            .contentShape(shape)
            .usoolFocusRing(shape)
            .modifier(
                UsoolPressFade(isPressed: isPressed, isEnabled: UsoolEnabled.combined(isEnabled, environmentEnabled))
            )
    }
}

/// The fade alone: composite as one layer, apply the pressed opacity, animate unless Reduce Motion is on.
struct UsoolPressFade: ViewModifier {
    /// 0.82 while pressed and enabled, otherwise 1.
    static func opacity(isPressed: Bool, isEnabled: Bool) -> Double {
        isEnabled && isPressed ? UsoolMotion.pressOpacity : 1
    }

    let isPressed: Bool
    let isEnabled: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .compositingGroup()
            .opacity(Self.opacity(isPressed: isPressed, isEnabled: isEnabled))
            .animation(reduceMotion ? nil : .easeOut(duration: UsoolMotion.fast), value: isPressed)
    }
}

extension View {
    /// Hit shape, focus ring and the pressed fade for a custom-drawn control.
    func usoolPressable(shape: some Shape, isPressed: Bool, isEnabled: Bool = true) -> some View {
        modifier(UsoolPressable(shape: shape, isPressed: isPressed, isEnabled: isEnabled))
    }
}

/// Plain button that only fades to 0.82 while pressed, for tabs and other custom-drawn buttons.
struct PressOpacityButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.modifier(UsoolPressFade(isPressed: configuration.isPressed, isEnabled: true))
    }
}
