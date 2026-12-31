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
        QiblahStatsLayout(
            spacing: UsoolSpace.scale[4], cellInset: Self.cellInset, alwaysStacked: Self.isStacked(for: dynamicTypeSize)
        ) { cells }
    }

    @ViewBuilder private var cells: some View {
        let labels = cellLabels(locale: locale)
        cell(
            title: String(localized: "Qiblah", bundle: .module), value: bearingText(locale: locale),
            valueText: ValueText(style: .bodyL), caption: String(localized: "from north", bundle: .module),
            label: labels[0]
        )
        cell(
            title: String(localized: "Makkah", bundle: .module), value: distanceText(locale: locale),
            valueText: ValueText(style: .bodyL), caption: String(localized: "away", bundle: .module),
            label: labels[1]
        )
        cell(
            title: String(localized: "From", bundle: .module), value: placeName,
            // The frame declares a line height for the place (Qibla.dc.html:73), and not for the numbers.
            valueText: ValueText(style: .body, lineHeight: .declared),
            caption: placeNoteText(locale: locale), label: labels[2]
        )
    }

    private static var cellInset: CGFloat { UsoolSpace.scale[6] }

    /// The style a cell's value is set in, and whether the frame declares a line height for it.
    private struct ValueText {
        let style: UsoolFont.Style
        var lineHeight: UsoolText.LineHeight = .natural
    }

    /// A cell and its hidden probe, which the layout measures to find the widest word in the cell.
    private func cell(
        title: String, value: String, valueText: ValueText, caption: String, label: String
    ) -> some View {
        Group {
            card(title: title, value: value, valueText: valueText, caption: caption, label: label)
            probe(title: title, value: value, valueStyle: valueText.style, caption: caption)
        }
    }

    private func probe(title: String, value: String, valueStyle: UsoolFont.Style, caption: String) -> some View {
        func words(_ text: String) -> [String] { text.split(separator: " ").map(String.init) }
        return VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(words(title).enumerated()), id: \.offset) { _, word in
                UsoolText(verbatim: word, style: .micro)
            }
            ForEach(Array(words(value).enumerated()), id: \.offset) { _, word in
                UsoolText(verbatim: word, style: valueStyle, weight: .extrabold)
            }
            ForEach(Array(words(caption).enumerated()), id: \.offset) { _, word in
                UsoolText(verbatim: word, style: .micro, weight: .regular)
            }
        }
        .fixedSize()
        .hidden()
        .accessibilityHidden(true)
        .layoutValue(key: QiblahStatsProbeKey.self, value: true)
    }

    private func card(
        title: String, value: String, valueText: ValueText, caption: String, label: String
    ) -> some View {
        let shape = RoundedRectangle(cornerRadius: UsoolRadius.l, style: .continuous)
        return VStack(alignment: .leading, spacing: UsoolSpace.scale[1]) {
            UsoolText(verbatim: title, style: .micro, color: UsoolColor.Gold.s700)
            UsoolText(verbatim: value, style: valueText.style, weight: .extrabold, lineHeight: valueText.lineHeight)
            UsoolText(verbatim: caption, style: .micro, weight: .regular, color: UsoolColor.Text.muted)
        }
        .padding(Self.cellInset)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(shape.fill(UsoolColor.Surface.card))
        .overlay(shape.strokeBorder(UsoolColor.Border.default, lineWidth: 1))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: label))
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
        distanceKm: PreviewSamples.qiblahDistanceKm, placeName: PreviewSamples.qiblahLongWord,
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
            distanceKm: PreviewSamples.qiblahDistanceKm, placeName: PreviewSamples.qiblahLongWord,
            placeNote: PreviewSamples.qiblahPlaceNote
        )
        .padding(UsoolSpace.scale[10])
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility5)
}
#endif
