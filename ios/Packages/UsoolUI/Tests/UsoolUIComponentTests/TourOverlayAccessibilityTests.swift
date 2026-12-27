import SwiftUI
import Testing
import UIKit
import UsoolDesign
@testable import UsoolUI

/// The tour overlay's accessibility and Reduce Motion behaviour, read from the hosted view: the accessibility
/// elements it exposes (label, value, traits) and what the stop's arrival applies. Three things are NOT checked here
/// and are checked by hand in the H-37 VoiceOver pass: that the announcement is posted on a step change, that the
/// overlay hands the system's Reduce Motion setting to the arrival, and that the tour tabs show the large content
/// viewer. A probe reads the default environment and cannot set one, and the unit-test host has no window scene.
@MainActor
extension TourOverlayTests {
    private var english: Locale { Locale(identifier: "en") }

    private func nodes(position: Int, interactive: Bool = true) -> [AccessibilityNode] {
        accessibilityNodes(of: Overlay.sample(profile: 0, position: position, interactiveTabs: interactive))
    }

    private func node(_ label: String, in nodes: [AccessibilityNode]) -> AccessibilityNode? {
        nodes.first { $0.label == label }
    }

    // MARK: What VoiceOver is given

    @Test func theStopsTitleIsTheOnlyHeadingAndTheKickerAndParagraphAreNot() throws {
        let stop = TourStop(Self.profiles[0].stops[2])
        let drawn = nodes(position: 3)
        let title = try #require(node(stop.title, in: drawn), "no element reads the title")
        #expect(title.traits.contains(.header))
        // Controls: the heading is the title and nothing else, so the trait is not on everything.
        #expect(drawn.filter { $0.traits.contains(.header) }.count == 1)
        let kicker = try #require(node(stop.kicker, in: drawn))
        #expect(!kicker.traits.contains(.header))
        let paragraph = try #require(node(Overlay.resolve(stop.body, lessonCount: Samples.lessonCount), in: drawn))
        #expect(!paragraph.traits.contains(.header))
    }

    @Test func theHeaderIsReadAsStepNOfMAndItsVisibleWordsAreHiddenFromVoiceOver() throws {
        let drawn = nodes(position: 3)
        let spoken = try #require(node("Step 3 of 8", in: drawn), "no element reads the position")
        #expect(spoken.traits.contains(.staticText))
        // The visible words ("<header> · 3 of 8") are one element's label, replaced by the spoken one.
        let visible = Samples.tourHeader(position: 3, count: 8)
        #expect(node(visible, in: drawn) == nil, "the visible header is also read: \(visible)")
        // Another stop reads its own number.
        #expect(node("Step 6 of 8", in: nodes(position: 6)) != nil)
    }

    @Test func eachTabIsReadWithItsPlaceAndOnlyTheStopsTabIsSelected() throws {
        let drawn = nodes(position: 4)
        let tabs = try UsoolTab.allCases.map { tab in
            try #require(node(tab.title, in: drawn), "no element reads the \(tab.rawValue) tab")
        }
        #expect(tabs.map(\.value) == (1...5).map { "Tab, \($0) of 5" })
        #expect(tabs.map { $0.traits.contains(.selected) } == [false, false, true, false, false])
        // Another stop selects its own tab.
        let heart = nodes(position: 6)
        let selected = heart.filter { $0.traits.contains(.selected) }
        #expect(selected.map(\.label) == ["Heart"])
        // A stop that points at no tab selects none.
        #expect(nodes(position: 1).filter { $0.traits.contains(.selected) }.isEmpty)
    }

    @Test func theTabsAreButtonsWhenTappableAndPlainTextWhenOnlyAPicture() throws {
        for tab in UsoolTab.allCases {
            let tappable = try #require(node(tab.title, in: nodes(position: 4, interactive: true)))
            #expect(tappable.traits.contains(.button), "\(tab.rawValue) is not a button")
            let picture = try #require(node(tab.title, in: nodes(position: 4, interactive: false)))
            #expect(!picture.traits.contains(.button), "\(tab.rawValue) is a button but does nothing")
            #expect(picture.traits.contains(.staticText))
        }
    }

    @Test func skipBackAndNextAreButtonsAndSkipGoesOnTheLastStop() throws {
        let middle = nodes(position: 3)
        for label in [Samples.placeholderSkip, Samples.placeholderBack, Samples.placeholderNext] {
            let element = try #require(node(label, in: middle), "no element reads \(label)")
            #expect(element.traits.contains(.button), "\(label) is not a button")
        }
        let first = nodes(position: 1)
        #expect(node(Samples.placeholderBack, in: first) == nil)
        let last = nodes(position: 8)
        #expect(node(Samples.placeholderSkip, in: last) == nil)
        #expect(node(Samples.placeholderFinish, in: last)?.traits.contains(.button) == true)
    }

