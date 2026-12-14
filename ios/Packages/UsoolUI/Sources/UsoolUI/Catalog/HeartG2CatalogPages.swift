#if DEBUG
import SwiftUI
import UsoolDesign

struct ViceCardCatalogPage: View {
    private func row(_ vice: PreviewVice) -> ViceCard {
        ViceCard(
            name: vice.name, gloss: vice.gloss, description: vice.description, remedyHeading: vice.remedyHeading,
            remedy: vice.remedy
        )
    }

    var body: some View {
        HeartEntryList {
            row(PreviewSamples.firstVice)
            row(PreviewSamples.secondVice)
            row(PreviewSamples.longestNameVice)
        }
    }
}

struct VirtueCardCatalogPage: View {
    private func row(_ virtue: PreviewVirtue) -> VirtueCard {
        VirtueCard(name: virtue.name, gloss: virtue.gloss, description: virtue.description)
    }

    var body: some View {
        HeartEntryList {
            row(PreviewSamples.firstVirtue)
            row(PreviewSamples.secondVirtue)
            row(PreviewSamples.longestNameVirtue)
        }
    }
}
#endif
