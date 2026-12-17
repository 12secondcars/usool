import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

/// Re-locking is immediate (G2-49), in its own file to stay within the lint limits.
extension NotesLockGateTests {
    // Re-locking is immediate: the note must not keep drawing while it fades, because the app switcher picture is
    // taken as the app goes to the background (PRD 6.17, QA SP-9)

    @Test func onlyAChangeTowardShowingTheContentAnimates() {
        for old in Gate.State.allCases {
            for new in Gate.State.allCases {
                let animates = Gate.animation(from: old, to: new, reduceMotion: false) != nil
                #expect(animates == (!old.showsContent && new.showsContent), "\(old) to \(new)")
            }
        }
    }

    @Test func everyChangeToLockedOrUnlockingIsImmediate() {
        for old in Gate.State.allCases {
            for new in [Gate.State.locked, .unlocking] {
                #expect(Gate.animation(from: old, to: new, reduceMotion: false) == nil, "\(old) to \(new)")
            }
        }
    }

    /// The transition the wrapped view actually carries (read off the view, not off a constant): it fades in and
    /// has no removal, so taking it out for the locked card is instant even if an animation were running.
    @Test func theWrappedViewCarriesNoTransitionOnTheWayOut() {
        let applied = ViewProbe(layout(.unlocked, reduceMotion: false)).transitions
        #expect(applied.count == 1)
        let fadeInOnly = ViewProbe(Text(verbatim: "x").transition(.asymmetric(insertion: .opacity, removal: .identity)))
        let fadeBoth = ViewProbe(Text(verbatim: "x").transition(.opacity))
        let fadeOutOnly = ViewProbe(
            Text(verbatim: "x").transition(.asymmetric(insertion: .identity, removal: .opacity))
        )
        #expect(applied == fadeInOnly.transitions)
        #expect(applied != fadeBoth.transitions)
        #expect(applied != fadeOutOnly.transitions)
    }

    @Test func theLockedCardAppearsAtOnceAndMayFadeOutWhenTheContentComes() {
        let applied = ViewProbe(layout(.locked, reduceMotion: false)).transitions
        #expect(applied.count == 1)
        let appearAtOnce = ViewProbe(
            Text(verbatim: "x").transition(.asymmetric(insertion: .identity, removal: .opacity))
        )
        let fadeBoth = ViewProbe(Text(verbatim: "x").transition(.opacity))
        #expect(applied == appearAtOnce.transitions)
        #expect(applied != fadeBoth.transitions)
    }

    /// The branch switch needs a container that stays in the tree, so the animation modifier sits above the switch
    /// itself: a `Group` is transparent and hands the modifier to whichever child is current.
    @Test func theBranchSwitchSitsInAContainerThatStays() {
        for state in Gate.State.allCases {
            let probe = ViewProbe(layout(state, reduceMotion: false))
            #expect(probe.typeNames.contains { $0.hasPrefix("SwiftUI.ZStack<") }, "\(state) has a ZStack")
            #expect(!probe.typeNames.contains { $0.hasPrefix("SwiftUI.Group<") }, "\(state) has no Group")
        }
    }
}
