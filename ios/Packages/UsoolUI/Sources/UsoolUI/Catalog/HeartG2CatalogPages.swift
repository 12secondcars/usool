#if DEBUG
import SwiftUI
import UsoolDesign

/// Catalog state: the screen would keep the selection; here the page holds it in `@State`, so a tap on a header
/// selects that state (one at a time, as the check-in does) and the accessibility audit sees the selected trait move.
struct HeartStateCardCatalogPage: View {
    @State private var selected: Int? = 1

    private func card(_ index: Int, _ state: PreviewHeartState) -> HeartStateCard {
        HeartStateCard(
            when: state.when, response: state.response, explanation: state.explanation, arabic: state.arabic,
            transliteration: state.transliteration, english: state.english, isSelected: selected == index,
            onSelect: { selected = index }
        )
    }

    var body: some View {
        card(0, PreviewSamples.firstState)
        card(1, PreviewSamples.secondState)
    }
}

struct ViceCardCatalogPage: View {
    private func row(_ vice: PreviewVice) -> ViceCard {
        ViceCard(
            name: vice.name, gloss: vice.gloss, description: vice.description, remedy: vice.remedy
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