    @Test func theDecorationIsNotReadSoNothingIsReadTwice() {
        // The segments, ticks and icons carry nothing VoiceOver needs: every element has a label, and none repeats.
        let drawn = nodes(position: 3)
        let labels = drawn.compactMap(\.label)
        #expect(labels.count == drawn.count, "an element has no label")
        #expect(Set(labels).count == labels.count, "an element is read twice: \(labels)")
    }

    // MARK: A change of stop, read off the view (ViewProbe), not from constants beside it

    private func animations(_ probe: ViewProbe) -> [String] {
        probe.modifierDescriptions.filter { $0.contains("nimation") }
    }

    private func arrival(reduceMotion: Bool) -> ViewProbe {
        ViewProbe(TourStopArrival(position: 3, reduceMotion: reduceMotion) { Text(verbatim: "x") })
    }

    /// What the stop's text applies when it arrives. The references are written here, independent of the rule:
    /// with Reduce Motion on nothing moves (identity, no animation); off there is a transition and an animation.
    @Test func theStopArrivesWithNoMotionUnderReduceMotionAndWithMotionOtherwise() {
        let identity = ViewProbe(Text(verbatim: "x").transition(.identity)).transitions
        let noAnimation = animations(ViewProbe(Text(verbatim: "x").animation(nil, value: 3)))
        let someAnimation = animations(ViewProbe(Text(verbatim: "x").animation(.easeOut(duration: 0.15), value: 3)))
        // Positive control: the reader tells the two animations and the two transitions apart.
        #expect(!noAnimation.isEmpty && noAnimation != someAnimation)
        #expect(ViewProbe(Text(verbatim: "x").transition(.opacity)).transitions != identity)

        let still = arrival(reduceMotion: true)
        #expect(still.transitions == identity, "Reduce Motion on, but the stop carries \(still.transitions)")
        #expect(animations(still) == noAnimation, "Reduce Motion on, but \(animations(still)) is applied")

        let moving = arrival(reduceMotion: false)
        #expect(moving.transitions.count == 1 && moving.transitions != identity)
        #expect(animations(moving) != noAnimation && !animations(moving).isEmpty)
    }

    /// Proves the Reduce Motion off path only (the default environment, where the stop moves): the overlay draws its
    /// stops through `TourStopArrival`, and in that environment the arrival carries a transition and an animation. It
    /// does not prove that the system setting reaches the arrival (checked by hand, H-37).
    @Test func theOverlayDrawsItsStopsThroughThatArrival() {
        // Default environment: Reduce Motion off. The overlay carries the stop's transition and animation.
        let drawn = ViewProbe(Overlay.sample(profile: 0, position: 3))
        let moving = arrival(reduceMotion: false)
        #expect(drawn.transitions.contains(moving.transitions.first ?? "none"))
        #expect(!animations(moving).isEmpty && animations(moving).allSatisfy { animations(drawn).contains($0) })
        #expect(drawn.typeNames.contains { $0.contains("TourStopArrival") })
    }

    // MARK: The announcement

    /// What is announced is a pure function of the new stop: its title, then its paragraph with the count filled
    /// in, at default priority. All 24 stops.
    @Test func everyStopIsAnnouncedAsItsTitleThenItsParagraphAtDefaultPriority() {
        var checked = 0
        for profile in Self.profiles {
            for sample in profile.stops {
                let stop = TourStop(sample)
                let announced = Overlay.announcement(for: stop, lessonCount: Samples.lessonCount)
                let body = Overlay.resolve(stop.body, lessonCount: Samples.lessonCount)
                #expect(String(announced.characters) == "\(stop.title). \(body)", "\(sample.key)")
                #expect(!String(announced.characters).contains("{"))
                let priorities = announced.runs.map(\.accessibilitySpeechAnnouncementPriority)
                #expect(!priorities.isEmpty && priorities.allSatisfy { $0 == .default }, "\(sample.key)")
                checked += 1
            }
        }
        #expect(checked == 24)
    }

    /// The overlay installs a change handler on the position, where the announcement is posted through the
    /// `tourAnnouncer` input. That the post reaches VoiceOver on a step change is checked by hand in the H-37
    /// VoiceOver pass: a unit-test host has no window, so a live state change cannot be driven here.
    @Test func theOverlayWatchesItsPositionForTheAnnouncement() {
        let watching: (ViewProbe) -> Bool = { probe in
            probe.typeNames.contains { $0.hasPrefix("SwiftUI._ValueActionModifier2<Swift.Int>") }
        }
        #expect(watching(ViewProbe(Overlay.sample(profile: 0, position: 3))))
        // Positive control: the reader sees an `onChange` on an Int when there is one, and none when there is not.
        #expect(watching(ViewProbe(Text(verbatim: "x").onChange(of: 3) {})))
        #expect(!watching(ViewProbe(Text(verbatim: "x"))))
    }
}
