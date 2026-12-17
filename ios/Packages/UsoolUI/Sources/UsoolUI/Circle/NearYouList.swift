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
    /// The frame's stroke width on the 24-unit grid (`stroke-width="1.8"`).
    static var glyphStroke: CGFloat { 1.8 }
    /// The frame's stroke: `stroke-linejoin="round"` and no `stroke-linecap`, so the ends are butt (the SVG default).
    static func glyphStyle(size: CGFloat) -> StrokeStyle {
        StrokeStyle(lineWidth: glyphStroke * size / 24, lineCap: .butt, lineJoin: .round)
    }
    static var minimumRowHeight: CGFloat { tileSize + 2 * rowVerticalPadding }
    static let titleColor = UsoolColor.Text.primary
    static let detailColor = UsoolColor.Text.muted
}

extension NearYouList.RowKind {
    var tint: Color { self == .fridayPrayer ? UsoolColor.Surface.greenTint : UsoolColor.Surface.goldTint }
    var iconColor: Color { self == .fridayPrayer ? UsoolColor.Brand.green : UsoolColor.Gold.s700 }
}

/// The masjid glyph the Circle frame draws for Friday prayer (`Circle.dc.html`, the first "Near you" row): an arched
/// building with a door, `M4 21V11a8 8 0 0 1 16 0v10z` and `M10 21v-4a2 2 0 0 1 4 0v4` on a 24-unit grid. Drawn
/// from that grid and scaled to the rect, like `PostureFigure`. Stroke it; it has no fill.
struct MasjidGlyph: Shape {
    func path(in rect: CGRect) -> Path {
        let unit = min(rect.width, rect.height) / 24
        let origin = CGPoint(x: rect.midX - 12 * unit, y: rect.midY - 12 * unit)
        func point(_ col: CGFloat, _ row: CGFloat) -> CGPoint {
            CGPoint(x: origin.x + col * unit, y: origin.y + row * unit)
        }
        var path = Path()
        // The building: up the left wall, over the dome (a half circle of radius 8), down the right wall, shut.
        path.move(to: point(4, 21))
        path.addLine(to: point(4, 11))
        path.addArc(
            center: point(12, 11), radius: 8 * unit, startAngle: .degrees(180), endAngle: .degrees(0),
            clockwise: false
        )
        path.addLine(to: point(20, 21))
        path.closeSubpath()
        // The door: up, over an arch of radius 2, down.
        path.move(to: point(10, 21))
        path.addLine(to: point(10, 17))
        path.addArc(
            center: point(12, 17), radius: 2 * unit, startAngle: .degrees(180), endAngle: .degrees(0),
            clockwise: false
        )
        path.addLine(to: point(14, 21))
        return path
    }
}

/// What a row looks like, without the white box around it.
struct NearYouRowContent: View {
    let row: NearYouList.Row
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .body) private var scaledGlyph = NearYouMetrics.glyphSize

    private var tile: some View {
        glyph(size: min(scaledGlyph, NearYouMetrics.glyphLimit))
            .foregroundStyle(row.kind.iconColor)
            .frame(width: NearYouMetrics.tileSize, height: NearYouMetrics.tileSize)
            .background(
                RoundedRectangle(cornerRadius: UsoolRadius.m, style: .continuous).fill(row.kind.tint)
            )
            .accessibilityHidden(true)
    }

    @ViewBuilder private func glyph(size: CGFloat) -> some View {
        switch row.kind {
        case .fridayPrayer:
            MasjidGlyph()
                .stroke(row.kind.iconColor, style: NearYouMetrics.glyphStyle(size: size))
                .frame(width: size, height: size)
        case .newMuslimCircle:
            Image(systemName: "person.2")
                .resizable()
                .scaledToFit()
                .frame(width: size, height: size)
        }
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
        }
    }
}

