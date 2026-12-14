import SwiftUI
import UsoolDesign

enum NearYouMetrics {
    static var rowSpacing: CGFloat { UsoolSpace.scale[4] }
    static var headingSpacing: CGFloat { UsoolSpace.scale[4] }
    static var rowHorizontalPadding: CGFloat { UsoolSpace.scale[7] }
    static var rowVerticalPadding: CGFloat { UsoolSpace.scale[6] }
    static var contentSpacing: CGFloat { UsoolSpace.scale[6] }
    static var textSpacing: CGFloat { UsoolSpace.scale[1] }
    static var borderWidth: CGFloat { 1 }
    static var tileSize: CGFloat { UsoolSpace.scale[14] }
    static var glyphSize: CGFloat { 20 }
    static var glyphLimit: CGFloat { 28 }
    static var minimumRowHeight: CGFloat { tileSize + 2 * rowVerticalPadding }
    static let titleColor = UsoolColor.Text.primary
    static let detailColor = UsoolColor.Text.muted
}

extension NearYouList.RowKind {
    var systemImage: String { self == .fridayPrayer ? "building.columns" : "person.2" }
    var tint: Color { self == .fridayPrayer ? UsoolColor.Surface.greenTint : UsoolColor.Surface.goldTint }
    var iconColor: Color { self == .fridayPrayer ? UsoolColor.Brand.green : UsoolColor.Gold.s700 }
}

/// What a row looks like, without the button around it.
struct NearYouRowContent: View {
    let row: NearYouList.Row
    let showsChevron: Bool
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .body) private var scaledGlyph = NearYouMetrics.glyphSize

    private var tile: some View {
        let glyph = min(scaledGlyph, NearYouMetrics.glyphLimit)
        return Image(systemName: row.kind.systemImage)
            .resizable()
            .scaledToFit()
            .frame(width: glyph, height: glyph)
            .foregroundStyle(row.kind.iconColor)
            .frame(width: NearYouMetrics.tileSize, height: NearYouMetrics.tileSize)
            .background(
                RoundedRectangle(cornerRadius: UsoolRadius.m, style: .continuous).fill(row.kind.tint)
            )
            .accessibilityHidden(true)
    }

    private var text: some View {
        VStack(alignment: .leading, spacing: NearYouMetrics.textSpacing) {
            UsoolText(
                verbatim: String(localized: row.title), style: .bodyS, weight: .bold,
                color: NearYouMetrics.titleColor
            )
            UsoolText(
                verbatim: NearYouList.detailText(name: row.name, time: row.time), style: .captionS,
                color: NearYouMetrics.detailColor
            )
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    var body: some View {
        // The tile sits above the text from accessibility sizes, so the words keep the whole row.
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: NearYouMetrics.contentSpacing))
            : AnyLayout(HStackLayout(spacing: NearYouMetrics.contentSpacing))
        layout {
            tile
            text
            if showsChevron {
                Image(systemName: "chevron.right")
                    .foregroundStyle(NearYouMetrics.detailColor)
                    .accessibilityHidden(true)
            }
        }
    }
}

/// The white rounded row around the content, in a given pressed and enabled state.
struct NearYouRowChrome<Label: View>: View {
    let isPressed: Bool
    let isEnabled: Bool
    @ViewBuilder let label: Label
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: UsoolRadius.l, style: .continuous)
        label
            .padding(.horizontal, NearYouMetrics.rowHorizontalPadding)
            .padding(.vertical, NearYouMetrics.rowVerticalPadding)
            .frame(maxWidth: .infinity, minHeight: NearYouMetrics.minimumRowHeight, alignment: .leading)
            .background(shape.fill(UsoolColor.Surface.card))
            .overlay(shape.strokeBorder(UsoolColor.Border.default, lineWidth: NearYouMetrics.borderWidth))
            .contentShape(shape)
            .usoolFocusRing(shape)
            .opacity(NearYouRowStyle.opacity(isPressed: isPressed, isEnabled: isEnabled))
            .animation(reduceMotion ? nil : .easeOut(duration: UsoolMotion.fast), value: isPressed)
    }
}

struct NearYouRowStyle: ButtonStyle {
    let isEnabled: Bool

    static func opacity(isPressed: Bool, isEnabled: Bool) -> Double {
        isEnabled && isPressed ? UsoolMotion.pressOpacity : 1
    }

    func makeBody(configuration: Configuration) -> some View {
        NearYouRowChrome(isPressed: configuration.isPressed, isEnabled: isEnabled) { configuration.label }
    }
}

/// A row in a fixed pressed or disabled state (previews and snapshots).
struct NearYouRowFace: View {
    let row: NearYouList.Row
    let isTappable: Bool
    let isPressed: Bool
    let isEnabled: Bool

    var body: some View {
        NearYouRowChrome(isPressed: isPressed, isEnabled: isEnabled) {
            NearYouRowContent(row: row, showsChevron: isTappable)
        }
    }
}

/// The one layout: the heading, then the rows or the empty state.
struct NearYouListLayout<RowView: View, EmptyContent: View>: View {
    let heading: String
    let rows: [NearYouList.Row]
    @ViewBuilder let rowView: (NearYouList.Row) -> RowView
    @ViewBuilder let emptyView: EmptyContent

    var body: some View {
        VStack(alignment: .leading, spacing: NearYouMetrics.headingSpacing) {
            UsoolText(verbatim: heading, style: .bodyS, weight: .extrabold)
                .accessibilityAddTraits(NearYouList.headingTraits)
            if rows.isEmpty {
                emptyView
            } else {
                VStack(spacing: NearYouMetrics.rowSpacing) {
                    ForEach(rows) { rowView($0) }
                }
            }
        }
    }
}

