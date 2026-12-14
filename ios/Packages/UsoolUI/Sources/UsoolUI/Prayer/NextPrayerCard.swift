import SwiftUI
import UsoolDesign

/// The black feature card on Today: "Next prayer", the prayer's name and time, its Arabic name, a description, the
/// five ticks and a call to action. All text is a value from the caller, so the card composes no ruling: the Hanafi
/// ʿAsr variant is just a different time and description passed in. Without a location the card has no times; it
/// explains why and offers "Use my location" and "Choose a city" through closures.
public struct NextPrayerCard: View {
    /// One of the day's five prayers, for its tick.
    public struct Prayer: Identifiable, Hashable, Sendable {
        public let id: String
        public let name: String
        public let time: String
        public let isDone: Bool
        /// The prayer's time has not begun, so its tick is disabled.
        public let isFuture: Bool

        public init(id: String, name: String, time: String, isDone: Bool, isFuture: Bool) {
            self.id = id
            self.name = name
            self.time = time
            self.isDone = isDone
            self.isFuture = isFuture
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
    private let onOpen: () -> Void
    private let onUse: () -> Void
    private let onCity: () -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// The card with times.
    /// - Parameters:
    ///   - kicker: "Next prayer".
    ///   - name: the next prayer's name; `time` its time (the Hanafi ʿAsr time for a Hanafi user).
    ///   - arabicName: from reviewed content.
    ///   - description: the line under the name, from the content (the card does not compose it).
    ///   - prayers: the day's five prayers, in order.
    ///   - ctaTitle: the button's title.
    ///   - onToggle: the prayer's `id` and the value its tick would take.
    ///   - onOpenWalkthrough: the call to action.
    public init(
        kicker: String, name: String, time: String, arabicName: String, description: String,
        prayers: [Prayer], ctaTitle: String,
        onToggle: @escaping (String, Bool) -> Void, onOpenWalkthrough: @escaping () -> Void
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
        self.onOpen = {}
        self.onUse = onUseLocation
        self.onCity = onChooseCity
    }

    var isNoLocation: Bool { noLocation != nil }

    /// The ticks as views, so a test can press each one.
    var tickViews: [PrayerTick] {
        prayers.map { prayer in
            PrayerTick(
                prayerName: prayer.name, isDone: prayer.isDone, isFuture: prayer.isFuture,
                onToggle: { onToggle(prayer.id, $0) }
            )
        }
    }

    func openWalkthrough() { onOpen() }
    func useLocation() { onUse() }
    func chooseCity() { onCity() }

    /// From the first accessibility size the five ticks become rows, so no name or time has to squeeze into a
    /// fifth of the width.
    static func isStacked(for size: DynamicTypeSize) -> Bool { size.isAccessibilitySize }

    // MARK: Pieces

    private var nameAndTime: Text {
        var first = AttributedString(name)
        first.font = UsoolFont.font(.display)
        first.foregroundColor = UsoolColor.Text.onDark
        var second = AttributedString(" · \(time)")
        second.font = UsoolFont.font(.titleM, weight: .medium)
        second.foregroundColor = UsoolColor.Text.onDarkMuted
        return Text(first + second)
    }

    private var header: some View {
        let layout = Self.isStacked(for: dynamicTypeSize)
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: UsoolSpace.scale[3]))
            : AnyLayout(HStackLayout(alignment: .top, spacing: UsoolSpace.scale[6]))
        return layout {
            VStack(alignment: .leading, spacing: UsoolSpace.scale[1]) {
                UsoolText(verbatim: kicker, style: .kicker, color: UsoolColor.Text.onDarkMuted)
                nameAndTime
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(verbatim: "\(name), \(time)"))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            ArabicText(arabicName, style: .l, color: UsoolColor.Brand.gold)
                .fixedSize(horizontal: true, vertical: false)
        }
    }

