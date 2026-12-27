import SwiftUI
import UsoolDesign

/// Two or more equal segments in one track, one of them chosen: the Path's "All lessons / Essentials first" control as
/// the frame draws it (`Path.dc.html:30-38`). The chosen segment is a white pill with green 700 bold text; the others
/// are bare, in the secondary text colour and semibold. Fill and weight differ as well as colour, so colour is never
/// the only signal, and VoiceOver hears the selected trait and "n of m" on each segment.
///
/// Values in, a closure out. The selection is an input: the screen decides what is chosen and passes the new choice
/// back in from `onSelect`; nothing is stored or fetched here. The labels and the group label come from the caller.
///
/// Not `Picker(.segmented)`: it cannot take the tokens or stack at accessibility sizes. At those sizes the segments
/// stack one under the other, each the width of the row and at least 44 pt tall.
///
/// Where the frame's numbers have no token the nearest one is used: the track's radius 14 is `UsoolRadius.l` (16) and
/// the segment's radius 11 is `UsoolRadius.m` (12). The two curves stay concentric: the 16 pt track less the 4 pt
/// padding is the 12 pt segment. Everything else is exact: track `UsoolColor.track`, 4 pt padding and gap
/// (`UsoolSpace.scale[2]`), 44 pt segments (a 52 pt track), 13.5 pt text (`bodyXS`), white `Surface.card`, green
/// `Green.s700`, grey `Text.secondary`. The segment's own padding (8 pt each way, `scale[4]`) has no frame value.
public struct SegmentedFilter<ID: Hashable>: View {
    /// One segment.
    public struct Option: Identifiable {
        public let id: ID
        public let label: String

        public init(id: ID, label: String) {
            self.id = id
            self.label = label
        }
    }

    private let options: [Option]
    let selection: ID
    private let groupLabel: String
    private let isEnabled: Bool
    private let onSelect: (ID) -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    /// - Parameters:
    ///   - options: the segments, in order.
    ///   - selection: the chosen segment.
    ///   - accessibilityLabel: the name of the group for VoiceOver.
    ///   - isEnabled: `false` greys every segment and stops taps.
    ///   - onSelect: called with the segment the user chose (also when it is the selected one).
    public init(
        options: [Option],
        selection: ID,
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

    /// At accessibility text sizes the segments stack one under the other.
    static func stacks(for size: DynamicTypeSize) -> Bool { size.isAccessibilitySize }

    /// Reports the chosen segment. The filter keeps no selection of its own.
    func select(_ id: ID) { onSelect(id) }

    private func positionText(_ index: Int) -> String {
        String(localized: "\(index + 1) of \(options.count)", bundle: .module)
    }

    private var layout: AnyLayout {
        let gap = UsoolSpace.scale[2]
        return Self.stacks(for: typeSize)
            ? AnyLayout(VStackLayout(spacing: gap))
            : AnyLayout(HStackLayout(spacing: gap))
    }

    public var body: some View {
        layout {
            ForEach(Array(options.enumerated()), id: \.element.id) { index, option in
                let isSelected = option.id == selection
                Button {
                    select(option.id)
                } label: {
                    SegmentLabel(label: option.label, isSelected: isSelected)
                }
                .buttonStyle(SegmentStyle(isSelected: isSelected))
                .disabled(!isEnabled)
                .accessibilityLabel(option.label)
                .accessibilityValue(positionText(index))
                .accessibilityAddTraits(ChoiceControl.traits(isSelected: isSelected))
            }
        }
        .padding(UsoolSpace.scale[2])
        .background(
            RoundedRectangle(cornerRadius: UsoolRadius.l, style: .continuous).fill(UsoolColor.track)
        )
        .accessibilityElement(children: .contain)
        .accessibilityLabel(groupLabel)
    }
}

/// The label: selected is green 700 and bold, unselected is the secondary grey and semibold, disabled is muted.
struct SegmentLabel: View {
    let label: String
    let isSelected: Bool
    @Environment(\.isEnabled) private var isEnabled

