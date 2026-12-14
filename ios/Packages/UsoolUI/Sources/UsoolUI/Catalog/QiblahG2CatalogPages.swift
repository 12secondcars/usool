#if DEBUG
import SwiftUI
import UsoolDesign

struct QiblahDialCatalogPage: View {
    var body: some View {
        QiblahDial(
            status: .off, roseDegrees: 0, bearingDegrees: PreviewSamples.qiblahBearing,
            statusText: PreviewSamples.qiblahStatusOff
        )
        QiblahDial(
            status: .turning, roseDegrees: -200, bearingDegrees: PreviewSamples.qiblahBearing, turnDegrees: -145.4,
            statusText: PreviewSamples.qiblahStatusLeft145
        )
        QiblahDial(
            status: .aligned, roseDegrees: -PreviewSamples.qiblahBearing, bearingDegrees: PreviewSamples.qiblahBearing,
            turnDegrees: 0, statusText: PreviewSamples.qiblahStatusAligned
        )
    }
}

struct QiblahStatsCatalogPage: View {
    var body: some View {
        QiblahStats(
            bearingDegrees: PreviewSamples.qiblahBearing, direction: .northEast,
            distanceKm: PreviewSamples.qiblahDistanceKm, placeName: PreviewSamples.qiblahPlace,
            placeNote: PreviewSamples.qiblahPlaceNote
        )
        QiblahStats(
            bearingDegrees: PreviewSamples.qiblahBearing, direction: .northEast,
            distanceKm: PreviewSamples.qiblahDistanceKm, placeName: PreviewSamples.qiblahLongPlace,
            placeNote: PreviewSamples.qiblahPlaceNote
        )
    }
}

/// Catalog state: the screen that owns the compass would open it; here a tap only has to be possible.
struct QiblahMiniCardCatalogPage: View {
    var body: some View {
        QiblahMiniCard(
            bearingDegrees: PreviewSamples.qiblahBearing, direction: .northEast,
            distanceKm: PreviewSamples.qiblahDistanceKm, onOpen: {}
        )
        QiblahMiniCard(
            bearingDegrees: PreviewSamples.qiblahBearing, direction: .northEast,
            distanceKm: PreviewSamples.qiblahDistanceKm, onOpen: {}
        )
        .frame(width: 170)
        QiblahMiniCard(
            bearingDegrees: PreviewSamples.qiblahBearing, direction: .northEast,
            distanceKm: PreviewSamples.qiblahDistanceKm, onOpen: {}
        )
        .disabled(true)
    }
}
#endif
