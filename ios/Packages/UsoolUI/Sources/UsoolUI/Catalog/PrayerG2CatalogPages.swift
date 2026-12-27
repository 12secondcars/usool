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

/// Catalog state: a tick that toggles by itself, standing in for the screen that owns the value. A not-started tick
/// shows the sentence the screen would show as a toast.
private struct TickDemo: View {
    let index: Int
    @State private var state: PrayerTickState
    @State private var toast: String?

    init(index: Int, state: PrayerTickState) {
        self.index = index
        _state = State(initialValue: state)
    }

    var body: some View {
        VStack(spacing: UsoolSpace.scale[3]) {
            PrayerTick(
                state: state, spokenText: PreviewSamples.prayerSpoken(state, index),
                onToggle: { state = $0 ? .done : .todo },
                onNotStartedTap: { toast = PreviewSamples.prayerSpokenNotStarted[index] }
            )
            if let toast {
                UsoolText(verbatim: toast, style: .micro, color: UsoolColor.Text.onDarkMuted)
            }
        }
    }
}

struct PrayerTickCatalogPage: View {
    var body: some View {
        OnBlack {
            HStack(alignment: .top, spacing: UsoolSpace.scale[10]) {
                TickDemo(index: 0, state: .done)
                TickDemo(index: 1, state: .todo)
                TickDemo(index: 2, state: .notStarted)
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
    let hanafi: Bool
    @State private var done: Set<String> = [PreviewSamples.prayerNames[0], PreviewSamples.prayerNames[1]]
    @State private var toast: String?

    private var prayers: [NextPrayerCard.Prayer] {
        (0..<5).map { index in
            let name = PreviewSamples.prayerNames[index]
            let state: PrayerTickState = done.contains(name) ? .done : (index <= 2 ? .todo : .notStarted)
            return NextPrayerCard.Prayer(
                id: name, name: name, time: PreviewSamples.prayerPrintedTime(index, hanafi: hanafi), state: state,
                spokenText: PreviewSamples.prayerSpoken(state, index, hanafi: hanafi)
            )
        }
    }

    var body: some View {
        NextPrayerCard(
            kicker: "Next prayer", name: PreviewSamples.prayerNames[2],
            time: hanafi ? PreviewSamples.hanafiAsrTime : PreviewSamples.prayerTimes[2],
            arabicName: PreviewSamples.prayerArabic[2],
            description: hanafi ? PreviewSamples.nextPrayerDescriptionHanafi : PreviewSamples.nextPrayerDescription,
            prayers: prayers, ctaTitle: "Open the prayer walkthrough",
            onToggle: { id, value in
                if value { done.insert(id) } else { done.remove(id) }
            },
            onNotStartedTap: { id in
                toast = PreviewSamples.prayerNames.firstIndex(of: id).map { PreviewSamples.prayerSpokenNotStarted[$0] }
            },
            onOpenWalkthrough: {}
        )
        if let toast {
            UsoolText(verbatim: toast, style: .caption, color: UsoolColor.Text.secondary)
        }
    }
}

struct NextPrayerCardCatalogPage: View {
    var body: some View {
        NextPrayerDemo(hanafi: false)
        NextPrayerDemo(hanafi: true)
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

struct FastingCardCatalogPage: View {
    var body: some View {
        FastingCard(
            title: PreviewSamples.fastingTitle,
            suhurEnds: .init(
                label: PreviewSamples.fastingSuhurLabel, value: PreviewSamples.fastingSuhur,
                spokenValue: PreviewSamples.fastingSuhurSpoken
            ),
            iftar: .init(
                label: PreviewSamples.fastingIftarLabel, value: PreviewSamples.fastingIftar,
                spokenValue: PreviewSamples.fastingIftarSpoken
            ),
            length: .init(
                label: PreviewSamples.fastingLengthLabel, value: PreviewSamples.fastingLength,
                spokenValue: PreviewSamples.fastingLengthSpoken
            ),
            note: PreviewSamples.fastingNote
        )
    }
}

struct AvoidTimesListCatalogPage: View {
    private func list(count: Int) -> AvoidTimesList {
        AvoidTimesList(
            title: PreviewSamples.avoidTitle,
            items: (0..<count).map {
                .init(
                    label: PreviewSamples.avoidLabels[$0 % 3], span: PreviewSamples.avoidSpans[$0 % 3],
                    spokenSpan: PreviewSamples.avoidSpokenSpans[$0 % 3]
                )
            }
        )
    }

    var body: some View {
        list(count: 3)
        list(count: 1)
        list(count: 4)
    }
}
#endif