/// The "Near you" section of "Your circle": Friday prayer and new-Muslim circle rows for the partners the screen
/// found near the person. Everything arrives as values: the screen fetches `/directory`, filters it on the device
/// and passes finished rows. The list never receives a coordinate or a distance. An empty list shows the empty state
/// the screen passes in (Content Spec 7.7: no partners near you, or no location). Rows are static unless the screen
/// passes `onSelect`, and then each row is one button.
public struct NearYouList: View {
    public enum RowKind: CaseIterable, Sendable {
        case fridayPrayer, newMuslimCircle
    }

    public struct Row: Identifiable {
        public let id: String
        public let kind: RowKind
        public let title: LocalizedStringResource
        public let name: String
        public let time: String

        /// `name` and `time` are partner data, already formatted by the screen.
        public init(id: String, kind: RowKind, title: LocalizedStringResource, name: String, time: String) {
            self.id = id
            self.kind = kind
            self.title = title
            self.name = name
            self.time = time
        }
    }

    static let headingTraits: AccessibilityTraits = .isHeader

    static func rowTraits(isTappable: Bool) -> AccessibilityTraits { isTappable ? .isButton : [] }

    /// The second line of a row, `{name} · {time}` (Content Spec 7.8).
    static func detailText(name: String, time: String) -> String { "\(name) · \(time)" }

    /// What VoiceOver says for a row: one element, with pauses between the parts.
    static func spokenText(title: String, name: String, time: String) -> String { "\(title), \(name), \(time)" }

    private let heading: LocalizedStringResource
    private let rows: [Row]
    private let emptyState: EmptyState
    private let isEnabled: Bool
    private let onSelect: ((Row.ID) -> Void)?

    public init(
        heading: LocalizedStringResource,
        rows: [Row],
        emptyState: EmptyState,
        isEnabled: Bool = true,
        onSelect: ((Row.ID) -> Void)? = nil
    ) {
        self.heading = heading
        self.rows = rows
        self.emptyState = emptyState
        self.isEnabled = isEnabled
        self.onSelect = onSelect
    }

    var showsEmptyState: Bool { rows.isEmpty }

    /// Guarded here as well as by `.disabled`, so the rule holds wherever the list is hosted.
    func select(_ id: Row.ID) {
        guard isEnabled else { return }
        onSelect?(id)
    }

    private func spoken(_ row: Row) -> String {
        Self.spokenText(title: String(localized: row.title), name: row.name, time: row.time)
    }

    @ViewBuilder private func rowView(_ row: Row) -> some View {
        if onSelect != nil {
            Button { select(row.id) } label: {
                NearYouRowContent(row: row, showsChevron: true)
            }
            .buttonStyle(NearYouRowStyle(isEnabled: isEnabled))
            .disabled(!isEnabled)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(spoken(row))
            .accessibilityAddTraits(Self.rowTraits(isTappable: true))
        } else {
            NearYouRowChrome(isPressed: false, isEnabled: true) {
                NearYouRowContent(row: row, showsChevron: false)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(spoken(row))
            .accessibilityAddTraits(Self.rowTraits(isTappable: false))
        }
    }

    public var body: some View {
        NearYouListLayout(heading: String(localized: heading), rows: rows) { row in
            rowView(row)
        } emptyView: {
            emptyState
        }
    }
}

#if DEBUG
private typealias Samples = PreviewSamples

@MainActor private var sampleRows: [NearYouList.Row] {
    [
        NearYouList.Row(
            id: "jumuah", kind: .fridayPrayer, title: Samples.resource(Samples.circleNearYouJumuah),
            name: Samples.syntheticPartnerName, time: Samples.syntheticJumuahTime
        ),
        NearYouList.Row(
            id: "circle", kind: .newMuslimCircle, title: Samples.resource(Samples.circleNearYouCircle),
            name: Samples.syntheticPartnerName, time: Samples.syntheticCircleTime
        ),
    ]
}

@MainActor private var sampleEmptyState: EmptyState {
    EmptyState(
        systemImage: "person.3", title: Samples.resource(Samples.emptyCircleNoPartnersTitle),
        message: Samples.resource(Samples.emptyCircleNoPartnersBody)
    )
}

@MainActor private func sampleList(
    rows: [NearYouList.Row] = sampleRows, isEnabled: Bool = true, onSelect: ((String) -> Void)? = nil
) -> some View {
    NearYouList(
        heading: Samples.resource(Samples.circleNearYouTitle), rows: rows, emptyState: sampleEmptyState,
        isEnabled: isEnabled, onSelect: onSelect
    )
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Rows") { sampleList() }

#Preview("Tappable rows") { sampleList(onSelect: { _ in }) }

#Preview("Row pressed") {
    NearYouRowFace(row: sampleRows[0], isTappable: true, isPressed: true, isEnabled: true)
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Rows disabled") { sampleList(isEnabled: false, onSelect: { _ in }) }

#Preview("Empty") { sampleList(rows: []) }

#Preview("Rows, AX3") {
    ScrollView { sampleList() }.dynamicTypeSize(.accessibility3)
}

#Preview("Rows, AX5") {
    ScrollView { sampleList() }.dynamicTypeSize(.accessibility5)
}

#Preview("Empty, AX5") {
    ScrollView { sampleList(rows: []) }.dynamicTypeSize(.accessibility5)
}
#endif
