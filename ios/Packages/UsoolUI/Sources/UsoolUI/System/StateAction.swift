import SwiftUI
import UsoolDesign

/// An action a state component offers ("Try again", "Choose a city"). The title is copy from the caller's String
/// Catalog and has no default; the closure runs when the person taps. Nothing here knows what the action does.
public struct StateAction {
    public let title: LocalizedStringResource
    public let isEnabled: Bool
    let perform: () -> Void

    public init(title: LocalizedStringResource, isEnabled: Bool = true, perform: @escaping () -> Void) {
        self.title = title
        self.isEnabled = isEnabled
        self.perform = perform
    }

    /// Guarded here as well as by `.disabled`, so the rule holds wherever the component is hosted.
    func trigger() {
        guard isEnabled else { return }
        perform()
    }
}

/// The title inside a state button. `isEnabled` is given for the fixed faces used by previews and snapshots; a
/// live button reads it from the environment.
struct StateActionLabel: View {
    let title: LocalizedStringResource
    let variant: UsoolButton.Variant
    var isEnabled: Bool?
    @Environment(\.isEnabled) private var environmentEnabled

    var body: some View {
        UsoolText(
            verbatim: String(localized: title), style: variant.textStyle, weight: .bold,
            color: variant.foreground(isEnabled: isEnabled ?? environmentEnabled), alignment: .center
        )
    }
}

/// The button around a state action's title. A pill for one line; from accessibility text sizes, where the title
/// wraps to several lines, a rounded rectangle, because a capsule around three lines turns into a blob that the
/// text runs out of. Fill, border, minimum height, focus ring and the 0.82 pressed opacity come from the same
/// `UsoolButton.Variant` and `UsoolButtonStyle` as every other button.
enum StateActionMetrics {
    static var horizontalPadding: CGFloat { UsoolSpace.scale[11] }
}

struct StateActionChrome<Label: View>: View {
    let variant: UsoolButton.Variant
    let isPressed: Bool
    let isEnabled: Bool
    @ViewBuilder let label: Label
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let shape = RoundedRectangle(
            cornerRadius: dynamicTypeSize.isAccessibilitySize ? UsoolRadius.xl : variant.height / 2,
            style: .continuous
        )
        label
            .padding(.horizontal, StateActionMetrics.horizontalPadding)
            .padding(.vertical, UsoolSpace.scale[6])
            .frame(maxWidth: variant.fillsWidth ? .infinity : nil, minHeight: variant.height)
            .background {
                if let fill = variant.fill(isEnabled: isEnabled) { shape.fill(fill) }
            }
            .overlay {
                if let border = variant.border { shape.strokeBorder(border, lineWidth: 1) }
            }
            .contentShape(shape)
            .usoolFocusRing(shape)
            .opacity(UsoolButtonStyle.opacity(isPressed: isPressed, isEnabled: isEnabled))
            .animation(reduceMotion ? nil : .easeOut(duration: UsoolMotion.fast), value: isPressed)
    }
}

struct StateActionButtonStyle: ButtonStyle {
    let variant: UsoolButton.Variant
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        StateActionChrome(variant: variant, isPressed: configuration.isPressed, isEnabled: isEnabled) {
            configuration.label
        }
    }
}

/// A live button for a `StateAction`.
struct StateActionButton: View {
    let action: StateAction
    let variant: UsoolButton.Variant
    var onTrigger: (() -> Void)?

    var body: some View {
        Button(action: onTrigger ?? action.trigger) {
            StateActionLabel(title: action.title, variant: variant)
        }
        .buttonStyle(StateActionButtonStyle(variant: variant))
        .disabled(!action.isEnabled)
    }
}

/// The same button in a fixed pressed or disabled state (previews and snapshots).
struct StateActionFace: View {
    let title: LocalizedStringResource
    let variant: UsoolButton.Variant
    let isPressed: Bool
    let isEnabled: Bool

    var body: some View {
        StateActionChrome(variant: variant, isPressed: isPressed, isEnabled: isEnabled) {
            StateActionLabel(title: title, variant: variant, isEnabled: isEnabled)
        }
    }
}
