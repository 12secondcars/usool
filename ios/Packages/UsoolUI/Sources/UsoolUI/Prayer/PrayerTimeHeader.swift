import SwiftUI
import UsoolDesign

/// The top of a `PrayerTimeCard`: the name with its units line, the Arabic name and the time. Beside each other
/// while the text is small; stacked (names, then time and Arabic) from the first accessibility size, and the time and
/// the Arabic name stack too when they do not fit side by side.
///
/// The time is assumed to fit the line (a formatted time such as "12:06 PM" is a short, unbreakable word): it is
/// never wrapped or squeezed, and a time wider than the line would be clipped. `PrayerTimeCardTests` checks this for
/// the formatted times in use at AX5 on 375 pt.
struct PrayerTimeHeader: View {
    let name: String
    let englishName: String
    let arabicName: String
    let time: String
    let units: Int
    let firstTwoAloud: Bool
    let isNext: Bool
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.locale) private var locale

    /// "ʿAsr, Afternoon", or "Next prayer: ʿAsr, Afternoon" for the next one.
    static func label(name: String, englishName: String, isNext: Bool) -> String {
        let base = "\(name), \(englishName)"
        return isNext ? String(localized: "Next prayer: \(base)", bundle: .module) : base
    }

    static var timeMinWidth: CGFloat { 72 }

    private var title: some View {
        TwoStyleTitle(
            first: .init(text: name, style: .headline, weight: nil, color: UsoolColor.Text.primary),
            second: .init(
                text: " · \(englishName)", style: .caption, weight: .semibold, color: UsoolColor.Text.muted
            )
        )
    }

    var names: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[1]) {
            title
            UsoolText(
                verbatim: UnitBlocks.line(units: units, firstTwoAloud: firstTwoAloud, locale: locale),
                style: .captionS, weight: .regular, color: UsoolColor.Text.muted
            )
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            Text(
                verbatim: Self.label(name: name, englishName: englishName, isNext: isNext) + ". "
                    + UnitBlocks.summary(units: units, firstTwoAloud: firstTwoAloud, locale: locale)
            )
        )
    }

    /// The Arabic name, or nothing while there is no reviewed one (H-44): an empty name draws no Arabic run.
    @ViewBuilder var arabic: some View {
        if !arabicName.isEmpty {
            ArabicText(arabicName, style: .s, color: UsoolColor.Green.s700)
                .fixedSize(horizontal: true, vertical: false)
        }
    }

    var timeText: some View {
        UsoolText(
            verbatim: time, style: .body, weight: .extrabold, color: UsoolColor.Text.primary, alignment: .trailing
        )
            // A formatted time has a narrow no-break space before AM or PM: it cannot wrap, so it keeps the width it
            // needs and the Arabic name gives way (the row below stacks) rather than the time being squeezed.
            .fixedSize(horizontal: true, vertical: false)
            .frame(minWidth: Self.timeMinWidth, alignment: .trailing)
    }

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: CardMetrics.rowSpacing(compact: true)) {
                names
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline) {
                        timeText
                        Spacer(minLength: UsoolSpace.scale[6])
                        arabic
                    }
                    VStack(alignment: .leading, spacing: CardMetrics.rowSpacing(compact: true)) {
                        timeText
                        arabic
                    }
                }
            }
        } else {
            HStack(alignment: .center, spacing: UsoolSpace.scale[6]) {
                names
                arabic
                timeText
            }
        }
    }
}
