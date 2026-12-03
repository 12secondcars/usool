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

    @Test func theTitleIsAHeading() {
        #expect(ScreenHeader<EmptyView>.titleTraits.contains(.isHeader))
    }
}
