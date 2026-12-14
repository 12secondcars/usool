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
#endif
