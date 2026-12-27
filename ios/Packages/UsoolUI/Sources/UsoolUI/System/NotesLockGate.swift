import SwiftUI
import UsoolDesign

/// Where the notes lock stands. The feature layer owns it; the gate only shows it.
public enum NotesLockState: CaseIterable, Sendable {
    /// The notes lock is on and not opened: the gate shows a lock and an "Unlock" button, and nothing else.
    case locked
    /// The person asked to unlock and the check is running: the button is disabled and a progress indicator shows.
    case unlocking
    /// The check passed: the wrapped view is shown.
    case unlocked
    /// The notes lock is off (never turned on, or not offered on this device). Never used while the lock is on.
    case hidden

    /// The wrapped view exists on the screen only in these two states.
    var showsContent: Bool { self == .unlocked || self == .hidden }
}

/// Sizes and colours shared by the live view and the snapshot layout, so the two cannot drift apart.
enum NotesLockGateMetrics {
    static var spacing: CGFloat { UsoolSpace.scale[6] }
    static let titleColor = UsoolColor.Text.primary
    static let iconColor = UsoolColor.Gold.s700
}

/// The one layout. The live view and the snapshots both build this; only the Reduce Motion flag is given by hand.
struct NotesLockGateLayout<Content: View>: View {
    let state: NotesLockState
    let lockedTitle: LocalizedStringResource
    let unlockTitle: LocalizedStringResource
    let reduceMotion: Bool
    let onUnlock: () -> Void
    let content: () -> Content
    /// The state before the latest change, so the animation can depend on which way the gate moved.
    @State private var previous: NotesLockState

    init(
        state: NotesLockState, lockedTitle: LocalizedStringResource, unlockTitle: LocalizedStringResource,
        reduceMotion: Bool, onUnlock: @escaping () -> Void, @ViewBuilder content: @escaping () -> Content
    ) {
        self.state = state
        _previous = State(initialValue: state)
        self.lockedTitle = lockedTitle
        self.unlockTitle = unlockTitle
        self.reduceMotion = reduceMotion
        self.onUnlock = onUnlock
        self.content = content
    }

    var body: some View {
        ZStack {
            // The wrapped view is only asked for here, in the open states. While the gate is locked or unlocking the
            // closure is never called, so the private view is not built, drawn or put in the accessibility tree.
            if state.showsContent {
                content().transition(NotesLockGate<Content>.contentTransition)
            } else {
                lockedCard.transition(NotesLockGate<Content>.lockedTransition)
            }
        }
        .animation(
            NotesLockGate<Content>.animation(from: previous, to: state, reduceMotion: reduceMotion), value: state
        )
        .onChange(of: state) { _, new in previous = new }
    }

    private var lockedCard: some View {
        Card {
            HStack(spacing: NotesLockGateMetrics.spacing) {
                indicator
                UsoolText(
                    verbatim: String(localized: lockedTitle), style: .bodyS, weight: .semibold,
                    color: NotesLockGateMetrics.titleColor
                )
            }
            StateActionButton(
                action: StateAction(
                    title: unlockTitle, isEnabled: state == .locked, perform: onUnlock
                ),
                variant: NotesLockGate<Content>.unlockVariant
            )
        }
    }

    /// A lock while locked. While unlocking: a spinner, or with Reduce Motion a still ellipsis, so there is always a
    /// visible sign that is not only the button turning grey.
    @ViewBuilder private var indicator: some View {
        if state == .unlocking, NotesLockGate<Content>.indicator(reduceMotion: reduceMotion) == .spinner {
            ProgressView()
        } else {
            Image(systemName: state == .unlocking ? "ellipsis" : "lock.fill")
                .font(UsoolFont.font(.bodyS))
                .foregroundStyle(NotesLockGateMetrics.iconColor)
                .accessibilityHidden(true)
        }
    }
}

