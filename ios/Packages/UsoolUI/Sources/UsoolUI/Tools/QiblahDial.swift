import SwiftUI
import UsoolDesign

/// The compass dial on the Qiblah screen: a rose that turns against the phone's heading so its N stays on north, a
/// Kaʿbah marker on the rose at the qiblah bearing, a green pointer at the top, and the instruction in words under it.
///
/// Everything is a value from the caller. The bearing, the heading smoothing and the turn are worked out in
/// `UsoolDomain` and the heading comes from `UsoolPlatform`; this view reads no sensor.
/// - `roseDegrees` is the angle to turn the rose by, an unwrapped, continuous angle (the negative of the heading,
///   kept on the short way round by the caller). The view applies it as given and animates between successive values,
///   so heading 350 to 10 turns the rose 20 degrees anticlockwise, never 340 clockwise. It must not be wrapped here.
///   Two rules for the caller, because the view cannot know them: the first heading after the compass was off goes the
///   short way from where the rose rests (it does not start from the angle the last session ended on), and going off
///   brings the rose to rest at the nearest multiple of 360 to where it is, so it does not spin back through every
///   turn it has made.
/// - Aligned is a ring, a tint and the words "You're facing the qiblah", so colour is never the only signal, and a
///   success haptic fires once when the state is entered.
/// - VoiceOver hears one element, "Compass. The qiblah is 54.6 degrees from north. Turn right 12°". Changes are
///   announced through `QiblahAnnouncementThrottle`: never more than one every 2 seconds, and only when the turn has
///   moved by 5 degrees or more, except that entering or leaving aligned skips the 5 degrees. A change that is due
///   but comes too soon is held and spoken when the 2 seconds are up, so the last state is always said. The one
///   exception to the 2 seconds: turning the compass off and on again starts fresh, and the first reading is spoken at
///   once. So a brief dropout of the heading must never be mapped to `.off` (a note for G3-12).
public struct QiblahDial: View {
    /// What the compass is doing.
    public enum Status: Equatable, Sendable {
        /// No heading yet: the compass is off, starting, or this phone has none. The rose rests and the bearing shows.
        case off
        /// A heading is coming in and the user is not facing the qiblah.
        case turning
        /// Within the alignment tolerance (the domain decides; ±5°).
        case aligned
    }

    let status: Status
    let roseDegrees: Double
    let bearingDegrees: Double
    let turnDegrees: Double
    let statusText: LocalizedStringResource
    private let now: () -> Date
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var throttle = QiblahAnnouncementThrottle()
    @State private var held: HeldAnnouncement?

    /// - Parameters:
    ///   - status: off, turning or aligned.
    ///   - roseDegrees: the unwrapped angle to turn the rose by (clockwise positive), already the short way round.
    ///   - bearingDegrees: the qiblah's bearing from north, 0 up to 360; places the Kaʿbah marker on the rose.
    ///   - turnDegrees: the signed turn to face the qiblah (positive is right), shown in the centre while turning and
    ///     used to decide when to announce. Ignored when the compass is off.
    ///   - statusText: the instruction as shown, for example "Turn right 12°" (the String Catalog key
    ///     `Qiblah.Instruction.catalogKey` in the domain), or the prompt when the compass is off. A resource, so it is
    ///     translated in the user's language and read in the environment's locale.
    ///   - now: the clock, so the announcement rule can be tested with fixed times.
    public init(
        status: Status, roseDegrees: Double, bearingDegrees: Double, turnDegrees: Double = 0,
        statusText: LocalizedStringResource, now: @escaping () -> Date = Date.init
    ) {
        self.status = status
        self.roseDegrees = roseDegrees
        self.bearingDegrees = bearingDegrees
        self.turnDegrees = turnDegrees
        self.statusText = statusText
        self.now = now
    }

    // MARK: Rules the tests pin

    /// The rose eases for the dial token, and with Reduce Motion on it moves without animation.
    static func animation(reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : .easeOut(duration: UsoolMotion.dial)
    }

    /// The success haptic is for arriving, not for staying.
    static func entersAligned(from old: Status, to new: Status) -> Bool { old != .aligned && new == .aligned }

    /// The dial is 300 pt, smaller when the width offered is, and never larger.
    static func diameter(forWidth width: CGFloat) -> CGFloat { min(max(width, 0), QiblahDialGeometry.base) }

    /// From the first accessibility size the readout does not fit between the letters at its full size, and it must not
    /// be capped, so it is shown under the dial, across the width, and the middle of the dial is left empty.
    static func readoutIsBelowDial(for size: DynamicTypeSize) -> Bool { size.isAccessibilitySize }

