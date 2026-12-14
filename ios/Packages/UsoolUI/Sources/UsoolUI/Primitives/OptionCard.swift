import SwiftUI
import UsoolDesign

/// A radio option: a label, an optional sub-label and a radio mark. Selected has a 2 pt green border, a filled radio
/// mark and the selected trait for VoiceOver. Values in, a closure out: the caller owns the selection.
public struct OptionCard: View {
    static var minimumHeight: CGFloat { 64 }

    private let label: String
    private let subLabel: String?
    private let isSelected: Bool
    private let isEnabled: Bool
    private let action: () -> Void
    @Environment(\.isEnabled) private var environmentEnabled

    public init(
        label: String,
        subLabel: String?,
        isSelected: Bool,
        isEnabled: Bool = true,
        action: @escaping () -> Void
    ) {
        self.label = label
        self.subLabel = subLabel
        self.isSelected = isSelected
        self.isEnabled = isEnabled
        self.action = action
    }

    /// What VoiceOver says: the label, then the sub-label after a pause (a comma).
    static func spokenText(label: String, subLabel: String?) -> String {
        guard let subLabel, !subLabel.isEmpty else { return label }
        return "\(label), \(subLabel)"
    }

    /// What the button calls. The card is live only when its own flag and its environment (an ancestor's
    /// `.disabled(true)`) both allow it, so the rule holds wherever the card is hosted.
    func trigger(environmentEnabled: Bool) {
        guard ChoiceControl.isActive(isEnabled: isEnabled, environmentEnabled: environmentEnabled) else { return }
        action()
    }

    public var body: some View {
        Button {
            trigger(environmentEnabled: environmentEnabled)
        } label: {
            OptionCardContent(label: label, subLabel: subLabel, isSelected: isSelected, isEnabled: nil)
        }
        .buttonStyle(OptionCardStyle(isSelected: isSelected))
        .disabled(!isEnabled)
        .accessibilityLabel(Self.spokenText(label: label, subLabel: subLabel))
        .accessibilityAddTraits(ChoiceControl.traits(isSelected: isSelected))
    }
}

/// Colours and line widths for one card state.
enum OptionCardPalette {
    static func fill(isEnabled: Bool) -> Color {
        isEnabled ? UsoolColor.Surface.card : UsoolColor.Surface.muted
    }

    static func label(isEnabled: Bool) -> Color {
        isEnabled ? UsoolColor.Text.primary : UsoolColor.Text.muted
    }

    static var subLabel: Color { UsoolColor.Text.muted }

    static func border(isSelected: Bool, isEnabled: Bool) -> Color {
        guard isSelected else { return UsoolColor.Border.default }
        return isEnabled ? UsoolColor.Brand.green : UsoolColor.Text.muted
    }

    static func borderWidth(isSelected: Bool) -> CGFloat { isSelected ? 2 : 1 }

    static func radio(isSelected: Bool, isEnabled: Bool) -> Color {
        guard isSelected else { return UsoolColor.Border.radioOff }
        return isEnabled ? UsoolColor.Green.s700 : UsoolColor.Text.muted
    }
}

private struct RadioMark: View {
    let isSelected: Bool
    let isEnabled: Bool

    private static var size: CGFloat { 20 }
    private static var selectedRing: CGFloat { 6 }
    private static var unselectedRing: CGFloat { 2 }

    var body: some View {
        Circle()
            .strokeBorder(
                OptionCardPalette.radio(isSelected: isSelected, isEnabled: isEnabled),
                lineWidth: isSelected ? Self.selectedRing : Self.unselectedRing
            )
            .frame(width: Self.size, height: Self.size)
            .accessibilityHidden(true)
    }
}

/// The content. `isEnabled` is explicit on a face (previews and snapshots) and `nil` on the real card, which follows
/// the environment so an ancestor's `.disabled` greys it too.
private struct OptionCardContent: View {
    let label: String
    let subLabel: String?
    let isSelected: Bool
    let isEnabled: Bool?
    @Environment(\.isEnabled) private var environmentEnabled

