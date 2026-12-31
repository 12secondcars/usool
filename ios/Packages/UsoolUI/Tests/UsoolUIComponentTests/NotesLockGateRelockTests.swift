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
    /// itself: a `Group` is transparent and hands the modifier to whichever child is current. The probe records the
    /// type of every modified view, and a modified view's type names both its content and its modifier, so "the
    /// animation modifier is applied to the `ZStack` of the switch" is one exact type, not any `ZStack` in the tree.
    @Test func theBranchSwitchSitsInAContainerThatStays() {
        let wanted = "SwiftUI.ModifiedContent<SwiftUI.ZStack<SwiftUI._ConditionalContent<"
        let animation = ", SwiftUI._AnimationModifier<UsoolUI.NotesLockState>>"
        for state in Gate.State.allCases {
            let probe = ViewProbe(layout(state, reduceMotion: false))
            let animated = probe.typeNames.filter { $0.hasPrefix(wanted) && $0.hasSuffix(animation) }
            #expect(!animated.isEmpty, "\(state): no ZStack of the switch carries the animation modifier")
            #expect(!probe.typeNames.contains { $0.hasPrefix("SwiftUI.Group<") }, "\(state) has no Group")
        }
        // Positive control: a ZStack elsewhere, or the modifier on something else, does not satisfy the check.
        let elsewhere = ViewProbe(
            VStack { ZStack { Text(verbatim: "x") } }.animation(nil, value: Gate.State.locked)
        )
        #expect(!elsewhere.typeNames.contains { $0.hasPrefix(wanted) })
    }

    /// Near misses of the check above, each of which a loose reading would accept: the same animation on a `Group`
    /// of the switch (transparent, so it animates nothing that stays), and the switch in a `ZStack` that carries some
    /// other modifier, or the animation of another value.
    @Test func theContainerCheckRejectsItsNearMisses() {
        let wanted = "SwiftUI.ModifiedContent<SwiftUI.ZStack<SwiftUI._ConditionalContent<"
        let animation = ", SwiftUI._AnimationModifier<UsoolUI.NotesLockState>>"
        let satisfies = { (probe: ViewProbe) in
            probe.typeNames.contains { $0.hasPrefix(wanted) && $0.hasSuffix(animation) }
        }
        let isLocked = true
        let group = ViewProbe(
            Group { if isLocked { Text(verbatim: "a") } else { Text(verbatim: "b") } }
                .animation(nil, value: Gate.State.locked)
        )
        #expect(!satisfies(group), "a Group carrying the animation is not the ZStack of the switch")
        #expect(group.typeNames.contains { $0.hasPrefix("SwiftUI.Group<") }, "and the Group check can see it")
        let otherModifier = ViewProbe(
            ZStack { if isLocked { Text(verbatim: "a") } else { Text(verbatim: "b") } }
                .padding(4)
                .animation(nil, value: Gate.State.locked)
        )
        #expect(!satisfies(otherModifier), "a ZStack that carries another modifier first, then the animation above")
        let wrongValue = ViewProbe(
            ZStack { if isLocked { Text(verbatim: "a") } else { Text(verbatim: "b") } }.animation(nil, value: 1)
        )
        #expect(!satisfies(wrongValue), "the animation must watch the gate's state")
        let wrongModifier = ViewProbe(
            ZStack { if isLocked { Text(verbatim: "a") } else { Text(verbatim: "b") } }.opacity(0.5)
        )
        #expect(!satisfies(wrongModifier), "another modifier on the ZStack is not the animation")
        // Positive control: the exact shape is accepted, so the rejections above are not a check that rejects all.
        let exact = ViewProbe(
            ZStack { if isLocked { Text(verbatim: "a") } else { Text(verbatim: "b") } }
                .animation(nil, value: Gate.State.locked)
        )
        #expect(satisfies(exact))
    }
}