/// Keeps a private view (an intention, a reflection note) out of sight until the device owner has been asked. It
/// wraps the view it protects and shows one of four things:
/// - `locked`: a lock, the word "Locked" and an "Unlock" button, nothing of the wrapped view;
/// - `unlocking`: the same, with the button disabled and a progress indicator;
/// - `unlocked`: the wrapped view;
/// - `hidden`: the wrapped view, with no lock at all: the notes lock is off. Never used while the lock is on.
///
/// The wrapped view is passed as a closure the gate calls only in `unlocked` and `hidden`. While locked or
/// unlocking it is never built, so none of its text can reach the screen, a snapshot or the accessibility tree
/// (QA plan SP-9). Nothing is blurred or hidden from VoiceOver instead: it is not there.
///
/// The state is an input and the unlock request leaves through `onUnlock`. This view imports nothing beyond SwiftUI
/// and UsoolDesign and never calls LocalAuthentication. The `Biometrics` protocol and its live check live in
/// `UsoolPlatform` (ADR 026 section 6); the feature layer connects them. Everything that is not this view's:
/// asking the system for Face ID or the passcode, locking again when the app goes to the background ("unlock lasts
/// until background" is the feature's rule, so there is no timer here), blanking the app switcher picture and the
/// file protection of the store. Copy comes from the caller (Content Spec 7.5, `notes.locked`, `notes.unlock`).
public struct NotesLockGate<Content: View>: View {
    public typealias State = NotesLockState

    /// What shows beside the title while unlocking.
    enum Indicator: Equatable {
        case spinner, still
    }

    static var unlockVariant: UsoolButton.Variant { .secondary }

    static func showsContent(in state: State) -> Bool { state.showsContent }

    /// A moving spinner, or with Reduce Motion a still mark.
    static func indicator(reduceMotion: Bool) -> Indicator {
        reduceMotion ? .still : .spinner
    }

    /// The animation for a change of state. Only a change toward showing the content animates (a fade in, or none with
    /// Reduce Motion). Every other change is immediate, above all the change to locked: the note must be gone in the
    /// same frame, because the app switcher picture is taken as the app goes to the background.
    static func animation(from old: State, to new: State, reduceMotion: Bool) -> Animation? {
        guard !reduceMotion, !old.showsContent, new.showsContent else { return nil }
        return .easeOut(duration: UsoolMotion.base)
    }

    /// The wrapped view fades in and has no removal transition: it leaves at once.
    static var contentTransition: AnyTransition { .asymmetric(insertion: .opacity, removal: .identity) }

    /// The locked card appears at once and may fade out as the content comes in.
    static var lockedTransition: AnyTransition { .asymmetric(insertion: .identity, removal: .opacity) }

    private let state: State
    private let lockedTitle: LocalizedStringResource
    private let unlockTitle: LocalizedStringResource
    private let onUnlock: () -> Void
    private let content: () -> Content
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        state: State,
        lockedTitle: LocalizedStringResource,
        unlockTitle: LocalizedStringResource,
        onUnlock: @escaping () -> Void,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.state = state
        self.lockedTitle = lockedTitle
        self.unlockTitle = unlockTitle
        self.onUnlock = onUnlock
        self.content = content
    }

    /// The request goes out only from `locked`; a second tap while unlocking, or any tap when there is no lock, does
    /// nothing. The button is also disabled, so the rule holds wherever the gate is hosted.
    func requestUnlock() {
        guard state == .locked else { return }
        onUnlock()
    }

    public var body: some View {
        NotesLockGateLayout(
            state: state, lockedTitle: lockedTitle, unlockTitle: unlockTitle, reduceMotion: reduceMotion,
            onUnlock: requestUnlock, content: content
        )
    }
}

#if DEBUG
private typealias Samples = PreviewSamples

@MainActor private func sampleGate(_ state: NotesLockState) -> some View {
    NotesLockGate(
        state: state, lockedTitle: Samples.resource(Samples.notesLocked),
        unlockTitle: Samples.resource(Samples.notesUnlock), onUnlock: {},
        content: { Card(.tintGold) { UsoolText(verbatim: Samples.syntheticPrivateNote, style: .bodyS) } }
    )
}

#Preview("Locked") {
    sampleGate(.locked).padding(20).background(UsoolColor.Surface.canvas)
}

#Preview("Unlocking") {
    sampleGate(.unlocking).padding(20).background(UsoolColor.Surface.canvas)
}

#Preview("Unlocked") {
    sampleGate(.unlocked).padding(20).background(UsoolColor.Surface.canvas)
}

#Preview("Hidden, lock off") {
    sampleGate(.hidden).padding(20).background(UsoolColor.Surface.canvas)
}

#Preview("Locked, AX3") {
    ScrollView { sampleGate(.locked).padding(20) }
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility3)
}

#Preview("Unlocking, AX5") {
    ScrollView { sampleGate(.unlocking).padding(20) }
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility5)
}
#endif
