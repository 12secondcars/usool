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

/// The counter holds no count, so the page keeps one the way a screen would. The wrap after 10 below is the page
/// standing in for the domain function the screen will use; it is not part of the counter.
struct DhikrCounterCatalogPage: View {
    @State private var count = 3

    var body: some View {
        DailyRemembranceCardSample {
            DhikrCounter(
                count: count, accessibilityLabel: DhikrCounter.sampleLabel,
                action: { count = count >= 10 ? 0 : count + 1 }
            )
        }
        HStack(spacing: UsoolSpace.scale[8]) {
            DhikrCounter(count: 0, accessibilityLabel: DhikrCounter.sampleLabel, action: {})
            DhikrCounter(count: 10, accessibilityLabel: DhikrCounter.sampleLabel, action: {})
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
