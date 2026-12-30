import SwiftUI
import UsoolDesign

/// One prayer on the Prayer tab: name and English name, how many units and how they are recited, the Arabic name,
/// the time, the unit blocks and a line on when the prayer's window runs. The next prayer's card has a gold outline
/// and says so in its accessibility label. Everything is a value from the caller (the times come from the prayer-times
/// service, the window text from the content); this view computes nothing about prayer.
public struct PrayerTimeCard: View {
    let name: String
    let englishName: String
    let arabicName: String
    let time: String
    let window: String
    let units: Int
    let firstTwoAloud: Bool
    let isNext: Bool

    /// - Parameters:
    ///   - name: the prayer as shown, for example "ʿAsr".
    ///   - englishName: for example "Afternoon".
    ///   - arabicName: the Arabic name, from reviewed content.
    ///   - time: the time, already formatted for the user's region.
    ///   - window: the text on when the prayer's window runs, from the content.
    ///   - units: how many prayer-units.
    ///   - firstTwoAloud: the first two units are recited aloud (false: all silent).
    ///   - isNext: this is the next prayer.
    public init(
        name: String, englishName: String, arabicName: String, time: String, window: String,
        units: Int, firstTwoAloud: Bool, isNext: Bool = false
    ) {
        self.name = name
        self.englishName = englishName
        self.arabicName = arabicName
        self.time = time
        self.window = window
        self.units = units
        self.firstTwoAloud = firstTwoAloud
        self.isNext = isNext
    }

    var variant: CardVariant { isNext ? .outlinedGold : .standard }

    static func headerLabel(name: String, englishName: String, isNext: Bool) -> String {
        PrayerTimeHeader.label(name: name, englishName: englishName, isNext: isNext)
    }

    public var body: some View {
        Card(variant, compact: true) {
            PrayerTimeHeader(
                name: name, englishName: englishName, arabicName: arabicName, time: time, units: units,
                firstTwoAloud: firstTwoAloud, isNext: isNext
            )
            UnitBlocks(units: units, firstTwoAloud: firstTwoAloud)
                .accessibilityHidden(true)
            UsoolText(
                verbatim: window, style: .micro, weight: .regular, color: UsoolColor.Text.secondary,
                lineHeight: .declared
            )
        }
    }
}

#if DEBUG
private extension PrayerTimeCard {
    init(sample index: Int, isNext: Bool = false) {
        self.init(
            name: PreviewSamples.prayerNames[index], englishName: PreviewSamples.prayerEnglish[index],
            arabicName: PreviewSamples.prayerArabic[index], time: PreviewSamples.prayerTimes[index],
            window: PreviewSamples.prayerWindows[index], units: PreviewSamples.prayerUnits[index],
            firstTwoAloud: PreviewSamples.prayerAloud[index], isNext: isNext
        )
    }
}

#Preview("Standard, silent (Zuhr)") {
    PrayerTimeCard(sample: 1).padding(20).background(UsoolColor.Surface.canvas)
}

#Preview("Standard, aloud (Fajr)") {
    PrayerTimeCard(sample: 0).padding(20).background(UsoolColor.Surface.canvas)
}

#Preview("Next, outlined gold") {
    PrayerTimeCard(sample: 2, isNext: true).padding(20).background(UsoolColor.Surface.canvas)
}

#Preview("Five prayers") {
    VStack(spacing: UsoolSpace.scale[4]) {
        ForEach(0..<5, id: \.self) { PrayerTimeCard(sample: $0, isNext: $0 == 2) }
    }
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Next, AX3") {
    ScrollView { PrayerTimeCard(sample: 2, isNext: true).padding(20) }
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility3)
}

#Preview("Next, AX5") {
    ScrollView { PrayerTimeCard(sample: 3, isNext: true).padding(20) }
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility5)
}
#endif
