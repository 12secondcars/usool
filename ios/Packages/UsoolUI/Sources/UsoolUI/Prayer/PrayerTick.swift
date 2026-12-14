import SwiftUI
import UsoolDesign

/// One prayer's tick on the next-prayer card: a green ring while there is something to do, a gold disc with a check
/// once it is prayed. The prototype's ticks are static; ours toggle (docs/11 §6 issue 4). The view holds no state:
/// it draws `isDone` and reports the new value through `onToggle`. Undo is the screen's job.
///
/// The circle is 30 pt but the hit area is 44. A prayer whose time has not begun is disabled and says why through
/// its hint. The label is the prayer's name and the value says "Prayed" or "Not prayed yet", so colour is never the
/// only signal.
public struct PrayerTick: View {
    static var hitSize: CGFloat { 44 }
    static var diameter: CGFloat { 30 }

    private let prayerName: String
    private let isDone: Bool
    private let isFuture: Bool
    private let onToggle: (Bool) -> Void

    /// - Parameters:
    ///   - prayerName: the name as shown, for example "Fajr"; becomes the accessibility label.
    ///   - isDone: whether the user has marked this prayer.
    ///   - isFuture: the prayer's time has not begun, so the tick is disabled.
    ///   - onToggle: receives the value the tick would take (`!isDone`).
    public init(prayerName: String, isDone: Bool, isFuture: Bool = false, onToggle: @escaping (Bool) -> Void) {
        self.prayerName = prayerName
        self.isDone = isDone
        self.isFuture = isFuture
        self.onToggle = onToggle
    }

    var isEnabled: Bool { !isFuture }
    var labelText: String { prayerName }
    var valueText: String {
        isDone ? String(localized: "Prayed", bundle: .module) : String(localized: "Not prayed yet", bundle: .module)
    }
    var hintText: String? {
        isFuture ? String(localized: "You can mark this prayer once its time begins.", bundle: .module) : nil
    }
    var traits: AccessibilityTraits { isDone ? [.isButton, .isSelected] : .isButton }

    /// Guarded here as well as by `.disabled`, so the rule holds wherever the tick is hosted.
    func trigger() {
        guard isEnabled else { return }
        onToggle(!isDone)
    }

    public var body: some View {
        Button(action: trigger) {
            Color.clear
                .frame(width: Self.diameter, height: Self.diameter)
                .accessibilityHidden(true)
        }
        .buttonStyle(PrayerTickStyle(isDone: isDone))
        .disabled(!isEnabled)
        .accessibilityLabel(Text(verbatim: labelText))
        .accessibilityValue(Text(verbatim: valueText))
        .accessibilityHint(Text(verbatim: hintText ?? ""))
        .accessibilityAddTraits(isDone ? .isSelected : [])
    }
}

/// The circle in a fixed state. The button style and, for pressed and disabled, previews and snapshots use it.
struct PrayerTickBody: View {
    let isDone: Bool
    let isPressed: Bool
    let isEnabled: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static var ringWidth: CGFloat { 1.5 }
    private static var checkSize: CGFloat { 10 }
    /// A tick that cannot be used yet is dimmed, and its hint says why.
    private static var disabledOpacity: Double { 0.5 }

    var body: some View {
        ZStack {
            if isDone {
                Circle().fill(UsoolColor.Brand.gold)
                Image(systemName: "checkmark")
                    .resizable()
                    .scaledToFit()
                    .fontWeight(.bold)
                    .frame(width: Self.checkSize, height: Self.checkSize)
                    .foregroundStyle(UsoolColor.Green.s900)
                    .accessibilityHidden(true)
            } else {
                Circle().strokeBorder(UsoolColor.Ring.todo, lineWidth: Self.ringWidth)
            }
        }
        .frame(width: PrayerTick.diameter, height: PrayerTick.diameter)
        .frame(minWidth: PrayerTick.hitSize, minHeight: PrayerTick.hitSize)
        .contentShape(Circle())
        .usoolFocusRing(Circle())
        .opacity(isEnabled ? (isPressed ? UsoolMotion.pressOpacity : 1) : Self.disabledOpacity)
        .animation(reduceMotion ? nil : .easeOut(duration: UsoolMotion.fast), value: isPressed)
    }
}

struct PrayerTickStyle: ButtonStyle {
    let isDone: Bool
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        PrayerTickBody(isDone: isDone, isPressed: configuration.isPressed, isEnabled: isEnabled)
    }
}

#if DEBUG
private struct TickPreviewRow: View {
    var body: some View {
        HStack(spacing: UsoolSpace.scale[10]) {
            PrayerTick(prayerName: "Fajr", isDone: true, onToggle: { _ in })
            PrayerTick(prayerName: "Zuhr", isDone: false, onToggle: { _ in })
            PrayerTick(prayerName: "ʿAsr", isDone: false, isFuture: true, onToggle: { _ in })
        }
        .padding(UsoolSpace.scale[10])
        .background(UsoolColor.Brand.black)
    }
}

#Preview("Done, todo, future") { TickPreviewRow().padding(20) }

#Preview("Pressed") {
    PrayerTickBody(isDone: false, isPressed: true, isEnabled: true)
        .padding(UsoolSpace.scale[10])
        .background(UsoolColor.Brand.black)
        .padding(20)
}

#Preview("Done, pressed") {
    PrayerTickBody(isDone: true, isPressed: true, isEnabled: true)
        .padding(UsoolSpace.scale[10])
        .background(UsoolColor.Brand.black)
        .padding(20)
}

#Preview("Disabled") {
    PrayerTick(prayerName: "ʿIshaʾ", isDone: false, isFuture: true, onToggle: { _ in })
        .padding(UsoolSpace.scale[10])
        .background(UsoolColor.Brand.black)
        .padding(20)
}

#Preview("AX5") { TickPreviewRow().padding(20).dynamicTypeSize(.accessibility5) }
#endif
