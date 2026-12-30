import SwiftUI
import UsoolDesign

/// The round counter on Today's "Daily remembrance" card: a button of at least 56 pt showing "n/10". It owns no
/// count and no counting rule. The caller passes in the number to show (the repository keeps a running total and a
/// domain function maps it to 0 to 10, a separate task) and `action` runs on every tap. Resetting at local midnight
/// is the screen's job (docs/01). The `.increase` haptic (03 §6) follows taps only: a count that changes by itself
/// (a saved count loading, the midnight reset, "Reset progress") makes no vibration (QA §4.4).
///
/// The caller passes the accessibility label (approved words, docs/09 §7.4). The counter speaks that label and its
/// own value, "3 of 10", so the screen must not also apply `today.dhikrA11y`, which would read the count twice.
public struct DhikrCounter: View {
    static var limit: Int { 10 }
    static var baseDiameter: CGFloat { 56 }
    static var ringWidth: CGFloat { 2 }
    static var ringColor: Color { UsoolColor.Brand.gold }
    static var fillColor: Color { UsoolColor.Surface.card }
    static var textColor: Color { UsoolColor.Gold.s700 }
    static var feedback: SensoryFeedback { .increase }
    static var traits: AccessibilityTraits { .isButton }

    private let count: Int
    private let label: String
    private let action: () -> Void
    /// How many times the user has tapped. The haptic's trigger; it records taps, not a count.
    @State private var taps = 0
    @Environment(\.locale) private var locale

    /// - Parameters:
    ///   - count: the number to show, 0 to 10 (anything else is clamped for display).
    ///   - accessibilityLabel: what VoiceOver says first, from the approved copy.
    ///   - action: runs on every tap.
    public init(count: Int, accessibilityLabel: String, action: @escaping () -> Void) {
        self.count = count
        self.label = accessibilityLabel
        self.action = action
    }

    static func clamped(_ count: Int) -> Int { min(max(count, 0), limit) }

    static func displayText(count: Int) -> String { "\(clamped(count))/\(limit)" }

    /// The tap path: records the tap for the haptic and runs the caller's action.
    static func press(taps: inout Int, action: () -> Void) {
        taps &+= 1
        action()
    }

    /// What the haptic follows: the taps and nothing else, so a count that changes by itself (a saved count loading,
    /// the midnight reset, "Reset progress") makes no vibration.
    static func feedbackTrigger(taps: Int) -> Int { taps }

    /// "3 of 10", from the String Catalog (key `DhikrCounter.value`, its own key and not `ChipGroup`'s position
    /// text). The default value is the same words built from the two numbers, so a failed lookup still speaks
    /// "3 of 10" and never the key.
    static func spokenValue(count: Int, locale: Locale, bundle: Bundle = .module) -> String {
        String(
            localized: "DhikrCounter.value", defaultValue: "\(clamped(count)) of \(limit)", bundle: bundle,
            locale: locale
        )
    }

    var spokenLabel: String { label }

    public var body: some View {
        Button {
            Self.press(taps: &taps, action: action)
        } label: {
            DhikrCounterDisc(count: count)
        }
        .buttonStyle(PressableSurfaceStyle(shape: AnyShape(Circle())))
        .sensoryFeedback(Self.feedback, trigger: Self.feedbackTrigger(taps: taps))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spokenLabel)
        .accessibilityValue(Self.spokenValue(count: count, locale: locale))
        .accessibilityAddTraits(Self.traits)
    }
}

private struct DhikrCounterDisc: View {
    let count: Int
    /// The disc grows with the same text style as its digits, so "10/10" never clips; never below 56 pt.
    @ScaledMetric(relativeTo: UsoolFont.Style.bodyL.relativeTo) private var scaledDiameter = DhikrCounter.baseDiameter

    private var diameter: CGFloat { max(scaledDiameter, DhikrCounter.baseDiameter) }

    var body: some View {
        UsoolText(
            verbatim: DhikrCounter.displayText(count: count), style: .bodyL, weight: .extrabold,
            color: DhikrCounter.textColor, alignment: .center
        )
        .frame(width: diameter, height: diameter)
        .background(Circle().fill(DhikrCounter.fillColor))
        .overlay(Circle().strokeBorder(DhikrCounter.ringColor, lineWidth: DhikrCounter.ringWidth))
    }
}

/// A counter in a fixed state (previews and snapshots).
struct DhikrCounterFace: View {
    let count: Int
    let isPressed: Bool

    var body: some View {
        PressableSurfaceChrome(shape: AnyShape(Circle()), isPressed: isPressed) {
            DhikrCounterDisc(count: count)
        }
    }
}

#if DEBUG
#Preview("Counts 0, 3 and 10") {
    HStack(spacing: UsoolSpace.scale[8]) {
        ForEach([0, 3, 10], id: \.self) { count in
            DhikrCounter(count: count, accessibilityLabel: DhikrCounter.sampleLabel, action: {})
        }
    }
    .padding(22)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Pressed") {
    HStack(spacing: UsoolSpace.scale[8]) {
        DhikrCounterFace(count: 3, isPressed: true)
        DhikrCounterFace(count: 10, isPressed: true)
    }
    .padding(22)
    .background(UsoolColor.Surface.canvas)
}

#Preview("In the Daily remembrance card") {
    DailyRemembranceCardSample {
        DhikrCounter(count: 3, accessibilityLabel: DhikrCounter.sampleLabel, action: {})
    }
    .padding(22)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Daily remembrance card, AX3, stacked") {
    ScrollView {
        DailyRemembranceCardSample {
            DhikrCounter(count: 3, accessibilityLabel: DhikrCounter.sampleLabel, action: {})
        }
        .padding(22)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility3)
}

#Preview("AX3") {
    HStack(spacing: UsoolSpace.scale[8]) {
        DhikrCounter(count: 3, accessibilityLabel: DhikrCounter.sampleLabel, action: {})
        DhikrCounter(count: 10, accessibilityLabel: DhikrCounter.sampleLabel, action: {})
    }
    .padding(22)
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility3)
}
#endif
