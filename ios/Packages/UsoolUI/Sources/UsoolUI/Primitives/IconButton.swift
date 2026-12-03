import SwiftUI
import UsoolDesign

/// A round icon button with a 44 pt hit area. The accessibility label is a required argument of the only
/// initialiser, so an unlabelled icon button cannot be written.
public struct IconButton: View {
    public enum Style: CaseIterable, Sendable {
        /// White with a 1 pt border and a green icon (Today header).
        case bordered
        /// Soft grey fill with a black icon (lesson back button).
        case muted

        var fill: Color { self == .bordered ? UsoolColor.Surface.card : UsoolColor.Surface.muted }
        var iconColor: Color { self == .bordered ? UsoolColor.Brand.green : UsoolColor.Text.primary }
        var border: Color? { self == .bordered ? UsoolColor.Border.default : nil }
    }

    static var hitSize: CGFloat { 44 }
    static var diameter: CGFloat { 44 }

    private let systemName: String
    private let accessibilityLabel: LocalizedStringResource
    private let style: Style
    private let isEnabled: Bool
    private let action: () -> Void

    public init(
        systemName: String,
        accessibilityLabel: LocalizedStringResource,
        style: Style = .bordered,
        isEnabled: Bool = true,
        action: @escaping () -> Void
    ) {
        self.systemName = systemName
        self.accessibilityLabel = accessibilityLabel
        self.style = style
        self.isEnabled = isEnabled
        self.action = action
    }

    var labelText: String { String(localized: accessibilityLabel) }

    func trigger() {
        guard isEnabled else { return }
        action()
    }

    public var body: some View {
        Button(action: trigger) {
            Color.clear
                .frame(width: Self.diameter, height: Self.diameter)
                .accessibilityHidden(true)
        }
        .buttonStyle(IconButtonStyle(systemName: systemName, style: style))
        .disabled(!isEnabled)
        .accessibilityLabel(Text(accessibilityLabel))
    }
}

/// The circle and glyph. Used by the button style and, in a fixed state, by previews and snapshots.
struct IconButtonBody: View {
    let systemName: String
    let style: IconButton.Style
    let isPressed: Bool
    let isEnabled: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .body) private var glyphSize: CGFloat = 20

    var body: some View {
        Circle()
            .fill(style.fill)
            .overlay {
                if let border = style.border { Circle().strokeBorder(border, lineWidth: 1) }
            }
            .overlay {
                Image(systemName: systemName)
                    .resizable()
                    .scaledToFit()
                    .frame(width: min(glyphSize, 28), height: min(glyphSize, 28))
                    .foregroundStyle(isEnabled ? style.iconColor : UsoolButton.Variant.disabledForeground)
                    .accessibilityHidden(true)
            }
            .frame(width: IconButton.diameter, height: IconButton.diameter)
            .frame(minWidth: IconButton.hitSize, minHeight: IconButton.hitSize)
            .contentShape(Circle())
            .usoolFocusRing(Circle())
            .opacity(UsoolButtonStyle.opacity(isPressed: isPressed, isEnabled: isEnabled))
            .animation(reduceMotion ? nil : .easeOut(duration: UsoolMotion.fast), value: isPressed)
    }
}

struct IconButtonStyle: ButtonStyle {
    let systemName: String
    let style: IconButton.Style
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        IconButtonBody(systemName: systemName, style: style, isPressed: configuration.isPressed, isEnabled: isEnabled)
    }
}

#Preview("Bordered") {
    HStack(spacing: 8) {
        IconButton(systemName: "questionmark.circle", accessibilityLabel: "Replay the app tour", action: {})
        IconButton(systemName: "person.2", accessibilityLabel: "Your circle", action: {})
    }
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Muted back button") {
    IconButton(systemName: "chevron.left", accessibilityLabel: "Back to the path", style: .muted, action: {})
        .padding(20)
        .background(UsoolColor.Brand.white)
}

#Preview("Pressed and disabled") {
    HStack(spacing: 8) {
        IconButtonBody(systemName: "person.2", style: .bordered, isPressed: true, isEnabled: true)
        IconButton(systemName: "xmark", accessibilityLabel: "Close", isEnabled: false, action: {})
    }
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("AX3") {
    IconButton(systemName: "person.2", accessibilityLabel: "Your circle", action: {})
        .padding(20)
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility3)
}
