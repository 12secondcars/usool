import SwiftUI
import UsoolDesign

/// The black feature card on Today: "Next prayer", the prayer's name and time, its Arabic name, a description, the
/// five ticks and a call to action. All text is a value from the caller, so the card composes no ruling: the Hanafi
/// ʿAsr variant is just a different time and description passed in (the content has the Hanafi description,
/// `today.prayerDesc.asrHanafi`). Without a location the card has no times; it explains why and offers "Use my
/// location" and "Choose a city" through closures.
///
/// VoiceOver has five stops, one element per prayer. Each covers the tick, the name and the time printed under it, and
/// says one sentence (the prayer, its time and its state); its activation point is on the 44 pt tick.
public struct NextPrayerCard: View {
    /// One of the day's five prayers, for its tick.
    public struct Prayer: Identifiable, Hashable, Sendable {
        public let id: String
        public let name: String
        public let time: String
        public let state: PrayerTickState
        /// The whole sentence VoiceOver says for this prayer's tick in this state, from the String Catalog
        /// (`today.markedA11y`, `today.unmarkedA11y` or `today.notStartedToast`), for example
        /// "Fajr, 6:04 AM, prayed".
        public let spokenText: String

        public init(id: String, name: String, time: String, state: PrayerTickState, spokenText: String) {
            self.id = id
            self.name = name
            self.time = time
            self.state = state
            self.spokenText = spokenText
        }
    }

    /// The words of the no-location state.
    public struct NoLocation: Hashable, Sendable {
        public let title: String
        public let message: String
        public let primaryTitle: String
        public let secondaryTitle: String

        public init(title: String, message: String, primaryTitle: String, secondaryTitle: String) {
            self.title = title
            self.message = message
            self.primaryTitle = primaryTitle
            self.secondaryTitle = secondaryTitle
        }
    }

    let kicker: String
    let name: String
    let time: String
    let arabicName: String
    let description: String
    let prayers: [Prayer]
    let ctaTitle: String
    let noLocation: NoLocation?
    private let onToggle: (String, Bool) -> Void
    private let onNotStartedTap: (String) -> Void
    private let onOpen: () -> Void
    private let onUse: () -> Void
    private let onCity: () -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// The card with times.
    /// - Parameters:
    ///   - kicker: "Next prayer".
    ///   - name: the next prayer's name; `time` its time (the Hanafi ʿAsr time for a Hanafi user).
    ///   - arabicName: from reviewed content; empty draws no Arabic line.
    ///   - description: the line under the name, from the content (the card does not compose it).
    ///   - prayers: the day's five prayers, in order.
    ///   - ctaTitle: the button's title.
    ///   - onToggle: the prayer's `id` and the value its tick would take.
    ///   - onNotStartedTap: the `id` of a prayer whose time has not begun and whose tick was tapped; the screen shows
    ///     "{prayer} starts at {time}."
    ///   - onOpenWalkthrough: the call to action.
    public init(
        kicker: String, name: String, time: String, arabicName: String, description: String,
        prayers: [Prayer], ctaTitle: String,
        onToggle: @escaping (String, Bool) -> Void, onNotStartedTap: @escaping (String) -> Void,
        onOpenWalkthrough: @escaping () -> Void
    ) {
        self.kicker = kicker
        self.name = name
        self.time = time
        self.arabicName = arabicName
        self.description = description
        self.prayers = prayers
        self.ctaTitle = ctaTitle
        self.noLocation = nil
        self.onToggle = onToggle
        self.onNotStartedTap = onNotStartedTap
        self.onOpen = onOpenWalkthrough
        self.onUse = {}
        self.onCity = {}
    }

    /// The card without a location: no times, an explanation and two actions.
    public init(
        kicker: String, noLocation: NoLocation, onUseLocation: @escaping () -> Void,
        onChooseCity: @escaping () -> Void
    ) {
        self.kicker = kicker
        self.name = noLocation.title
        self.time = ""
        self.arabicName = ""
        self.description = noLocation.message
        self.prayers = []
        self.ctaTitle = noLocation.primaryTitle
        self.noLocation = noLocation
        self.onToggle = { _, _ in }
        self.onNotStartedTap = { _ in }
        self.onOpen = {}
        self.onUse = onUseLocation
        self.onCity = onChooseCity
    }

    var isNoLocation: Bool { noLocation != nil }

    /// The ticks as views, so a test can press each one.
    var tickViews: [PrayerTick] {
        prayers.map { prayer in
            PrayerTick(
                state: prayer.state, spokenText: prayer.spokenText,
                onToggle: { onToggle(prayer.id, $0) }, onNotStartedTap: { onNotStartedTap(prayer.id) }
            )
        }
    }

    func openWalkthrough() { onOpen() }
    func useLocation() { onUse() }
    func chooseCity() { onCity() }

    /// From the first accessibility size the five ticks become rows, so no name or time has to squeeze into a
    /// fifth of the width.
    static func isStacked(for size: DynamicTypeSize) -> Bool { size.isAccessibilitySize }

    /// Between the rows when the ticks stack: the targets are 44 pt, and 03 §9 asks for 8 pt between targets.
    static var stackedRowSpacing: CGFloat { PrayerTickList.rowSpacing }

    // MARK: Pieces