    var ringWidth: CGFloat {
        status == .aligned ? QiblahDialGeometry.alignedRingWidth : QiblahDialGeometry.ringWidth
    }

    static func pillFill(_ status: Status) -> Color {
        switch status {
        case .off: UsoolColor.track
        case .turning: UsoolColor.Brand.black
        // 007A00, not the prototype's 009000: white on 009000 is 4.2:1, under the 4.5:1 text needs (CLAUDE.md §4).
        case .aligned: UsoolColor.Green.s700
        }
    }

    static func pillTextColor(_ status: Status) -> Color {
        status == .off ? UsoolColor.Text.secondary : UsoolColor.Text.onDark
    }

    // MARK: Text

    /// The instruction as a string in `locale`.
    func statusString(locale: Locale) -> String {
        var resource = statusText
        resource.locale = locale
        return String(localized: resource)
    }

    /// "55°" while off (the bearing), the degrees still to turn while turning, "0°" once aligned.
    func centerValue(locale: Locale) -> String {
        switch status {
        case .off: QiblahFormat.degrees(QiblahFormat.bearing(bearingDegrees, fractionDigits: 0), locale: locale)
        case .turning: QiblahFormat.degrees(abs(turnDegrees).rounded(), locale: locale)
        case .aligned: QiblahFormat.degrees(0, locale: locale)
        }
    }

    var centerCaption: String {
        switch status {
        case .off: String(localized: "qiblah from north", bundle: .module)
        case .turning: String(localized: "to the qiblah", bundle: .module)
        case .aligned: String(localized: "on the qiblah", bundle: .module)
        }
    }

    /// The one VoiceOver sentence for the whole dial.
    func labelText(locale: Locale) -> String {
        let bearing = QiblahFormat.number(
            QiblahFormat.bearing(bearingDegrees, fractionDigits: 1), fractionDigits: 1, locale: locale
        )
        let state = status == .off
            ? String(localized: "Compass is off.", bundle: .module, locale: locale) : statusString(locale: locale)
        return String(
            localized: "Compass. The qiblah is \(bearing) degrees from north. \(state)", bundle: .module, locale: locale
        )
    }

    private struct Reading: Equatable {
        let status: Status
        let turnDegrees: Double
    }

    /// A change that was due but too soon to speak, and how long until it may be.
    private struct HeldAnnouncement: Equatable {
        let reading: Reading
        let delay: TimeInterval
    }

    private var reading: Reading { Reading(status: status, turnDegrees: turnDegrees) }

    private func announce(_ reading: Reading) {
        // The clock is read once for each reading.
        let decision = throttle.decide(status: reading.status, turnDegrees: reading.turnDegrees, at: now())
        switch decision {
        case .speak:
            held = nil
            AccessibilityNotification.Announcement(statusString(locale: locale)).post()
        case .hold(let delay):
            held = HeldAnnouncement(reading: reading, delay: delay)
        case .quiet:
            held = nil
        }
    }

    /// Waits out the rest of the 2 seconds and speaks the reading that was held. A newer reading replaces `held` (or
    /// clears it) and restarts this task, so what is spoken is always the latest.
    private func speakHeld() async {
        guard let held else { return }
        try? await Task.sleep(for: .seconds(held.delay))
        guard !Task.isCancelled else { return }
        announce(held.reading)
    }

    // MARK: Body

    public var body: some View {
        VStack(spacing: UsoolSpace.scale[9]) {
            // One element for the pointer, the dial and, from the first accessibility size, the readout under it:
            // its frame covers every word it speaks, so no visible text is left outside the accessibility tree.
            VStack(spacing: UsoolSpace.scale[9]) {
                VStack(spacing: UsoolSpace.scale[3]) {
                    QiblahPointer()
                        .fill(UsoolColor.Brand.green)
                        .frame(width: QiblahDialGeometry.pointerWidth, height: QiblahDialGeometry.pointerHeight)
                    dial
                }
                .padding(.top, UsoolSpace.scale[3])
                .padding(.bottom, UsoolSpace.scale[1])
                if Self.readoutIsBelowDial(for: dynamicTypeSize) {
                    QiblahDialReadout(value: centerValue(locale: locale), caption: centerCaption)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: labelText(locale: locale)))
            .accessibilityAddTraits([.isImage, .updatesFrequently])
            pill
        }
        .frame(maxWidth: .infinity)
        .sensoryFeedback(.success, trigger: status) { old, new in Self.entersAligned(from: old, to: new) }
        .onChange(of: reading) { _, new in announce(new) }
        .task(id: held) { await speakHeld() }
    }

