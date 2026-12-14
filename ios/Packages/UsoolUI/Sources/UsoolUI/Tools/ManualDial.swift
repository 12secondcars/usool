import SwiftUI
import UsoolDesign

/// Sizes shared by the system slider and the snapshot stand-in, so the two are the same height.
enum ManualDialMetrics {
    /// The slider row is a 44 pt target.
    static var rowHeight: CGFloat { 44 }
    static var thumbSize: CGFloat { 28 }
    static var thumbBorder: CGFloat { 2 }
    static var trackHeight: CGFloat { UsoolSpace.scale[3] }
    static var labelSpacing: CGFloat { UsoolSpace.scale[3] }
    static var horizontalPadding: CGFloat { UsoolSpace.scale[7] }
    static var verticalPadding: CGFloat { UsoolSpace.scale[6] }
    static var disabledOpacity: Double { 0.5 }
}

/// "No compass here? Turn the dial to try it": a slider from 0 to 359 degrees for phones with no compass, so the
/// rose can still be tried. The value is an input and every change goes out through `onChange`; the dial keeps no
/// heading of its own.
///
/// The control is the system `Slider`, so it takes keyboard focus and arrow keys (Full Keyboard Access, Switch
/// Control), VoiceOver's drag and Voice Control. VoiceOver hears the label, then "Facing 55 degrees", and a swipe up
/// or down moves 5 degrees (`accessibilityAdjustableAction` replaces the slider's own one-degree step and its
/// percentage value, so nothing is said twice). The value stops at 0 and 359; it does not wrap.
public struct ManualDial: View {
    let degrees: Double
    private let onChange: (Double) -> Void
    /// ImageRenderer cannot draw a `Slider` (it shows a placeholder), so snapshots draw a stand-in of the same size.
    let drawsStaticSlider: Bool
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.locale) private var locale

    /// The prototype's range (`min="0" max="359"`).
    static let range: ClosedRange<Double> = 0...359
    /// One degree under a finger, as in the prototype.
    static let sliderStep = 1.0
    /// One swipe of the VoiceOver adjustable action.
    static let adjustableStep = 5.0

    /// - Parameters:
    ///   - degrees: the heading the dial shows, 0 to 359.
    ///   - onChange: receives the new heading when it moves.
    public init(degrees: Double, onChange: @escaping (Double) -> Void) {
        self.init(degrees: degrees, onChange: onChange, drawsStaticSlider: false)
    }

    init(degrees: Double, onChange: @escaping (Double) -> Void, drawsStaticSlider: Bool) {
        self.degrees = degrees
        self.onChange = onChange
        self.drawsStaticSlider = drawsStaticSlider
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

    private var binding: Binding<Double> {
        Binding(get: { degrees }, set: { onChange($0) })
    }

    private var slider: some View {
        Group {
            if drawsStaticSlider {
                standIn
            } else {
                Slider(value: binding, in: Self.range, step: Self.sliderStep)
                    .tint(UsoolColor.Green.s700)
            }
        }
        .frame(height: ManualDialMetrics.rowHeight)
        .accessibilityLabel(Text(verbatim: labelText))
        .accessibilityValue(Text(verbatim: valueText(locale: locale)))
        .accessibilityAdjustableAction { direction in adjust(direction, isEnabled: isEnabled) }
    }

    /// The same track and thumb as the system slider, for snapshots.
    private var standIn: some View {
        GeometryReader { proxy in
            let travel = max(proxy.size.width - ManualDialMetrics.thumbSize, 1)
            let fraction = (Self.clamped(degrees) - Self.range.lowerBound)
                / (Self.range.upperBound - Self.range.lowerBound)
            let offset = travel * fraction
            ZStack(alignment: .leading) {
                Capsule().fill(UsoolColor.Border.radioOff).frame(height: ManualDialMetrics.trackHeight)
                Capsule().fill(UsoolColor.Green.s700)
                    .frame(width: ManualDialMetrics.thumbSize / 2 + offset, height: ManualDialMetrics.trackHeight)
                Circle().fill(UsoolColor.Surface.card)
                    .overlay(Circle().strokeBorder(UsoolColor.Green.s700, lineWidth: ManualDialMetrics.thumbBorder))
                    .frame(width: ManualDialMetrics.thumbSize, height: ManualDialMetrics.thumbSize)
                    .offset(x: offset)
            }
            .frame(maxHeight: .infinity)
        }
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: UsoolRadius.l, style: .continuous)
        VStack(alignment: .leading, spacing: ManualDialMetrics.labelSpacing) {
            // The slider carries the label for VoiceOver; the visible one is not read a second time.
            UsoolText(verbatim: labelText, style: .caption, weight: .bold)
                .accessibilityHidden(true)
            slider
        }
        .padding(.horizontal, ManualDialMetrics.horizontalPadding)
        .padding(.vertical, ManualDialMetrics.verticalPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(shape.fill(UsoolColor.Surface.card))
        .overlay(shape.strokeBorder(UsoolColor.Border.default, lineWidth: 1))
        .opacity(isEnabled ? 1 : ManualDialMetrics.disabledOpacity)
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