/// One row: the white rounded box around the content, read by VoiceOver as one element. A row is information, not a
/// control (PRD 6.16 gives it no action), so it has no pressed or disabled state and no chevron.
struct NearYouRow: View {
    let row: NearYouList.Row

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: UsoolRadius.l, style: .continuous)
        NearYouRowContent(row: row)
            .padding(.horizontal, NearYouMetrics.rowHorizontalPadding)
            .padding(.vertical, NearYouMetrics.rowVerticalPadding)
            .frame(maxWidth: .infinity, minHeight: NearYouMetrics.minimumRowHeight, alignment: .leading)
            .background(shape.fill(UsoolColor.Surface.card))
            .overlay(shape.strokeBorder(UsoolColor.Border.default, lineWidth: NearYouMetrics.borderWidth))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(
                Text(
                    verbatim: NearYouList.spokenText(
                        title: String(localized: row.title), name: row.name, time: row.time
                    )
                )
            )
    }
}

/// The "Near you" section of "Your circle": Friday prayer and new-Muslim circle rows for the partners the screen
/// found near the person. Everything arrives as values: the screen fetches `/directory`, filters it on the device
/// and passes finished rows. The list never receives a coordinate or a distance. An empty list shows the empty state
/// the screen passes in (Content Spec 7.7: no partners near you, or no location). Rows have no action: neither the
/// PRD (6.16) nor the frame gives them one.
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

    /// The second line of a row, `{name} · {time}` (Content Spec 7.8). The join is a String Catalog key, so a
    /// translation can reorder it.
    static func detailText(name: String, time: String) -> String {
        String(localized: "nearYou.row.detail", defaultValue: "\(name) · \(time)", bundle: .module)
    }

    /// What VoiceOver says for a row: one element, with pauses between the parts.
    static func spokenText(title: String, name: String, time: String) -> String {
        String(localized: "nearYou.row.spoken", defaultValue: "\(title), \(name), \(time)", bundle: .module)
    }

    private let heading: LocalizedStringResource
    private let rows: [Row]
    private let emptyState: EmptyState

    public init(heading: LocalizedStringResource, rows: [Row], emptyState: EmptyState) {
        self.heading = heading
        self.rows = rows
        self.emptyState = emptyState
    }

    public var body: some View {
        // Built outside the `ForEach` closure, so a test can read the rows off the view.
        let rowViews = rows.map { NearYouRow(row: $0) }
        VStack(alignment: .leading, spacing: NearYouMetrics.headingSpacing) {
            UsoolText(verbatim: String(localized: heading), style: .bodyS, weight: .extrabold)
                .accessibilityAddTraits(Self.headingTraits)
            if rows.isEmpty {
                emptyState
            } else {
                VStack(spacing: NearYouMetrics.rowSpacing) {
                    ForEach(Array(rowViews.enumerated()), id: \.offset) { $0.element }
                }
            }
        }
    }
}

#if DEBUG
private typealias Samples = PreviewSamples

@MainActor private var sampleRows: [NearYouList.Row] {
    [
        NearYouList.Row(
            id: "jumuah", kind: .fridayPrayer, title: Samples.resource(Samples.circleNearYouJumuah),
            name: Samples.syntheticPartnerName, time: Samples.syntheticJumuahTime()
        ),
        NearYouList.Row(
            id: "circle", kind: .newMuslimCircle, title: Samples.resource(Samples.circleNearYouCircle),
            name: Samples.syntheticPartnerName, time: Samples.syntheticCircleTime()
        ),
    ]
}

@MainActor private var sampleEmptyState: EmptyState {
    EmptyState(
        systemImage: "person.3", title: Samples.resource(Samples.emptyCircleNoPartnersTitle),
        message: Samples.resource(Samples.emptyCircleNoPartnersBody)
    )
}

@MainActor private func sampleList(rows: [NearYouList.Row] = sampleRows) -> some View {
    NearYouList(heading: Samples.resource(Samples.circleNearYouTitle), rows: rows, emptyState: sampleEmptyState)
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Rows") { sampleList() }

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
