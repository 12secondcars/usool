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

/// The counter holds no count, so the page keeps one the way a screen would.
struct DhikrCounterCatalogPage: View {
    @State private var count = 3

    var body: some View {
        Card(.tintGold) {
            HStack(spacing: UsoolSpace.scale[7]) {
                VStack(alignment: .leading, spacing: UsoolSpace.scale[2]) {
                    UsoolText(verbatim: DhikrCounter.sampleKicker, style: .kicker, color: UsoolColor.Gold.s700)
                    UsoolText(verbatim: DhikrCounter.sampleLine, style: .bodyXS, weight: .semibold)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                DhikrCounter(count: count, onCount: { count = $0 })
            }
        }
        HStack(spacing: UsoolSpace.scale[8]) {
            DhikrCounter(count: 0, onCount: { _ in })
            DhikrCounter(count: 10, onCount: { _ in })
        }
    }
}

struct LessonCompleteToastCatalogPage: View {
    var body: some View {
        LessonCompleteToast()
        LessonCompleteToast(message: "Lesson complete. Well done, and may God accept it from you.")
    }
}
#endif
