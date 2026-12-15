#if DEBUG
import SwiftUI
import UsoolDesign

/// Catalog state: the screen would keep the selection; here a tap only has to be possible.
struct HeartStateCardCatalogPage: View {
    private func card(_ state: PreviewHeartState, isSelected: Bool) -> HeartStateCard {
        HeartStateCard(
            when: state.when, response: state.response, explanation: state.explanation, arabic: state.arabic,
            transliteration: state.transliteration, english: state.english, isSelected: isSelected, onSelect: {}
        )
    }

    var body: some View {
        card(PreviewSamples.firstState, isSelected: false)
        card(PreviewSamples.secondState, isSelected: true)
    }
}

struct ViceCardCatalogPage: View {
    private func row(_ vice: PreviewVice) -> ViceCard {
        ViceCard(
            name: vice.name, gloss: vice.gloss, description: vice.description, remedyHeading: vice.remedyHeading,
            remedy: vice.remedy
        )
    }

    var body: some View {
        BorderedList(inset: BorderedListInset.heart) {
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
        BorderedList(inset: BorderedListInset.heart) {
            row(PreviewSamples.firstVirtue)
            row(PreviewSamples.secondVirtue)
            row(PreviewSamples.longestNameVirtue)
        }
    }
}
#endif
