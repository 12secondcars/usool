import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

/// Counts how many times the gate asked for the view it wraps. A gate that never builds the private view while it is
/// locked can neither draw it nor put it in the accessibility tree.
@MainActor
private final class BuildCounter {
    var builds = 0
}

@MainActor
@Suite("NotesLockGate")
struct NotesLockGateTests {
    typealias Samples = PreviewSamples
    typealias Gate = NotesLockGate<WrappedNote>

    /// The private view the gate wraps in these tests: plainly synthetic text, never a real note.
    struct WrappedNote: View {
        let text: String

        var body: some View {
            Card(.tintGold) { UsoolText(verbatim: text, style: .bodyS) }
        }
    }

    private func gate(
        _ state: NotesLockGate<WrappedNote>.State, note: String = Samples.syntheticPrivateNote,
        counter: BuildCounter? = nil, onUnlock: @escaping () -> Void = {}
    ) -> NotesLockGate<WrappedNote> {
        NotesLockGate(
            state: state, lockedTitle: Samples.resource(Samples.notesLocked),
            unlockTitle: Samples.resource(Samples.notesUnlock), onUnlock: onUnlock,
            content: {
                counter?.builds += 1
                return WrappedNote(text: note)
            }
        )
    }

    func layout(
        _ state: NotesLockGate<WrappedNote>.State, reduceMotion: Bool = true,
        note: String = Samples.syntheticPrivateNote
    ) -> some View {
        NotesLockGateLayout(
            state: state, lockedTitle: Samples.resource(Samples.notesLocked),
            unlockTitle: Samples.resource(Samples.notesUnlock), reduceMotion: reduceMotion, onUnlock: {},
            content: { WrappedNote(text: note) }
        )
    }

    private func lockedLayout(title: String, action: String) -> some View {
        NotesLockGateLayout(
            state: .locked, lockedTitle: Samples.resource(title), unlockTitle: Samples.resource(action),
            reduceMotion: true, onUnlock: {}, content: { EmptyView() }
        )
        .padding(20)
    }

    // Snapshots: every state, default and AX3 on both widths, AX5 on both

    private var lockedAndUnlocking: some View {
        VStack(spacing: 24) {
            layout(.locked)
            layout(.unlocking)
        }
        .padding(20)
    }

    private var unlockedAndHidden: some View {
        VStack(spacing: 24) {
            layout(.unlocked)
            layout(.hidden)
        }
        .padding(20)
    }

