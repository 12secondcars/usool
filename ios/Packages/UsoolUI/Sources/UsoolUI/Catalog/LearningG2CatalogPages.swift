#if DEBUG
import SwiftUI
import UsoolDesign

struct ContinueCardCatalogPage: View {
    var body: some View {
        ContinueCard.sample(progress: 0.27)
        ContinueCard.sample(essentialLabel: nil, progress: 0)
        ContinueCard.sample(essentialLabel: nil, progress: 1)
    }
}

struct DimensionCardCatalogPage: View {
    var body: some View {
        VStack(spacing: UsoolSpace.scale[5]) {
            ForEach(DimensionCard.samples, id: \.name) { item in
                DimensionCard(name: item.name, subLabel: item.sub, progress: item.progress, action: {})
            }
        }
        VStack(spacing: UsoolSpace.scale[5]) {
            DimensionCard(name: "Islam", subLabel: "Practice", progress: 0, action: {})
            DimensionCard(name: "Iman", subLabel: "Faith", progress: 1, action: {})
        }
    }
}
#endif
