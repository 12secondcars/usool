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
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.locale) private var locale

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

    /// "ʿAsr, Afternoon", or "Next prayer: ʿAsr, Afternoon" for the next one.
    static func headerLabel(name: String, englishName: String, isNext: Bool) -> String {
        let base = "\(name), \(englishName)"
        return isNext ? String(localized: "Next prayer: \(base)", bundle: .module) : base
    }

    private static var timeMinWidth: CGFloat { 72 }

    private var title: Text {
        var first = AttributedString(name)
        first.font = UsoolFont.font(.headline)
        first.foregroundColor = UsoolColor.Text.primary
        var second = AttributedString(" · \(englishName)")
        second.font = UsoolFont.font(.caption, weight: .semibold)
        second.foregroundColor = UsoolColor.Text.muted
        return Text(first + second)
    }

    private var names: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[1]) {
            title.fixedSize(horizontal: false, vertical: true)
            UsoolText(
                verbatim: UnitBlocks.line(units: units, firstTwoAloud: firstTwoAloud, locale: locale),
                style: .captionS, weight: .regular, color: UsoolColor.Text.muted
            )
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            Text(
                verbatim: Self.headerLabel(name: name, englishName: englishName, isNext: isNext) + ". "
                    + UnitBlocks.summary(units: units, firstTwoAloud: firstTwoAloud, locale: locale)
            )
        )
    }

    private var arabic: some View {
        ArabicText(arabicName, style: .s, color: UsoolColor.Green.s700)
            .fixedSize(horizontal: true, vertical: false)
    }

    private var timeText: some View {
        UsoolText(
            verbatim: time, style: .body, weight: .extrabold, color: UsoolColor.Text.primary, alignment: .trailing
        )
            .frame(minWidth: Self.timeMinWidth, alignment: .trailing)
    }

    public var body: some View {
        Card(variant) {
            if dynamicTypeSize.isAccessibilitySize {
                names
                HStack(alignment: .firstTextBaseline) {
                    timeText
                    Spacer(minLength: UsoolSpace.scale[6])
                    arabic
                }
            } else {
                HStack(alignment: .center, spacing: UsoolSpace.scale[6]) {
                    names
                    arabic
                    timeText
                }
            }
            UnitBlocks(units: units, firstTwoAloud: firstTwoAloud)
                .accessibilityHidden(true)
            UsoolText(verbatim: window, style: .micro, weight: .regular, color: UsoolColor.Text.secondary)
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