    private var color: Color {
        guard isEnabled else { return UsoolColor.Text.muted }
        return isSelected ? UsoolColor.Green.s700 : UsoolColor.Text.secondary
    }

    var body: some View {
        UsoolText(
            verbatim: label, style: .bodyXS, weight: isSelected ? .bold : .semibold, color: color, alignment: .center
        )
    }
}

/// The segment's pill: white when chosen, nothing when not, 44 pt at least each way, the one-layer pressed fade.
private struct SegmentStyle: ButtonStyle {
    let isSelected: Bool
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: UsoolRadius.m, style: .continuous)
        configuration.label
            .padding(.horizontal, UsoolSpace.scale[4])
            .padding(.vertical, UsoolSpace.scale[4])
            .frame(minWidth: Chip.minimumWidth, maxWidth: .infinity, minHeight: Chip.minimumHeight)
            .background(shape.fill(isSelected ? UsoolColor.Surface.card : Color.clear))
            .usoolPressable(shape: shape, isPressed: configuration.isPressed, isEnabled: isEnabled)
    }
}

#if DEBUG
private enum SegmentedFilterPreviewPick: Hashable {
    case all, essentials, third
}

private extension SegmentedFilter where ID == SegmentedFilterPreviewPick {
    static func sample(
        _ selection: SegmentedFilterPreviewPick, segments: Int = 2, isEnabled: Bool = true
    ) -> SegmentedFilter {
        let all: [Option] = [
            .init(id: .all, label: SegmentedFilterSample.allLessons),
            .init(id: .essentials, label: SegmentedFilterSample.essentialsFirst),
            .init(id: .third, label: SegmentedFilterSample.third),
        ]
        return SegmentedFilter(
            options: Array(all.prefix(segments)), selection: selection,
            accessibilityLabel: SegmentedFilterSample.groupLabel, isEnabled: isEnabled, onSelect: { _ in }
        )
    }
}

#Preview("Two segments, first selected") {
    SegmentedFilter.sample(.all).padding(20).background(UsoolColor.Surface.canvas)
}

#Preview("Two segments, second selected") {
    SegmentedFilter.sample(.essentials).padding(20).background(UsoolColor.Surface.canvas)
}

#Preview("Three segments, first selected") {
    SegmentedFilter.sample(.all, segments: 3).padding(20).background(UsoolColor.Surface.canvas)
}

#Preview("Three segments, second selected") {
    SegmentedFilter.sample(.essentials, segments: 3).padding(20).background(UsoolColor.Surface.canvas)
}

#Preview("Three segments, third selected") {
    SegmentedFilter.sample(.third, segments: 3).padding(20).background(UsoolColor.Surface.canvas)
}

#Preview("Disabled") {
    SegmentedFilter.sample(.essentials, isEnabled: false).padding(20).background(UsoolColor.Surface.canvas)
}

#Preview("A screen holding the selection") {
    SegmentedFilterPreviewHost().padding(20).background(UsoolColor.Surface.canvas)
}

private struct SegmentedFilterPreviewHost: View {
    @State private var selection = SegmentedFilterPreviewPick.all

    var body: some View {
        SegmentedFilter(
            options: [
                .init(id: .all, label: SegmentedFilterSample.allLessons),
                .init(id: .essentials, label: SegmentedFilterSample.essentialsFirst),
            ],
            selection: selection, accessibilityLabel: SegmentedFilterSample.groupLabel, onSelect: { selection = $0 }
        )
    }
}

#Preview("AX3") {
    ScrollView { SegmentedFilter.sample(.essentials, segments: 3).padding(20) }
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility3)
}

#Preview("AX5") {
    ScrollView { SegmentedFilter.sample(.essentials, segments: 3).padding(20) }
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility5)
}
#endif
