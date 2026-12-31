import SwiftUI
import UsoolDesign

/// Where a prayer stands on the day's list. One value, not two flags, so "done and not started" cannot be built.
public enum PrayerTickState: Hashable, Sendable {
    /// Its time has begun and the user has not marked it: a green ring.
    case todo
    /// Marked as prayed: a gold disc with a check.
    case done
    /// Its time has not begun. Dimmed; a tap does not mark it but asks the screen to say when it starts.
    case notStarted
}

/// One prayer's tick on the next-prayer card: a green ring while there is something to do, a gold disc with a check
/// once it is prayed, dimmed before the prayer's time. The prototype's ticks are static; ours toggle (docs/11 §6
/// issue 4). The view holds no state: it draws `state` and reports taps through closures. Undo is the screen's job.
///
/// The circle is 30 pt but the hit area is 44. A not-started tick is not disabled (PRD §6.3: tapping it says when the
/// prayer starts), so it stays a button and its tap goes out through `onNotStartedTap`; it never toggles.
///
/// What VoiceOver says comes from the caller, in one sentence from the String Catalog (`today.markedA11y`,
/// `today.unmarkedA11y`, `today.notStartedToast`): "Fajr, 6:04 AM, prayed". It is the label, so the tick is one stop
/// that carries the name and the time. On its own the tick is that stop; inside `NextPrayerCard` the card makes one
/// element of the tick and the name and time printed under it (this button is hidden there), with the same sentence,
/// so focus lands on the whole column. A done tick also carries the selected trait, so colour is never the only
/// signal.
public struct PrayerTick: View {
    static var hitSize: CGFloat { 44 }
    static var diameter: CGFloat { 30 }
    /// Space between the circle and the edge of the 44 pt hit area.
    static var hitInset: CGFloat { (hitSize - diameter) / 2 }

    let state: PrayerTickState
    let spokenText: String
    private let onToggle: (Bool) -> Void
    private let onNotStartedTap: () -> Void

    /// - Parameters:
    ///   - state: todo, done or not started.
    ///   - spokenText: the whole sentence VoiceOver says for this state, from the String Catalog.
    ///   - onToggle: receives the value the tick would take (`true` from todo, `false` from done).
    ///   - onNotStartedTap: a tap on a not-started tick; the screen shows "{prayer} starts at {time}."
    public init(
        state: PrayerTickState, spokenText: String, onToggle: @escaping (Bool) -> Void,
        onNotStartedTap: @escaping () -> Void
    ) {
        self.state = state
        self.spokenText = spokenText
        self.onToggle = onToggle
        self.onNotStartedTap = onNotStartedTap
    }

    /// What a tap does. Guarded here, not by `.disabled`, because a not-started tick must still receive taps.
    func trigger() {
        switch state {
        case .todo: onToggle(true)
        case .done: onToggle(false)
        case .notStarted: onNotStartedTap()
        }
    }

    public var body: some View {
        Button(action: trigger) {
            Color.clear
                .frame(width: Self.diameter, height: Self.diameter)
                .accessibilityHidden(true)
        }
        .buttonStyle(PrayerTickStyle(state: state))
        .accessibilityLabel(Text(verbatim: spokenText))
        .accessibilityAddTraits(state == .done ? .isSelected : [])
    }
}

/// The 30 pt circle in a fixed state, with the focus ring around the circle itself (03 §6: 2 pt offset).
struct PrayerTickCircle: View {
    let state: PrayerTickState

    private static var ringWidth: CGFloat { 1.5 }
    private static var checkSize: CGFloat { 10 }

    var body: some View {
        ZStack {
            if state == .done {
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
        .usoolFocusRing(Circle())
    }
}

/// The tick in a fixed state inside its 44 pt hit area. The button style and, for pressed and not started, previews
/// and snapshots use it.
struct PrayerTickBody: View {
    let state: PrayerTickState
    let isPressed: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// A prayer that has not begun is dimmed; the spoken sentence says why. The prototype dims to 0.5, which leaves
    /// the ring at 2.35:1 on the black card; 03 §8 asks 3:1 for an enabled control (this one still takes taps), so
    /// this is 0.62 (3.1:1). Josh has been asked whether to keep the prototype's 0.5 (H-39 (t)); until he answers the
    /// rule wins.
    static var notStartedOpacity: Double { 0.62 }

    static func opacity(state: PrayerTickState, isPressed: Bool) -> Double {
        if state == .notStarted { return notStartedOpacity }
        return isPressed ? UsoolMotion.pressOpacity : 1
    }

    var body: some View {
        PrayerTickCircle(state: state)
            .frame(minWidth: PrayerTick.hitSize, minHeight: PrayerTick.hitSize)
            .contentShape(Circle())
            .opacity(Self.opacity(state: state, isPressed: isPressed))
            .animation(reduceMotion ? nil : .easeOut(duration: UsoolMotion.fast), value: isPressed)
    }
}

struct PrayerTickStyle: ButtonStyle {
    let state: PrayerTickState

    func makeBody(configuration: Configuration) -> some View {
        PrayerTickBody(state: state, isPressed: configuration.isPressed)
    }
}

#if DEBUG
private struct TickPreviewRow: View {
    var body: some View {
        HStack(spacing: UsoolSpace.scale[10]) {
            PrayerTick(
                state: .done, spokenText: PreviewSamples.prayerSpokenDone[0], onToggle: { _ in }, onNotStartedTap: {}
            )
            PrayerTick(
                state: .todo, spokenText: PreviewSamples.prayerSpokenTodo[1], onToggle: { _ in }, onNotStartedTap: {}
            )
            PrayerTick(
                state: .notStarted, spokenText: PreviewSamples.prayerSpokenNotStarted[2], onToggle: { _ in },
                onNotStartedTap: {}
            )
        }
        .padding(UsoolSpace.scale[10])
        .background(UsoolColor.Brand.black)
    }
}

#Preview("Done, todo, not started") { TickPreviewRow().padding(20) }

#Preview("Pressed") {
    PrayerTickBody(state: .todo, isPressed: true)
        .padding(UsoolSpace.scale[10])
        .background(UsoolColor.Brand.black)
        .padding(20)
}

#Preview("Done, pressed") {
    PrayerTickBody(state: .done, isPressed: true)
        .padding(UsoolSpace.scale[10])
        .background(UsoolColor.Brand.black)
        .padding(20)
}

#Preview("Not started") {
    PrayerTick(
        state: .notStarted, spokenText: PreviewSamples.prayerSpokenNotStarted[4], onToggle: { _ in },
        onNotStartedTap: {}
    )
    .padding(UsoolSpace.scale[10])
    .background(UsoolColor.Brand.black)
    .padding(20)
}

#Preview("AX5") { TickPreviewRow().padding(20).dynamicTypeSize(.accessibility5) }
#endif
