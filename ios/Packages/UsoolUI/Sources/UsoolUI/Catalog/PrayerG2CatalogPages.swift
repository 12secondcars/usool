#if DEBUG
import SwiftUI
import UsoolDesign

/// A black panel so the ticks are seen on the surface they are built for (the next-prayer card).
private struct OnBlack<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        content
            .padding(UsoolSpace.scale[9])
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: UsoolRadius.xxl, style: .continuous).fill(UsoolColor.Brand.black)
            )
    }
}

/// Catalog state: a tick that toggles by itself, standing in for the screen that owns the value.
private struct TickDemo: View {
    let name: String
    @State private var isDone: Bool

    init(name: String, isDone: Bool) {
        self.name = name
        _isDone = State(initialValue: isDone)
    }

    var body: some View {
        PrayerTick(prayerName: name, isDone: isDone, onToggle: { isDone = $0 })
    }
}

struct PrayerTickCatalogPage: View {
    var body: some View {
        OnBlack {
            HStack(spacing: UsoolSpace.scale[10]) {
                TickDemo(name: PreviewSamples.prayerNames[0], isDone: true)
                TickDemo(name: PreviewSamples.prayerNames[1], isDone: false)
                PrayerTick(prayerName: PreviewSamples.prayerNames[2], isDone: false, isFuture: true, onToggle: { _ in })
            }
        }
    }
}

struct UnitBlocksCatalogPage: View {
    var body: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[6]) {
            UnitBlocks(units: 2, aloudCount: 2)
            UnitBlocks(units: 4, aloudCount: 0)
            UnitBlocks(units: 3, aloudCount: 2)
            UnitBlocks(units: 4, aloudCount: 2)
        }
        UnitBlocksLegend()
    }
}

struct PrayerTimeCardCatalogPage: View {
    var body: some View {
        ForEach(0..<5, id: \.self) { index in
            PrayerTimeCard(
                name: PreviewSamples.prayerNames[index], englishName: PreviewSamples.prayerEnglish[index],
                arabicName: PreviewSamples.prayerArabic[index], time: PreviewSamples.prayerTimes[index],
                window: PreviewSamples.prayerWindows[index], units: PreviewSamples.prayerUnits[index],
                aloudCount: PreviewSamples.prayerAloud[index] ? 2 : 0, isNext: index == 2
            )
        }
    }
}
#endif