    private var dial: some View {
        GeometryReader { proxy in
            let diameter = Self.diameter(forWidth: min(proxy.size.width, proxy.size.height))
            let scale = diameter / QiblahDialGeometry.base
            ZStack {
                Circle().fill(status == .aligned ? UsoolColor.Surface.greenTint : UsoolColor.Surface.card)
                Circle().strokeBorder(
                    status == .aligned ? UsoolColor.Brand.green : UsoolColor.Border.default, lineWidth: ringWidth
                )
                QiblahRose(bearingDegrees: bearingDegrees, scale: scale, rotationDegrees: roseDegrees)
                    .animation(Self.animation(reduceMotion: reduceMotion), value: roseDegrees)
                if !Self.readoutIsBelowDial(for: dynamicTypeSize) { centre(scale: scale) }
            }
            .frame(width: diameter, height: diameter)
            .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
        }
        .aspectRatio(1, contentMode: .fit)
        .frame(maxWidth: QiblahDialGeometry.base)
        .animation(Self.animation(reduceMotion: reduceMotion), value: status)
    }

    private func centre(scale: CGFloat) -> some View {
        QiblahDialReadout(value: centerValue(locale: locale), caption: centerCaption)
            .frame(maxWidth: QiblahDialGeometry.centreTextWidth * scale)
    }

    private var pill: some View {
        UsoolText(
            verbatim: statusString(locale: locale), style: .bodyL, weight: .extrabold,
            color: Self.pillTextColor(status), alignment: .center
        )
        .padding(.horizontal, UsoolSpace.scale[8])
        .padding(.vertical, UsoolSpace.scale[4])
        .frame(maxWidth: .infinity, minHeight: QiblahDialGeometry.pillMinHeight)
        .background(
            RoundedRectangle(cornerRadius: QiblahDialGeometry.pillMinHeight / 2, style: .continuous)
                .fill(Self.pillFill(status))
        )
        .animation(Self.animation(reduceMotion: reduceMotion), value: status)
        // The dial's own sentence already carries this text; reading it twice helps nobody.
        .accessibilityHidden(true)
    }
}

/// The degree readout and its caption in the middle of the dial. Readout text scales fully with the text size: only
/// what is drawn on the dial (the letters) stops growing.
struct QiblahDialReadout: View {
    let value: String
    let caption: String

    var body: some View {
        VStack(spacing: UsoolSpace.scale[1]) {
            UsoolText(verbatim: value, style: .display, color: UsoolColor.Text.primary, alignment: .center)
            UsoolText(
                verbatim: caption, style: .captionS, weight: .semibold, color: UsoolColor.Text.muted,
                alignment: .center
            )
        }
    }
}

#if DEBUG
private extension QiblahDial {
    static func sample(
        _ status: Status, rose: Double, turn: Double = 0, text: LocalizedStringResource
    ) -> QiblahDial {
        QiblahDial(
            status: status, roseDegrees: rose, bearingDegrees: PreviewSamples.qiblahBearing, turnDegrees: turn,
            statusText: text
        )
    }
}

private struct DialPreviewFrame<Content: View>: View {
    @ViewBuilder let content: Content
    var body: some View {
        ScrollView { content.padding(UsoolSpace.scale[10]) }.background(UsoolColor.Surface.canvas)
    }
}

#Preview("Compass off") {
    DialPreviewFrame { QiblahDial.sample(.off, rose: 0, text: PreviewSamples.qiblahStatusOff) }
}

#Preview("Turn right") {
    DialPreviewFrame { QiblahDial.sample(.turning, rose: 0, turn: 54.6, text: PreviewSamples.qiblahStatusRight55) }
}

#Preview("Turn left, rose at -200") {
    DialPreviewFrame {
        QiblahDial.sample(.turning, rose: -200, turn: -145.4, text: PreviewSamples.qiblahStatusLeft145)
    }
}

#Preview("Aligned") {
    DialPreviewFrame {
        QiblahDial.sample(.aligned, rose: -54.6, text: PreviewSamples.qiblahStatusAligned)
    }
}

#Preview("Narrow, 280 pt") {
    DialPreviewFrame {
        QiblahDial.sample(.turning, rose: -42.6, turn: 12, text: PreviewSamples.qiblahStatusRight12)
            .frame(width: 280)
    }
}

#Preview("AX5") {
    DialPreviewFrame {
        QiblahDial.sample(.turning, rose: -200, turn: -145.4, text: PreviewSamples.qiblahStatusLeft145)
    }
    .dynamicTypeSize(.accessibility5)
}
#endif
