import SwiftUI
import UsoolDesign

/// The app's text button: primary (green pill, 56), secondary (white pill, 44), on-dark (white pill for black
/// surfaces) and ghost link. Pressed opacity is 0.82; a disabled button never fires its action.
public struct UsoolButton: View {
    public enum Variant: CaseIterable, Sendable {
        case primary, secondary, onDark, ghost

        /// Primary is `green.700` (`#007A00`), never the brand green (`#009000`, 4.2:1 on white).
        var fill: Color? {
            switch self {
            case .primary: UsoolColor.Green.s700
            case .secondary: UsoolColor.Surface.card
            case .onDark: UsoolColor.Brand.white
            case .ghost: nil
            }
        }

        var foreground: Color {
            switch self {
            case .primary: UsoolColor.Text.onDark
            case .secondary, .ghost: UsoolColor.Green.s700
            case .onDark: UsoolColor.Text.primary
            }
        }

        /// Disabled is grey with muted text, not a faded copy: it stays legible (4.5:1) and is not colour-only.
        static let disabledFill = UsoolColor.Surface.muted
        static let disabledForeground = UsoolColor.Text.muted

        func fill(isEnabled: Bool) -> Color? { isEnabled ? fill : (self == .ghost ? nil : Self.disabledFill) }
        func foreground(isEnabled: Bool) -> Color { isEnabled ? foreground : Self.disabledForeground }

        var border: Color? { self == .secondary ? UsoolColor.Border.default : nil }
        var height: CGFloat { (self == .primary || self == .onDark) ? 56 : 44 }
        var fillsWidth: Bool { self == .primary || self == .onDark }
        var textStyle: UsoolFont.Style { (self == .primary || self == .onDark) ? .bodyL : .bodyS }
    }

    private let title: LocalizedStringKey
    private let variant: Variant
    private let isEnabled: Bool
    private let action: () -> Void

    public init(
        _ title: LocalizedStringKey,
        variant: Variant = .primary,
        isEnabled: Bool = true,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.variant = variant
        self.isEnabled = isEnabled
        self.action = action
    }

    /// Guarded here as well as by `.disabled`, so the rule holds wherever the button is hosted.
    func trigger() {
        guard isEnabled else { return }
        action()
    }

    public var body: some View {
        Button(action: trigger) {
            ButtonTitle(title: title, variant: variant)
        }
        .buttonStyle(UsoolButtonStyle(variant: variant))
        .disabled(!isEnabled)
    }
}

/// The pill around a label. Public views build it through `UsoolButtonStyle`; snapshots and previews use
/// `UsoolButtonBody` to show a fixed pressed or disabled state.
struct UsoolButtonChrome<Label: View>: View {
    let variant: UsoolButton.Variant
    let isPressed: Bool
    let isEnabled: Bool
    @ViewBuilder let label: Label
    @Environment(\.isEnabled) private var environmentEnabled
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// 24 pt at default sizes. At accessibility sizes a long title wraps, so the sides give back 8 pt each to keep
    /// whole words on a line (the corner curve takes 5 pt at the first line, so 16 stays inside the shape).
    static func horizontalPadding(isAccessibilitySize: Bool) -> CGFloat {
        isAccessibilitySize ? UsoolSpace.scale[8] : UsoolSpace.scale[11]
    }

    var body: some View {
        // An ancestor's `.disabled` counts too, so a fixed-state face drawn inside one shows the disabled look.
        let isEnabled = UsoolEnabled.combined(isEnabled, environmentEnabled)
        // The corner radius is half the single-line height at every size, so when the title wraps the corners do
        // not swallow the first and last lines (a capsule would grow its radius with the height).
        let shape = RoundedRectangle(cornerRadius: variant.height / 2, style: .continuous)
        label
            .padding(.horizontal, Self.horizontalPadding(isAccessibilitySize: dynamicTypeSize.isAccessibilitySize))
            .padding(.vertical, UsoolSpace.scale[6])
            .frame(maxWidth: variant.fillsWidth ? .infinity : nil, minHeight: variant.height)
            .fixedSize(horizontal: false, vertical: true)
            .background {
                if let fill = variant.fill(isEnabled: isEnabled) { shape.fill(fill) }
            }
            .overlay {
                if let border = variant.border { shape.strokeBorder(border, lineWidth: 1) }
            }
            .usoolPressable(shape: shape, isPressed: isPressed, isEnabled: isEnabled)
    }
}

struct UsoolButtonStyle: ButtonStyle {
    let variant: UsoolButton.Variant
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        UsoolButtonChrome(variant: variant, isPressed: configuration.isPressed, isEnabled: isEnabled) {
            configuration.label
        }
    }
}

/// A button face in a fixed state (previews and snapshots).
struct UsoolButtonBody: View {
    let title: LocalizedStringKey
    let variant: UsoolButton.Variant
    let isPressed: Bool
    let isEnabled: Bool

    var body: some View {
        UsoolButtonChrome(variant: variant, isPressed: isPressed, isEnabled: isEnabled) {
            ButtonTitle(title: title, variant: variant, isEnabled: isEnabled)
        }
    }
}

private struct ButtonTitle: View {
    let title: LocalizedStringKey
    let variant: UsoolButton.Variant
    var isEnabled: Bool?
    @Environment(\.isEnabled) private var environmentEnabled

    var body: some View {
        UsoolText(
            title, style: variant.textStyle, weight: .bold,
            color: variant.foreground(isEnabled: UsoolEnabled.combined(isEnabled ?? true, environmentEnabled)),
            alignment: .center
        )
    }
}

#Preview("Primary") {
    UsoolButton("Continue", action: {}).padding(20).background(UsoolColor.Surface.canvas)
}

#Preview("Secondary") {
    UsoolButton("Not now", variant: .secondary, action: {}).padding(20).background(UsoolColor.Surface.canvas)
}

#Preview("On dark") {
    UsoolButton("Begin", variant: .onDark, action: {}).padding(20).background(UsoolColor.Brand.black)
}

#Preview("Ghost link") {
    UsoolButton("Skip the tour", variant: .ghost, action: {}).padding(20).background(UsoolColor.Surface.canvas)
}

#Preview("Pressed") {
    VStack(spacing: 12) {
        ForEach(UsoolButton.Variant.allCases, id: \.self) { variant in
            UsoolButtonBody(title: "Continue", variant: variant, isPressed: true, isEnabled: true)
        }
    }
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Disabled") {
    UsoolButton("Continue", isEnabled: false, action: {}).padding(20).background(UsoolColor.Surface.canvas)
}

#Preview("All variants, AX3") {
    VStack(spacing: 12) {
        UsoolButton("Continue", action: {})
        UsoolButton("Not now", variant: .secondary, action: {})
        UsoolButton("Skip the tour", variant: .ghost, action: {})
    }
    .padding(20)
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility3)
}
