import SwiftUI
import UsoolDesign

/// One choice in a single-select row. Selected fills with the school's colour (or green when it is not a school) and
/// white text; the label is always shown and VoiceOver hears the selected trait, so colour is never the only signal.
/// Values in, a closure out: the caller owns the selection.
public struct Chip: View {
    static var minimumHeight: CGFloat { 44 }

    private let label: String
    private let school: TagSchool?
    private let isSelected: Bool
    private let isEnabled: Bool
    private let action: () -> Void

    public init(
        label: String,
        school: TagSchool? = nil,
        isSelected: Bool,
        isEnabled: Bool = true,
        action: @escaping () -> Void
    ) {
        self.label = label
        self.school = school
        self.isSelected = isSelected
        self.isEnabled = isEnabled
        self.action = action
    }

    static func traits(isSelected: Bool) -> AccessibilityTraits {
        isSelected ? [.isButton, .isSelected] : .isButton
    }

    /// Guarded here as well as by `.disabled`, so the rule holds wherever the chip is hosted.
    func trigger() {
        guard isEnabled else { return }
        action()
    }

    public var body: some View {
        Button(action: trigger) {
            ChipLabel(label: label, school: school, isSelected: isSelected, isEnabled: isEnabled)
        }
        .buttonStyle(ChipStyle(school: school, isSelected: isSelected, isEnabled: isEnabled))
        .disabled(!isEnabled)
        .accessibilityLabel(label)
        .accessibilityAddTraits(Self.traits(isSelected: isSelected))
    }
}

/// Colours for one chip state.
struct ChipPalette {
    static func fill(school: TagSchool?, isSelected: Bool, isEnabled: Bool) -> Color {
        guard isEnabled else { return UsoolColor.Surface.muted }
        guard isSelected else { return UsoolColor.Surface.card }
        return school?.colors.solid ?? UsoolColor.Green.s700
    }

    static func foreground(school: TagSchool?, isSelected: Bool, isEnabled: Bool) -> Color {
        guard isEnabled else { return UsoolColor.Text.muted }
        return isSelected ? UsoolColor.Text.onDark : UsoolColor.Text.primary
    }

    static func border(school: TagSchool?, isSelected: Bool, isEnabled: Bool) -> Color {
        guard isSelected else { return UsoolColor.Border.default }
        return isEnabled ? fill(school: school, isSelected: true, isEnabled: true) : UsoolColor.Text.muted
    }
}

private struct ChipLabel: View {
    let label: String
    let school: TagSchool?
    let isSelected: Bool
    let isEnabled: Bool

    var body: some View {
        UsoolText(
            verbatim: label, style: .bodyXS, weight: .bold,
            color: ChipPalette.foreground(school: school, isSelected: isSelected, isEnabled: isEnabled),
            alignment: .center
        )
    }
}

/// The pill around a label, in a given pressed and enabled state.
struct ChipChrome<Label: View>: View {
    let school: TagSchool?
    let isSelected: Bool
    let isPressed: Bool
    let isEnabled: Bool
    @ViewBuilder let label: Label
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: UsoolRadius.xl, style: .continuous)
        label
            .padding(.horizontal, UsoolSpace.scale[8])
            .padding(.vertical, UsoolSpace.scale[4])
            .frame(minHeight: Chip.minimumHeight)
            .background(shape.fill(ChipPalette.fill(school: school, isSelected: isSelected, isEnabled: isEnabled)))
            .overlay(
                shape.strokeBorder(
                    ChipPalette.border(school: school, isSelected: isSelected, isEnabled: isEnabled), lineWidth: 1
                )
            )
            .contentShape(shape)
            .usoolFocusRing(shape)
            .opacity(ChipStyle.opacity(isPressed: isPressed, isEnabled: isEnabled))
            .animation(reduceMotion ? nil : .easeOut(duration: UsoolMotion.fast), value: isPressed)
    }
}

struct ChipStyle: ButtonStyle {
    let school: TagSchool?
    let isSelected: Bool
    let isEnabled: Bool

    static func opacity(isPressed: Bool, isEnabled: Bool) -> Double {
        isEnabled && isPressed ? UsoolMotion.pressOpacity : 1
    }

    func makeBody(configuration: Configuration) -> some View {
        ChipChrome(school: school, isSelected: isSelected, isPressed: configuration.isPressed, isEnabled: isEnabled) {
            configuration.label
        }
    }
}

