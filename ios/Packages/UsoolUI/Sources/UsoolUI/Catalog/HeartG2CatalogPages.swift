#if DEBUG
import SwiftUI
import UsoolDesign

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
