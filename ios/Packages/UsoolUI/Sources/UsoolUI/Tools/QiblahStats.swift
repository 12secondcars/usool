import SwiftUI
import UsoolDesign

/// The three cells under the dial: the qiblah's bearing from north, the distance to Makkah, and the place the
/// qiblah was worked out from. Everything is a value from the caller. The numbers are formatted here with
/// `Measurement` format styles (the user's separators; distance always in kilometres, as the prototype shows it). The
/// place is a display name the feature layer chose ("Toronto", "Near you"): this view has no coordinates and shows
/// none (CLAUDE.md §2).
public struct QiblahStats: View {
    let bearingDegrees: Double
    let direction: CompassPoint
    let distanceKm: Double
    let placeName: String
    let placeNote: LocalizedStringResource
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// - Parameters:
    ///   - bearingDegrees: the qiblah's bearing from north, 0 up to 360.
    ///   - direction: the nearest point of the compass, shown beside the bearing.
    ///   - distanceKm: the great-circle distance to the Kaʿbah, in kilometres.
    ///   - placeName: a display name for where the qiblah was worked out from. Never coordinates.
    ///   - placeNote: the line under the place, for example "approximate" or "your location". A resource, so it is
    ///     translated in the user's language.
    public init(
        bearingDegrees: Double, direction: CompassPoint, distanceKm: Double, placeName: String,
        placeNote: LocalizedStringResource
    ) {
        self.bearingDegrees = bearingDegrees
        self.direction = direction
        self.distanceKm = distanceKm
        self.placeName = placeName
        self.placeNote = placeNote
    }

    /// Three cells in a row at the default text size. From one step above it each cell gets the full width, so a
    /// distance such as "10,496 km" never has to split.
    static func isStacked(for size: DynamicTypeSize) -> Bool { size >= .xLarge }

    func bearingText(locale: Locale) -> String {
        let shown = QiblahFormat.degrees(
            QiblahFormat.bearing(bearingDegrees, fractionDigits: 1), fractionDigits: 1, locale: locale
        )
        return "\(shown) \(direction.abbreviation)"
    }

    func distanceText(locale: Locale) -> String { QiblahFormat.kilometres(distanceKm, locale: locale) }

    func placeNoteText(locale: Locale) -> String {
        var resource = placeNote
        resource.locale = locale
        return String(localized: resource)
    }

    /// One VoiceOver sentence per cell, in the order they are shown.
    func cellLabels(locale: Locale) -> [String] {
        let distance = distanceText(locale: locale)
        return [
            QiblahFormat.spokenBearing(bearingDegrees, direction: direction, locale: locale),
            String(localized: "Makkah, \(distance) away", bundle: .module, locale: locale),
            String(
                localized: "From \(placeName), \(placeNoteText(locale: locale))", bundle: .module, locale: locale
            ),
        ]
    }

    public var body: some View {
        if Self.isStacked(for: dynamicTypeSize) {
            column
        } else {
            // Three equal cells when they fit on one line each; otherwise (a long place name) the stack.
            ViewThatFits(in: .horizontal) {
                EqualColumns(spacing: UsoolSpace.scale[4]) { cells }
                column
            }
        }
    }

    private var column: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[4]) { cells }
    }

    @ViewBuilder private var cells: some View {
        let labels = cellLabels(locale: locale)
        cell(
            title: String(localized: "Qiblah", bundle: .module), value: bearingText(locale: locale),
            valueStyle: .bodyL, caption: String(localized: "from north", bundle: .module), label: labels[0]
        )
        cell(
            title: String(localized: "Makkah", bundle: .module), value: distanceText(locale: locale),
            valueStyle: .bodyL, caption: String(localized: "away", bundle: .module), label: labels[1]
        )
        cell(
            title: String(localized: "From", bundle: .module), value: placeName, valueStyle: .body,
            caption: placeNoteText(locale: locale), label: labels[2]
        )
    }

    private func cell(
        title: String, value: String, valueStyle: UsoolFont.Style, caption: String, label: String
    ) -> some View {
        let shape = RoundedRectangle(cornerRadius: UsoolRadius.l, style: .continuous)
        return VStack(alignment: .leading, spacing: UsoolSpace.scale[1]) {
            UsoolText(verbatim: title, style: .micro, color: UsoolColor.Gold.s700)
            UsoolText(verbatim: value, style: valueStyle, weight: .extrabold)
            UsoolText(verbatim: caption, style: .micro, weight: .regular, color: UsoolColor.Text.muted)
        }
        .padding(UsoolSpace.scale[6])
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(shape.fill(UsoolColor.Surface.card))
        .overlay(shape.strokeBorder(UsoolColor.Border.default, lineWidth: 1))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: label))
    }
}

