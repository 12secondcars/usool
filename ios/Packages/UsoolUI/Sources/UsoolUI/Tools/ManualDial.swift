import SwiftUI
import UsoolDesign

/// "No compass here? Turn the dial to try it": a slider from 0 to 359 degrees for phones with no compass, so the
/// rose can still be tried. The value is an input and every change goes out through `onChange`; the dial keeps no
/// heading of its own.
///
/// VoiceOver treats the card as one adjustable element: swipe up for 5 degrees more, down for 5 less, and it hears
/// "Facing 55 degrees". The value stops at 0 and 359; it does not wrap.
public struct ManualDial: View {
    let degrees: Double
    private let onChange: (Double) -> Void
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.locale) private var locale

    /// The prototype's range (`min="0" max="359"`).
    static let range: ClosedRange<Double> = 0...359
    /// One degree under a finger, as in the prototype.
    static let sliderStep = 1.0
    /// One swipe of the VoiceOver adjustable action.
    static let adjustableStep = 5.0
    /// The slider row is a 44 pt target.
    static var sliderMinimumHeight: CGFloat { 44 }
    static var thumbSize: CGFloat { 28 }
    private static var thumbBorder: CGFloat { 2 }
    private static var trackHeight: CGFloat { UsoolSpace.scale[3] }
    private static var disabledOpacity: Double { 0.5 }

    /// - Parameters:
    ///   - degrees: the heading the dial shows, 0 to 359.
    ///   - onChange: receives the new heading when it moves.
    public init(degrees: Double, onChange: @escaping (Double) -> Void) {
        self.degrees = degrees
        self.onChange = onChange
    }

    static func clamped(_ value: Double) -> Double { min(max(value, range.lowerBound), range.upperBound) }

    /// The value one swipe away, kept inside the range.
    static func adjusted(_ value: Double, _ direction: AccessibilityAdjustmentDirection) -> Double {
        switch direction {
        case .increment: clamped(value + adjustableStep)
        case .decrement: clamped(value - adjustableStep)
        @unknown default: clamped(value)
        }
    }

    /// Reports a change only when there is one, so a swipe at the end of the range says nothing.
    func adjust(_ direction: AccessibilityAdjustmentDirection, isEnabled: Bool = true) {
        guard isEnabled else { return }
        let next = Self.adjusted(degrees, direction)
        if next != degrees { onChange(next) }
    }

    var labelText: String { String(localized: "No compass here? Turn the dial to try it", bundle: .module) }

    func valueText(locale: Locale) -> String {
        let number = QiblahFormat.number(degrees.rounded(), fractionDigits: 0, locale: locale)
        return String(localized: "Facing \(number) degrees", bundle: .module, locale: locale)
    }

    /// The degrees under a touch at `position` on a track `width` wide. The thumb's centre travels from half a thumb
    /// in from the left to half a thumb in from the right, so a touch at either end reads 0 or 359.
    static func value(atPosition position: CGFloat, trackWidth width: CGFloat) -> Double {
        let travel = max(width - thumbSize, 1)
        let fraction = min(max(Double((position - thumbSize / 2) / travel), 0), 1)
        let raw = range.lowerBound + fraction * (range.upperBound - range.lowerBound)
        return clamped((raw / sliderStep).rounded() * sliderStep)
    }

    static func fraction(of value: Double) -> Double {
        (clamped(value) - range.lowerBound) / (range.upperBound - range.lowerBound)
    }

    /// The slider is drawn here (a system `Slider` is a UIKit control and does not render in snapshots): a track, the
    /// part of it already passed in green, and a thumb. A touch or a drag anywhere on the 44 pt row sets the value.
    private var slider: some View {
        GeometryReader { proxy in
            let travel = max(proxy.size.width - Self.thumbSize, 1)
            let offset = travel * Self.fraction(of: degrees)
            ZStack(alignment: .leading) {
                Capsule().fill(UsoolColor.Border.radioOff).frame(height: Self.trackHeight)
                Capsule().fill(UsoolColor.Green.s700)
                    .frame(width: Self.thumbSize / 2 + offset, height: Self.trackHeight)
                Circle().fill(UsoolColor.Surface.card)
                    .overlay(Circle().strokeBorder(UsoolColor.Green.s700, lineWidth: Self.thumbBorder))
                    .frame(width: Self.thumbSize, height: Self.thumbSize)
                    .offset(x: offset)
            }
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0).onChanged { drag in
                    let next = Self.value(atPosition: drag.location.x, trackWidth: proxy.size.width)
                    if next != degrees { onChange(next) }
                }
            )
        }
        .frame(height: Self.sliderMinimumHeight)
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: UsoolRadius.l, style: .continuous)
        VStack(alignment: .leading, spacing: UsoolSpace.scale[3]) {
            UsoolText(verbatim: labelText, style: .caption, weight: .bold)
            slider
        }
        .padding(.horizontal, UsoolSpace.scale[7])
        .padding(.vertical, UsoolSpace.scale[6])
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(shape.fill(UsoolColor.Surface.card))
        .overlay(shape.strokeBorder(UsoolColor.Border.default, lineWidth: 1))
        .usoolFocusRing(shape)
        .opacity(isEnabled ? 1 : Self.disabledOpacity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: labelText))
        .accessibilityValue(Text(verbatim: valueText(locale: locale)))
        .accessibilityAdjustableAction { direction in adjust(direction, isEnabled: isEnabled) }
    }
}

#if DEBUG
private struct ManualDialPreviewHost: View {
    @State var degrees: Double

    var body: some View {
        ManualDial(degrees: degrees, onChange: { degrees = $0 })
            .padding(UsoolSpace.scale[10])
            .background(UsoolColor.Surface.canvas)
    }
}

#Preview("55 degrees") { ManualDialPreviewHost(degrees: 55) }

#Preview("At 0") { ManualDialPreviewHost(degrees: 0) }

#Preview("At 359") { ManualDialPreviewHost(degrees: 359) }

#Preview("Disabled") { ManualDialPreviewHost(degrees: 55).disabled(true) }

#Preview("AX5") { ScrollView { ManualDialPreviewHost(degrees: 55) }.dynamicTypeSize(.accessibility5) }
#endif
