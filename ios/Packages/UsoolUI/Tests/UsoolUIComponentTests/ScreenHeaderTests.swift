import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("ScreenHeader")
struct ScreenHeaderTests {
    private var withButtons: some View {
        ScreenHeader(greeting: "Assalamu alaykum · 19 Jumada al-Thani", title: "Today") {
            IconButton(systemName: "questionmark.circle", accessibilityLabel: "Replay the app tour", action: {})
            IconButton(systemName: "person.2", accessibilityLabel: "Your circle", action: {})
        }
        .padding(20)
    }

    @Test func greetingTitleAndTwoButtonsAtDefaultAndAX3() {
        assertSnapshot(of: withButtons, name: "screenheader_buttons")
    }

    @Test func buttonsAtAX5StackBelowTheTitle() {
        assertSnapshot(of: withButtons, name: "screenheader_buttons", sizes: [.ax5])
    }

    @Test func titleOnlyOnTheSmallPhone() {
        assertSnapshot(
            of: ScreenHeader(title: "Your path").padding(20),
            name: "screenheader_title_only",
            sizes: [.standard],
            devices: [.iPhoneSE]
        )
    }

    @Test func longTitleAndGreetingAtAX3() {
        let view = ScreenHeader(
            greeting: "Assalamu alaykum · 19 Jumada al-Thani 1448",
            title: "Five daily prayers, step by step"
        ) {
            IconButton(systemName: "person.2", accessibilityLabel: "Your circle", action: {})
        }
        .padding(20)
        assertSnapshot(of: view, name: "screenheader_long", sizes: [.ax3])
    }

    /// The Prayer tab (frame 07): the place and date above the title, the Hijri date below it in gold, and the
    /// "How to pray" pill to the right.
    private var withSubtitle: some View {
        ScreenHeader(greeting: "Toronto · Sun 29 Nov 2026", title: "Prayer", subtitle: "19 Jumada al-Thani 1448 AH") {
            PillLink("How to pray", action: {})
        }
        .padding(20)
    }

    @Test func subtitleAndPillAtDefaultAndAX3() {
        assertSnapshot(of: withSubtitle, name: "screenheader_subtitle")
    }

    @Test func subtitleAtAX5OnTheSmallPhone() {
        assertSnapshot(of: withSubtitle, name: "screenheader_subtitle", sizes: [.ax5], devices: [.iPhoneSE])
    }

    @Test func theSubtitleIsSmallGoldText() {
        #expect(ScreenHeader<EmptyView>.subtitleColor == UsoolColor.Gold.s700)
    }

    @Test func theTitleIsAHeading() {
        #expect(ScreenHeader<EmptyView>.titleTraits.contains(.isHeader))
    }
}