    private func column(_ tick: PrayerTick, _ prayer: Prayer) -> some View {
        VStack(spacing: UsoolSpace.scale[2]) {
            tick
            UsoolText(
                verbatim: prayer.name, style: .micro, color: UsoolColor.Text.onDark, alignment: .center
            )
            .accessibilityHidden(true)
            UsoolText(
                verbatim: prayer.time, style: .micro, weight: .regular, color: UsoolColor.Text.onDarkMuted,
                alignment: .center
            )
        }
        .frame(maxWidth: .infinity)
    }

    private func row(_ tick: PrayerTick, _ prayer: Prayer) -> some View {
        HStack(spacing: UsoolSpace.scale[6]) {
            tick
            UsoolText(verbatim: prayer.name, style: .micro, color: UsoolColor.Text.onDark)
                .accessibilityHidden(true)
            Spacer(minLength: UsoolSpace.scale[4])
            UsoolText(
                verbatim: prayer.time, style: .micro, weight: .regular, color: UsoolColor.Text.onDarkMuted,
                alignment: .trailing
            )
        }
    }

    private var ticks: some View {
        let views = tickViews
        return Group {
            if Self.isStacked(for: dynamicTypeSize) {
                VStack(spacing: UsoolSpace.scale[1]) {
                    ForEach(Array(prayers.enumerated()), id: \.element.id) { index, prayer in
                        row(views[index], prayer)
                    }
                }
            } else {
                HStack(alignment: .top, spacing: UsoolSpace.scale[4]) {
                    ForEach(Array(prayers.enumerated()), id: \.element.id) { index, prayer in
                        column(views[index], prayer)
                    }
                }
            }
        }
    }

    @ViewBuilder private var timesContent: some View {
        header
        UsoolText(verbatim: description, style: .caption, weight: .regular, color: UsoolColor.Text.onDarkMuted)
        ticks
        PrayerCardButton(title: ctaTitle, variant: .secondary, action: onOpen)
    }

    @ViewBuilder private func noLocationContent(_ text: NoLocation) -> some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[1]) {
            UsoolText(verbatim: kicker, style: .kicker, color: UsoolColor.Text.onDarkMuted)
            UsoolText(verbatim: text.title, style: .titleM, color: UsoolColor.Text.onDark)
        }
        UsoolText(verbatim: text.message, style: .caption, weight: .regular, color: UsoolColor.Text.onDarkMuted)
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
private func previewPrayers() -> [NextPrayerCard.Prayer] {
    (0..<5).map { index in
        NextPrayerCard.Prayer(
            id: PreviewSamples.prayerNames[index], name: PreviewSamples.prayerNames[index],
            time: PreviewSamples.prayerShortTimes[index], isDone: index < 2, isFuture: index > 2
        )
    }
}

private func previewCard(time: String, description: String) -> NextPrayerCard {
    NextPrayerCard(
        kicker: "Next prayer", name: PreviewSamples.prayerNames[2], time: time,
        arabicName: PreviewSamples.prayerArabic[2], description: description, prayers: previewPrayers(),
        ctaTitle: "Open the prayer walkthrough", onToggle: { _, _ in }, onOpenWalkthrough: {}
    )
}

private func previewNoLocation() -> NextPrayerCard {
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
    previewCard(time: PreviewSamples.prayerTimes[2], description: PreviewSamples.nextPrayerDescription)
        .padding(20).background(UsoolColor.Surface.canvas)
}

#Preview("Hanafi ʿAsr") {
    previewCard(time: PreviewSamples.hanafiAsrTime, description: PreviewSamples.nextPrayerDescriptionHanafi)
        .padding(20).background(UsoolColor.Surface.canvas)
}

#Preview("No location") {
    previewNoLocation().padding(20).background(UsoolColor.Surface.canvas)
}

#Preview("Standard, AX3") {
    ScrollView {
        previewCard(time: PreviewSamples.prayerTimes[2], description: PreviewSamples.nextPrayerDescription).padding(20)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility3)
}

#Preview("Standard, AX5") {
    ScrollView {
        previewCard(time: PreviewSamples.prayerTimes[2], description: PreviewSamples.nextPrayerDescription).padding(20)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility5)
}

#Preview("No location, AX5") {
    ScrollView { previewNoLocation().padding(20) }
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility5)
}
#endif
