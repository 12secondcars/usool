import SwiftUI
import UsoolDesign

/// The round counter on Today's "Daily remembrance" card: a 56 pt button showing "n/10". It owns no count. The caller
/// passes the current count in; each tap reports the next value through `onCount`, which wraps to 0 after 10
/// (`next(after:)`, the one place that rule lives). Resetting at local midnight is the screen's job (docs/01), not
/// this view's. A change of count gives the `.increase` haptic (03 §6); the system skips it when haptics are off.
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
    private let onCount: (Int) -> Void

    /// - Parameters:
    ///   - count: today's count so far, 0 to 10 (anything else is clamped for display).
    ///   - onCount: called on every tap with the value the count should become.
    public init(count: Int, onCount: @escaping (Int) -> Void) {
        self.count = count
        self.onCount = onCount
    }

    /// The count after one more tap: +1, and back to 0 once it has reached 10.
    static func next(after count: Int) -> Int {
        let current = clamped(count)
        return current >= limit ? 0 : current + 1
    }

    static func clamped(_ count: Int) -> Int { min(max(count, 0), limit) }

    static func displayText(count: Int) -> String { "\(clamped(count))/\(limit)" }

    static var accessibilityLabelText: String { String(localized: "Count one blessing", bundle: .module) }

    func trigger() { onCount(Self.next(after: count)) }

    /// "3 of 10", from the String Catalog.
    var accessibilityValue: String {
        String(localized: "\(Self.clamped(count)) of \(Self.limit)", bundle: .module)
    }

    public var body: some View {
        Button(action: trigger) {
            DhikrCounterDisc(count: count)
        }
        .buttonStyle(PressableSurfaceStyle(shape: AnyShape(Circle())))
        .sensoryFeedback(Self.feedback, trigger: count)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Self.accessibilityLabelText)
        .accessibilityValue(accessibilityValue)
        .accessibilityAddTraits(Self.traits)
    }
}

private struct DhikrCounterDisc: View {
    let count: Int
    /// The disc grows with the text so "10/10" never clips; it never drops below 56 pt.
    @ScaledMetric(relativeTo: .headline) private var diameter = DhikrCounter.baseDiameter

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
        DhikrCounter(count: 0, onCount: { _ in })
        DhikrCounter(count: 3, onCount: { _ in })
        DhikrCounter(count: 10, onCount: { _ in })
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
    Card(.tintGold) {
        HStack(spacing: UsoolSpace.scale[7]) {
            VStack(alignment: .leading, spacing: UsoolSpace.scale[2]) {
                UsoolText(verbatim: DhikrCounter.sampleKicker, style: .kicker, color: UsoolColor.Gold.s700)
                UsoolText(verbatim: DhikrCounter.sampleLine, style: .bodyXS, weight: .semibold)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            DhikrCounter(count: 3, onCount: { _ in })
        }
    }
    .padding(22)
    .background(UsoolColor.Surface.canvas)
}

#Preview("AX3") {
    HStack(spacing: UsoolSpace.scale[8]) {
        DhikrCounter(count: 3, onCount: { _ in })
        DhikrCounter(count: 10, onCount: { _ in })
    }
    .padding(22)
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility3)
}
#endif