    var body: some View {
        let active = isEnabled ?? environmentEnabled
        HStack(spacing: UsoolSpace.scale[6]) {
            VStack(alignment: .leading, spacing: UsoolSpace.scale[1]) {
                UsoolText(
                    verbatim: label, style: .body, weight: .bold, color: OptionCardPalette.label(isEnabled: active)
                )
                if let subLabel, !subLabel.isEmpty {
                    UsoolText(verbatim: subLabel, style: .captionS, color: OptionCardPalette.subLabel)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            RadioMark(isSelected: isSelected, isEnabled: active)
        }
    }
}

/// The rounded card around the content, in a given pressed and enabled state.
struct OptionCardChrome<Label: View>: View {
    let isSelected: Bool
    let isPressed: Bool
    let isEnabled: Bool
    @ViewBuilder let label: Label
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: UsoolRadius.l, style: .continuous)
        label
            .padding(.horizontal, UsoolSpace.scale[8])
            .padding(.vertical, UsoolSpace.scale[6])
            .frame(maxWidth: .infinity, minHeight: OptionCard.minimumHeight, alignment: .leading)
            .background(shape.fill(OptionCardPalette.fill(isEnabled: isEnabled)))
            .overlay(
                shape.strokeBorder(
                    OptionCardPalette.border(isSelected: isSelected, isEnabled: isEnabled),
                    lineWidth: OptionCardPalette.borderWidth(isSelected: isSelected)
                )
            )
            .contentShape(shape)
            .usoolFocusRing(shape)
            .opacity(OptionCardStyle.opacity(isPressed: isPressed, isEnabled: isEnabled))
            .animation(reduceMotion ? nil : .easeOut(duration: UsoolMotion.fast), value: isPressed)
    }
}

/// The card's `.disabled(!isEnabled)` wraps this style, so the environment's `isEnabled` already holds the card's own
/// flag and an ancestor's; the style reads only that.
struct OptionCardStyle: ButtonStyle {
    let isSelected: Bool
    @Environment(\.isEnabled) private var environmentEnabled

    static func opacity(isPressed: Bool, isEnabled: Bool) -> Double {
        isEnabled && isPressed ? UsoolMotion.pressOpacity : 1
    }

    func makeBody(configuration: Configuration) -> some View {
        OptionCardChrome(
            isSelected: isSelected, isPressed: configuration.isPressed,
            isEnabled: environmentEnabled
        ) {
            configuration.label
        }
    }
}

/// A card face in a fixed state (previews and snapshots).
struct OptionCardFace: View {
    let label: String
    let subLabel: String?
    let isSelected: Bool
    let isPressed: Bool
    let isEnabled: Bool

    var body: some View {
        OptionCardChrome(isSelected: isSelected, isPressed: isPressed, isEnabled: isEnabled) {
            OptionCardContent(label: label, subLabel: subLabel, isSelected: isSelected, isEnabled: isEnabled)
        }
    }
}

#if DEBUG
private struct OptionCardPreviewList: View {
    var selected: Int?
    var isEnabled = true

    private let items = [
        ("I just took my shahadah", "Start with the essentials: wudu and prayer"),
        ("I've been Muslim a few months", "Fill gaps in belief and worship"),
        ("I want to rebuild my basics", "Work through every stage in order"),
    ]

    var body: some View {
        VStack(spacing: UsoolSpace.scale[5]) {
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                OptionCard(
                    label: item.0, subLabel: item.1, isSelected: index == selected, isEnabled: isEnabled, action: {}
                )
            }
        }
        .padding(22)
    }
}

#Preview("First selected") {
    OptionCardPreviewList(selected: 0).background(UsoolColor.Surface.canvas)
}

#Preview("Nothing selected") {
    OptionCardPreviewList(selected: nil).background(UsoolColor.Surface.canvas)
}

#Preview("Pressed") {
    VStack(spacing: UsoolSpace.scale[5]) {
        OptionCardFace(label: "Selected", subLabel: "Sub-label", isSelected: true, isPressed: true, isEnabled: true)
        OptionCardFace(label: "Unselected", subLabel: "Sub-label", isSelected: false, isPressed: true, isEnabled: true)
    }
    .padding(22)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Disabled") {
    OptionCardPreviewList(selected: 1, isEnabled: false).background(UsoolColor.Surface.canvas)
}

#Preview("No sub-label") {
    OptionCard(label: "Just a label", subLabel: nil, isSelected: false, action: {})
        .padding(22)
        .background(UsoolColor.Surface.canvas)
}

#Preview("AX3") {
    ScrollView { OptionCardPreviewList(selected: 0) }
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility3)
}
#endif