/// Equal-width columns, like the prototype's `grid-template-columns: repeat(3, minmax(0, 1fr))`: each child gets the
/// same share of the width and all are as tall as the tallest. With no width offered it reports the widest child's
/// ideal width times the count, which is what `ViewThatFits` tests.
private struct EqualColumns: Layout {
    let spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard !subviews.isEmpty else { return .zero }
        let count = CGFloat(subviews.count)
        let gaps = spacing * (count - 1)
        guard let width = proposal.width else {
            let ideal = subviews.map { $0.sizeThatFits(.unspecified) }
            return CGSize(
                width: (ideal.map(\.width).max() ?? 0) * count + gaps, height: ideal.map(\.height).max() ?? 0
            )
        }
        let column = max((width - gaps) / count, 0)
        let height = subviews.map { $0.sizeThatFits(ProposedViewSize(width: column, height: nil)).height }.max() ?? 0
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard !subviews.isEmpty else { return }
        let count = CGFloat(subviews.count)
        let column = max((bounds.width - spacing * (count - 1)) / count, 0)
        for (index, subview) in subviews.enumerated() {
            subview.place(
                at: CGPoint(x: bounds.minX + CGFloat(index) * (column + spacing), y: bounds.minY),
                anchor: .topLeading, proposal: ProposedViewSize(width: column, height: bounds.height)
            )
        }
    }
}

#if DEBUG
#Preview("Toronto") {
    QiblahStats(
        bearingDegrees: PreviewSamples.qiblahBearing, direction: .northEast,
        distanceKm: PreviewSamples.qiblahDistanceKm, placeName: PreviewSamples.qiblahPlace,
        placeNote: PreviewSamples.qiblahPlaceNote
    )
    .padding(UsoolSpace.scale[10])
    .background(UsoolColor.Surface.canvas)
}

#Preview("Long place name") {
    QiblahStats(
        bearingDegrees: PreviewSamples.qiblahBearing, direction: .northEast,
        distanceKm: PreviewSamples.qiblahDistanceKm, placeName: PreviewSamples.qiblahLongPlace,
        placeNote: PreviewSamples.qiblahPlaceNote
    )
    .padding(UsoolSpace.scale[10])
    .background(UsoolColor.Surface.canvas)
}

#Preview("French Canadian") {
    QiblahStats(
        bearingDegrees: PreviewSamples.qiblahBearing, direction: .northEast,
        distanceKm: PreviewSamples.qiblahDistanceKm, placeName: PreviewSamples.qiblahPlace,
        placeNote: PreviewSamples.qiblahPlaceNote
    )
    .padding(UsoolSpace.scale[10])
    .background(UsoolColor.Surface.canvas)
    .environment(\.locale, Locale(identifier: "fr_CA"))
}

#Preview("AX5") {
    ScrollView {
        QiblahStats(
            bearingDegrees: PreviewSamples.qiblahBearing, direction: .northEast,
            distanceKm: PreviewSamples.qiblahDistanceKm, placeName: PreviewSamples.qiblahLongPlace,
            placeNote: PreviewSamples.qiblahPlaceNote
        )
        .padding(UsoolSpace.scale[10])
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility5)
}
#endif
