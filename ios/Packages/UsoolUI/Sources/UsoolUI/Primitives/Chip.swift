import SwiftUI
import UsoolDesign

/// One choice in a single-select row. Selected fills with the school's colour (or green when it is not a school) and
/// white text; the label is always shown and VoiceOver hears the selected trait, so colour is never the only signal.
/// Values in, a closure out: the caller owns the selection.
public struct Chip: View {
    static var minimumHeight: CGFloat { 44 }
    static var minimumWidth: CGFloat { 44 }

    private let label: String
    private let school: TagSchool?
    private let isSelected: Bool
    private let isEnabled: Bool
    private let action: () -> Void
    @Environment(\.isEnabled) private var environmentEnabled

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

    /// What the button calls. The chip is live only when its own flag and its environment (an ancestor's
    /// `.disabled(true)`) both allow it, so the rule holds wherever the chip is hosted.
    func trigger(environmentEnabled: Bool) {
        guard ChoiceControl.isActive(isEnabled: isEnabled, environmentEnabled: environmentEnabled) else { return }
        action()
    }

    public var body: some View {
        Button {
            trigger(environmentEnabled: environmentEnabled)
        } label: {
            ChipLabel(label: label, isSelected: isSelected, isEnabled: nil)
        }
        .buttonStyle(ChipStyle(school: school, isSelected: isSelected))
        .disabled(!isEnabled)
        .accessibilityLabel(label)
        .accessibilityAddTraits(ChoiceControl.traits(isSelected: isSelected))
    }
}

/// Colours for one chip state.
struct ChipPalette {
    static func fill(school: TagSchool?, isSelected: Bool, isEnabled: Bool) -> Color {
        guard isEnabled else { return UsoolColor.Surface.muted }
        guard isSelected else { return UsoolColor.Surface.card }
        return school?.colors.solid ?? UsoolColor.Green.s700
    }

    static func foreground(isSelected: Bool, isEnabled: Bool) -> Color {
        guard isEnabled else { return UsoolColor.Text.muted }
        return isSelected ? UsoolColor.Text.onDark : UsoolColor.Text.primary
    }

    static func border(school: TagSchool?, isSelected: Bool, isEnabled: Bool) -> Color {
        guard isSelected else { return UsoolColor.Border.default }
        return isEnabled ? fill(school: school, isSelected: true, isEnabled: true) : UsoolColor.Text.muted
    }
}

/// The label. `isEnabled` is explicit on a face (previews and snapshots) and `nil` on the real chip, which follows
/// the environment so an ancestor's `.disabled` greys it too.
private struct ChipLabel: View {
    let label: String
    let isSelected: Bool
    let isEnabled: Bool?
    @Environment(\.isEnabled) private var environmentEnabled

    var body: some View {
        UsoolText(
            verbatim: label, style: .bodyXS, weight: .bold,
            color: ChipPalette.foreground(isSelected: isSelected, isEnabled: isEnabled ?? environmentEnabled),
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
            .frame(minWidth: Chip.minimumWidth, minHeight: Chip.minimumHeight)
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

/// The chip's `.disabled(!isEnabled)` wraps this style, so the environment's `isEnabled` already holds the chip's own
/// flag and an ancestor's; the style reads only that.
struct ChipStyle: ButtonStyle {
    let school: TagSchool?
    let isSelected: Bool
    @Environment(\.isEnabled) private var environmentEnabled

    static func opacity(isPressed: Bool, isEnabled: Bool) -> Double {
        isEnabled && isPressed ? UsoolMotion.pressOpacity : 1
    }

    func makeBody(configuration: Configuration) -> some View {
        ChipChrome(
            school: school, isSelected: isSelected, isPressed: configuration.isPressed,
            isEnabled: environmentEnabled
        ) {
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

    var body: some View {
        ChipChrome(school: school, isSelected: isSelected, isPressed: isPressed, isEnabled: isEnabled) {
            ChipLabel(label: label, isSelected: isSelected, isEnabled: isEnabled)
        }
    }
}

/// A wrapping row of chips where exactly one can be selected. The group announces each chip's place ("1 of 5").
/// Generic over the id so a screen passes its own enum.
public struct ChipGroup<ID: Hashable & Sendable>: View {
    public struct Option: Identifiable, Equatable, Sendable {
        public let id: ID
        public let label: String
        public let school: TagSchool?

        public init(id: ID, label: String, school: TagSchool? = nil) {
            self.id = id
            self.label = label
            self.school = school
        }
    }

    private let options: [Option]
    private let selection: ID?
    private let groupLabel: String
    private let isEnabled: Bool
    private let onSelect: (ID) -> Void

    public init(
        options: [Option],
        selection: ID?,
        accessibilityLabel: String,
        isEnabled: Bool = true,
        onSelect: @escaping (ID) -> Void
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
/// The five schools of the welcome screen, as a screen would define them.
enum SchoolChoice: Hashable, Sendable {
    case hanafi, maliki, shafii, hanbali, unsure
}

extension ChipGroup.Option where ID == SchoolChoice {
    static var schools: [ChipGroup<SchoolChoice>.Option] {
        [
            .init(id: .hanafi, label: "Hanafi", school: .hanafi),
            .init(id: .maliki, label: "Maliki", school: .maliki),
            .init(id: .shafii, label: "Shafiʿi", school: .shafii),
            .init(id: .hanbali, label: "Hanbali", school: .hanbali),
            .init(id: .unsure, label: "Not sure yet", school: .unsure),
        ]
    }
}

extension ChipGroup where ID == SchoolChoice {
    /// The five schools, as on the welcome screen.
    static func schools(selection: SchoolChoice?, isEnabled: Bool = true) -> ChipGroup<SchoolChoice> {
        ChipGroup(
            options: Option.schools, selection: selection, accessibilityLabel: "School of law",
            isEnabled: isEnabled, onSelect: { _ in }
        )
    }
}

#Preview("Schools, Maliki selected") {
    ChipGroup.schools(selection: .maliki)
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
    ChipGroup.schools(selection: .maliki, isEnabled: false)
        .padding(22)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Disabled by an ancestor") {
    ChipGroup.schools(selection: .maliki)
        .disabled(true)
        .padding(22)
        .background(UsoolColor.Surface.canvas)
}

#Preview("One-letter label") {
    HStack {
        Chip(label: "A", isSelected: true, action: {})
        Chip(label: "B", isSelected: false, action: {})
    }
    .padding(22)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Schools, AX3") {
    ScrollView {
        ChipGroup.schools(selection: .shafii)
            .padding(22)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility3)
}

#Preview("Long label, AX5") {
    ScrollView {
        ChipGroup(
            options: [
                .init(id: SchoolChoice.hanafi, label: "A rather long answer that has to wrap", school: .hanafi),
                .init(id: SchoolChoice.maliki, label: "Maliki", school: .maliki),
            ],
            selection: .hanafi, accessibilityLabel: "School of law", onSelect: { _ in }
        )
        .padding(22)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility5)
}
#endif