    @Test func lockedAndUnlockingAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: lockedAndUnlocking, name: "noteslock_locked", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func lockedAndUnlockingAtAX5OnBothWidths() {
        assertSnapshot(
            of: lockedAndUnlocking, name: "noteslock_locked", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test func unlockedAndHiddenAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: unlockedAndHidden, name: "noteslock_open", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func unlockedAndHiddenAtAX5OnBothWidths() {
        assertSnapshot(of: unlockedAndHidden, name: "noteslock_open", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE])
    }

    @Test func theRealViewDrawsLockedAndUnlocked() {
        let view = VStack(spacing: 24) {
            gate(.locked)
            gate(.unlocked)
        }
        .padding(20)
        assertSnapshot(of: view, name: "noteslock_real", devices: [.iPhone17, .iPhoneSE])
    }

    // The wrapped view is never built, drawn or read while the gate is locked or unlocking (SP-9)

    @Test func theWrappedViewIsNotBuiltWhileLockedOrUnlocking() {
        for state in [Gate.State.locked, .unlocking] {
            let counter = BuildCounter()
            _ = ViewProbe(gate(state, counter: counter))
            #expect(counter.builds == 0, "\(state)")
        }
    }

    @Test func theWrappedViewIsBuiltWhenUnlockedAndWhenHidden() {  // positive control for the test above
        for state in [Gate.State.unlocked, .hidden] {
            let counter = BuildCounter()
            _ = ViewProbe(gate(state, counter: counter))
            #expect(counter.builds >= 1, "\(state)")
        }
    }

    @Test func noTextOfTheWrappedViewReachesTheAccessibilityTreeWhileLocked() {
        for state in [Gate.State.locked, .unlocking] {
            let probe = ViewProbe(gate(state))
            #expect(!probe.texts.contains(Samples.syntheticPrivateNote), "\(state)")
            #expect(probe.attachments.allSatisfy { !$0.texts.contains(Samples.syntheticPrivateNote) }, "\(state)")
            #expect(probe.attachments.allSatisfy { $0.label != Samples.syntheticPrivateNote }, "\(state)")
        }
    }

    @Test func theWrappedTextIsInTheTreeWhenUnlockedAndWhenHidden() {  // positive control
        for state in [Gate.State.unlocked, .hidden] {
            #expect(ViewProbe(gate(state)).texts.contains(Samples.syntheticPrivateNote), "\(state)")
        }
    }

    /// What is on the screen cannot depend on the private text while the gate is locked: two different notes give
    /// the same picture, byte for byte, at the sizes the snapshots use. A control shows the picture does change with
    /// the text once the gate is open, so the comparison would catch a leak.
    @Test func theRenderedPictureDoesNotDependOnTheWrappedTextWhileLocked() throws {
        for state in [Gate.State.locked, .unlocking] {
            for size in [SnapshotTextSize.standard, .ax5] {
                let one = SnapshotRenderer.render(
                    layout(state, note: Samples.syntheticPrivateNote), textSize: size
                )
                let other = SnapshotRenderer.render(
                    layout(state, note: Samples.syntheticOtherPrivateNote), textSize: size
                )
                #expect(one != nil)
                #expect(one == other, "\(state) \(size)")
            }
        }
    }

    @Test func theRenderedPictureDoesDependOnTheWrappedTextWhenUnlocked() {  // positive control
        for state in [Gate.State.unlocked, .hidden] {
            let one = SnapshotRenderer.render(layout(state, note: Samples.syntheticPrivateNote))
            let other = SnapshotRenderer.render(layout(state, note: Samples.syntheticOtherPrivateNote))
            #expect(one != nil)
            #expect(one != other, "\(state)")
        }
    }

    // States and the unlock request

    @Test func onlyUnlockedAndHiddenShowTheWrappedView() {
        #expect(Gate.showsContent(in: .unlocked))
        #expect(Gate.showsContent(in: .hidden))
        #expect(!Gate.showsContent(in: .locked))
        #expect(!Gate.showsContent(in: .unlocking))
    }

    @Test func theUnlockRequestGoesOutOnlyWhenLocked() {
        for state in Gate.State.allCases {
            var requests = 0
            gate(state) { requests += 1 }.requestUnlock()
            #expect(requests == (state == .locked ? 1 : 0), "\(state)")
        }
    }

    // Accessibility, read off the view

    @Test func lockedShowsTheTitleAndOneEnabledUnlockButton() {
        let probe = ViewProbe(gate(.locked))
        #expect(probe.texts.contains(Samples.notesLocked))
        #expect(probe.buttons.count == 1)
        #expect(probe.button(titled: Samples.notesUnlock)?.isDisabled == false)
    }

    @Test func unlockingKeepsTheButtonButDisablesIt() {
        let probe = ViewProbe(gate(.unlocking))
        #expect(probe.buttons.count == 1)
        #expect(probe.button(titled: Samples.notesUnlock)?.isDisabled == true)
    }

    @Test func openStatesAddNoButtonAndNoLockText() {
        for state in [Gate.State.unlocked, .hidden] {
            let probe = ViewProbe(gate(state))
            #expect(probe.buttons.isEmpty, "\(state)")
            #expect(!probe.texts.contains(Samples.notesLocked), "\(state)")
            #expect(!probe.texts.contains(Samples.notesUnlock), "\(state)")
        }
    }

    @Test func theLockGlyphIsHiddenFromVoiceOver() {
        #expect(ViewProbe(gate(.locked)).everyImageIsHidden)
        #expect(ViewProbe(layout(.unlocking, reduceMotion: true)).everyImageIsHidden)
    }

    @Test func unlockingShowsAProgressIndicatorThatIsNotColourOnly() {
        let moving = ViewProbe(layout(.unlocking, reduceMotion: false))
        #expect(moving.typeNames.contains { $0.hasPrefix("SwiftUI.ProgressView<") })
        let still = ViewProbe(layout(.unlocking, reduceMotion: true))
        #expect(!still.typeNames.contains { $0.hasPrefix("SwiftUI.ProgressView<") })
        #expect(still.imageCount == 1)  // the static indicator replaces the spinner
        let locked = ViewProbe(layout(.locked, reduceMotion: false))
        #expect(!locked.typeNames.contains { $0.hasPrefix("SwiftUI.ProgressView<") })
    }

    // Reduce Motion

    @Test func reduceMotionStopsTheSpinnerAndTheAnimation() {
        #expect(Gate.indicator(reduceMotion: true) == .still)
        #expect(Gate.indicator(reduceMotion: false) == .spinner)
        for old in Gate.State.allCases {
            for new in Gate.State.allCases {
                #expect(Gate.animation(from: old, to: new, reduceMotion: true) == nil, "\(old) to \(new)")
            }
        }
        #expect(Gate.animation(from: .unlocking, to: .unlocked, reduceMotion: false) != nil)
    }

    // Size, focus, contrast

    @Test func theUnlockButtonIsAtLeast44PointsTallAtBothWidths() {
        for width in [SnapshotDevice.iPhone17.width, SnapshotDevice.iPhoneSE.width] {
            let height = HostedSize.size(
                of: StateActionButton(
                    action: StateAction(title: Samples.resource(Samples.notesUnlock), perform: {}),
                    variant: NotesLockGate<WrappedNote>.unlockVariant
                ),
                width: width
            ).height
            #expect(height >= 44, "\(height) pt tall at \(width)")
        }
    }

    @Test func theButtonIsTheSharedStateButtonWithItsFocusRingAndPressedOpacity() {
        #expect(NotesLockGate<WrappedNote>.unlockVariant == .secondary)
        #expect(UsoolButtonStyle.opacity(isPressed: true, isEnabled: true) == UsoolMotion.pressOpacity)
        #expect(UsoolButtonStyle.opacity(isPressed: true, isEnabled: false) == 1)
        #expect(FocusRing<Capsule>.lineWidth == 3)
        #expect(FocusRing<Capsule>.offset == 2)
    }

    @Test func textMeetsContrast() {
        #expect(Contrast.ratio(NotesLockGateMetrics.titleColor, UsoolColor.Surface.card) >= 4.5)
        #expect(Contrast.ratio(NotesLockGateMetrics.iconColor, UsoolColor.Surface.card) >= 3)
    }

    // No word breaks in the middle at AX5 on 375 pt

    @Test func theWidestWordOfEachStringStaysWholeAtAX5OnTheNarrowWidth() {
        let title = WordFit.widestWord(in: Samples.notesLocked, style: .bodyS, weight: .semibold, textSize: .ax5)
        let action = WordFit.widestWord(in: Samples.notesUnlock, style: .bodyS, weight: .bold, textSize: .ax5)
        let titleGrowth = WordFit.heightGrowth(ofWord: title.word) { text in
            lockedLayout(title: text, action: "x")
        }
        let actionGrowth = WordFit.heightGrowth(ofWord: action.word) { text in
            lockedLayout(title: "x", action: text)
        }
        #expect(titleGrowth == 0)
        #expect(actionGrowth == 0)
    }

    @Test func aWordWiderThanTheViewDoesGrowIt() {  // positive control for the test above
        let wide = String(repeating: "W", count: 60)
        let growth = WordFit.heightGrowth(ofWord: wide) { text in
            lockedLayout(title: text, action: "x")
        }
        #expect(growth > 0)
    }
}