/// A chip face in a fixed state (previews and snapshots).
struct ChipFace: View {
    let label: String
    let school: TagSchool?
    let isSelected: Bool
    let isPressed: Bool
    let isEnabled: Bool

    static func fill(school: TagSchool?, isSelected: Bool, isEnabled: Bool) -> Color {
        ChipPalette.fill(school: school, isSelected: isSelected, isEnabled: isEnabled)
    }

    static func foreground(school: TagSchool?, isSelected: Bool, isEnabled: Bool) -> Color {
        ChipPalette.foreground(school: school, isSelected: isSelected, isEnabled: isEnabled)
    }

    var body: some View {
        ChipChrome(school: school, isSelected: isSelected, isPressed: isPressed, isEnabled: isEnabled) {
            ChipLabel(label: label, school: school, isSelected: isSelected, isEnabled: isEnabled)
        }
    }
}

/// A wrapping row of chips where exactly one can be selected. The group announces each chip's place ("1 of 5").
public struct ChipGroup: View {
    public struct Option: Identifiable, Equatable, Sendable {
        public let id: String
        public let label: String
        public let school: TagSchool?

        public init(id: String, label: String, school: TagSchool? = nil) {
            self.id = id
            self.label = label
            self.school = school
        }
    }

    private let options: [Option]
    private let selection: String?
    private let groupLabel: String
    private let isEnabled: Bool
    private let onSelect: (String) -> Void

    public init(
        options: [Option],
        selection: String?,
        accessibilityLabel: String,
        isEnabled: Bool = true,
        onSelect: @escaping (String) -> Void
    ) {
        self.options = options
        self.selection = selection
        self.groupLabel = accessibilityLabel
        self.isEnabled = isEnabled
        self.onSelect = onSelect
    }

    func isSelected(_ option: Option) -> Bool { option.id == selection }

    /// Reports the chosen option's id. Choosing the selected chip again reports it again.
    func select(_ option: Option) {
        onSelect(option.id)
    }

    static func positionText(index: Int, count: Int) -> String {
        String(localized: "\(index + 1) of \(count)", bundle: .module)
    }

    public var body: some View {
        FlowLayout(spacing: UsoolSpace.scale[4]) {
            ForEach(Array(options.enumerated()), id: \.element.id) { index, option in
                Chip(
                    label: option.label, school: option.school, isSelected: isSelected(option), isEnabled: isEnabled,
                    action: { select(option) }
                )
                .accessibilityValue(Self.positionText(index: index, count: options.count))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(groupLabel)
    }
}

#if DEBUG
extension ChipGroup.Option {
    static let schools: [ChipGroup.Option] = [
        .init(id: "hanafi", label: "Hanafi", school: .hanafi),
        .init(id: "maliki", label: "Maliki", school: .maliki),
        .init(id: "shafii", label: "Shafiʿi", school: .shafii),
        .init(id: "hanbali", label: "Hanbali", school: .hanbali),
        .init(id: "unsure", label: "Not sure yet", school: .unsure),
    ]
}

extension ChipGroup {
    /// The five schools, as on the welcome screen.
    static func schools(selection: String?) -> ChipGroup {
        ChipGroup(
            options: Option.schools, selection: selection, accessibilityLabel: "School of law", onSelect: { _ in }
        )
    }
}

#Preview("Schools, Maliki selected") {
    ChipGroup.schools(selection: "maliki")
        .padding(22)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Schools, nothing selected") {
    ChipGroup.schools(selection: nil)
        .padding(22)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Not a school, selected") {
    HStack {
        Chip(label: "Essential", isSelected: true, action: {})
        Chip(label: "All", isSelected: false, action: {})
    }
    .padding(22)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Pressed") {
    VStack(alignment: .leading, spacing: 12) {
        ChipFace(label: "Hanafi", school: .hanafi, isSelected: true, isPressed: true, isEnabled: true)
        ChipFace(label: "Maliki", school: .maliki, isSelected: false, isPressed: true, isEnabled: true)
    }
    .padding(22)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Disabled") {
    ChipGroup(
        options: ChipGroup.Option.schools, selection: "maliki", accessibilityLabel: "School of law",
        isEnabled: false, onSelect: { _ in }
    )
    .padding(22)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Schools, AX3") {
    ScrollView {
        ChipGroup.schools(selection: "shafii")
            .padding(22)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility3)
}
#endif