    private var nameAndTime: some View {
        TwoStyleTitle(
            first: .init(text: name, style: .display, weight: nil, color: UsoolColor.Text.onDark),
            second: .init(text: " · \(time)", style: .titleM, weight: .medium, color: UsoolColor.Text.onDarkMuted)
        )
    }

    private var header: some View {
        let layout = Self.isStacked(for: dynamicTypeSize)
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: UsoolSpace.scale[3]))
            : AnyLayout(HStackLayout(alignment: .top, spacing: UsoolSpace.scale[6]))
        return layout {
            VStack(alignment: .leading, spacing: UsoolSpace.scale[1]) {
                UsoolText(verbatim: kicker, style: .kicker, color: UsoolColor.Text.onDarkMuted)
                nameAndTime
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(verbatim: "\(name), \(time)"))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if !arabicName.isEmpty {
                ArabicText(arabicName, style: .l, color: UsoolColor.Brand.gold)
                    .fixedSize(horizontal: true, vertical: false)
            }
        }
    }

    private var ticks: some View {
        PrayerTickList(ticks: tickViews, prayers: prayers, isStacked: Self.isStacked(for: dynamicTypeSize))
    }

    @ViewBuilder private var timesContent: some View {
        header
        UsoolText(
            verbatim: description, style: .caption, weight: .regular, color: UsoolColor.Text.onDarkMuted,
            lineHeight: .declared
        )
        ticks
        PrayerCardButton(title: ctaTitle, variant: .secondary, action: onOpen)
    }

    @ViewBuilder private func noLocationContent(_ text: NoLocation) -> some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[1]) {
            UsoolText(verbatim: kicker, style: .kicker, color: UsoolColor.Text.onDarkMuted)
            UsoolText(verbatim: text.title, style: .titleM, color: UsoolColor.Text.onDark)
        }
        UsoolText(
            verbatim: text.message, style: .caption, weight: .regular, color: UsoolColor.Text.onDarkMuted,
            lineHeight: .declared
        )
        PrayerCardButton(title: text.primaryTitle, variant: .onDark, action: onUse)
        PrayerCardLink(title: text.secondaryTitle, action: onCity)
    }

    public var body: some View {
        Card(.feature) {
            if let noLocation {
                noLocationContent(noLocation)
            } else {
                timesContent
            }
        }
    }
}

/// A full-width pill inside the black card, built on the shared button chrome.
private struct PrayerCardButton: View {
    let title: String
    let variant: UsoolButton.Variant
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            UsoolText(
                verbatim: title, style: variant.textStyle, weight: .bold, color: variant.foreground,
                alignment: .center
            )
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(PrayerCardButtonStyle(variant: variant))
    }
}

private struct PrayerCardButtonStyle: ButtonStyle {
    let variant: UsoolButton.Variant
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        UsoolButtonChrome(variant: variant, isPressed: configuration.isPressed, isEnabled: isEnabled) {
            configuration.label
        }
    }
}

/// A text link on black (the second action when there is no location): 44 pt tall, white text.
private struct PrayerCardLink: View {
    let title: String
    let action: () -> Void

    private static var minHeight: CGFloat { 44 }

    var body: some View {
        Button(action: action) {
            UsoolText(verbatim: title, style: .bodyS, weight: .bold, color: UsoolColor.Text.onDark, alignment: .center)
                .frame(maxWidth: .infinity, minHeight: Self.minHeight)
                .contentShape(Rectangle())
                .usoolFocusRing(Capsule())
        }
        .buttonStyle(PressOpacityButtonStyle())
    }
}

#if DEBUG
@MainActor private func previewCard(hanafi: Bool = false) -> NextPrayerCard {
    NextPrayerCard(
        kicker: "Next prayer", name: PreviewSamples.prayerNames[2],
        time: hanafi ? PreviewSamples.hanafiAsrTime : PreviewSamples.prayerTimes[2],
        arabicName: PreviewSamples.prayerArabic[2],
        description: hanafi ? PreviewSamples.nextPrayerDescriptionHanafi : PreviewSamples.nextPrayerDescription,
        prayers: PreviewSamples.nextCardPrayers(hanafi: hanafi), ctaTitle: "Open the prayer walkthrough",
        onToggle: { _, _ in }, onNotStartedTap: { _ in }, onOpenWalkthrough: {}
    )
}

@MainActor private func previewNoLocation() -> NextPrayerCard {
    NextPrayerCard(
        kicker: "Next prayer",
        noLocation: .init(
            title: PreviewSamples.noLocationTitle, message: PreviewSamples.noLocationBody,
            primaryTitle: PreviewSamples.noLocationUseLocation, secondaryTitle: PreviewSamples.noLocationChooseCity
        ),
        onUseLocation: {}, onChooseCity: {}
    )
}

#Preview("Standard") {
    previewCard().padding(20).background(UsoolColor.Surface.canvas)
}

#Preview("Hanafi ʿAsr") {
    previewCard(hanafi: true).padding(20).background(UsoolColor.Surface.canvas)
}

#Preview("No location") {
    previewNoLocation().padding(20).background(UsoolColor.Surface.canvas)
}

#Preview("Standard, AX3") {
    ScrollView { previewCard().padding(20) }
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility3)
}

#Preview("Standard, AX5") {
    ScrollView { previewCard().padding(20) }
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility5)
}

#Preview("No location, AX5") {
    ScrollView { previewNoLocation().padding(20) }
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility5)
}
#endif
