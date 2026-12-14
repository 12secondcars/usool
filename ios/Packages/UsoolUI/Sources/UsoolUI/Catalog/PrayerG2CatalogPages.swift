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
            UnitBlocks(units: 2, firstTwoAloud: true)
            UnitBlocks(units: 4, firstTwoAloud: false)
            UnitBlocks(units: 3, firstTwoAloud: true)
            UnitBlocks(units: 4, firstTwoAloud: true)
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
                firstTwoAloud: PreviewSamples.prayerAloud[index], isNext: index == 2
            )
        }
    }
}

/// Catalog state: the ticks toggle by themselves, standing in for the screen that owns the values.
private struct NextPrayerDemo: View {
    let time: String
    let description: String
    @State private var done: Set<String> = [PreviewSamples.prayerNames[0], PreviewSamples.prayerNames[1]]

    private var prayers: [NextPrayerCard.Prayer] {
        (0..<5).map { index in
            let name = PreviewSamples.prayerNames[index]
            return NextPrayerCard.Prayer(
                id: name, name: name, time: PreviewSamples.prayerShortTimes[index],
                isDone: done.contains(name), isFuture: index > 2
            )
        }
    }

    var body: some View {
        NextPrayerCard(
            kicker: "Next prayer", name: PreviewSamples.prayerNames[2], time: time,
            arabicName: PreviewSamples.prayerArabic[2], description: description, prayers: prayers,
            ctaTitle: "Open the prayer walkthrough",
            onToggle: { id, value in
                if value { done.insert(id) } else { done.remove(id) }
            },
            onOpenWalkthrough: {}
        )
    }
}

struct NextPrayerCardCatalogPage: View {
    var body: some View {
        NextPrayerDemo(time: PreviewSamples.prayerTimes[2], description: PreviewSamples.nextPrayerDescription)
        NextPrayerDemo(time: PreviewSamples.hanafiAsrTime, description: PreviewSamples.nextPrayerDescriptionHanafi)
        NextPrayerCard(
            kicker: "Next prayer",
            noLocation: .init(
                title: PreviewSamples.noLocationTitle, message: PreviewSamples.noLocationBody,
                primaryTitle: PreviewSamples.noLocationUseLocation,
                secondaryTitle: PreviewSamples.noLocationChooseCity
            ),
            onUseLocation: {}, onChooseCity: {}
        )
    }
}
#endif
