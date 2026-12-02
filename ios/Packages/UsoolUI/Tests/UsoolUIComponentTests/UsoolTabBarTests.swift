import SwiftUI
import Testing
import UIKit
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("UsoolTabBar")
struct UsoolTabBarTests {
    @Test(arguments: UsoolTab.allCases)
    func eachTabSelectedAtDefaultAndAX3(tab: UsoolTab) {
        assertSnapshot(
            of: UsoolTabBar(selection: tab, onSelect: { _ in }),
            name: "usooltabbar_\(tab.rawValue)"
        )
    }

    @Test func todaySelectedOnTheSmallPhone() {
        assertSnapshot(
            of: UsoolTabBar(selection: .today, onSelect: { _ in }),
            name: "usooltabbar_today",
            sizes: [.standard, .ax3],
            devices: [.iPhoneSE]
        )
    }

    @Test func fiveTabsInTheOrderOfPRDSection41() {
        #expect(UsoolTab.allCases == [.today, .path, .prayer, .words, .heart])
        #expect(UsoolTab.allCases.map(\.position) == [1, 2, 3, 4, 5])
    }

    @Test func positionTextReadsTabNOfFive() {
        #expect(UsoolTab.today.positionText == "Tab, 1 of 5")
        #expect(UsoolTab.heart.positionText == "Tab, 5 of 5")
    }

    @Test func titlesComeFromTheStringCatalog() {
        #expect(UsoolTab.allCases.map(\.title) == ["Today", "Path", "Prayer", "Words", "Heart"])
    }

    @Test func everySymbolExistsInSFSymbols() {
        for tab in UsoolTab.allCases {
            #expect(UIImage(systemName: tab.symbol) != nil, "\(tab.symbol) is not an SF Symbol")
        }
    }

    @Test func selectionClosureReceivesTheTappedTab() {
        var received: [UsoolTab] = []
        let bar = UsoolTabBar(selection: .today, onSelect: { received.append($0) })
        bar.select(.prayer)
        bar.select(.heart)
        #expect(received == [.prayer, .heart])
    }

    @Test func onlyTheSelectedTabIsSelected() {
        let bar = UsoolTabBar(selection: .words, onSelect: { _ in })
        #expect(UsoolTab.allCases.filter { bar.isSelected($0) } == [.words])
    }

    @Test func barIs78PointsWithAGreenActiveAndMutedInactiveLabel() {
        #expect(UsoolTabBar.height == 78)
        #expect(UsoolTabBar.activeColor == UsoolColor.Green.s700)
        #expect(UsoolTabBar.inactiveColor == UsoolColor.Text.muted)
        #expect(UsoolTabBar.minimumTabSize.width >= 44 && UsoolTabBar.minimumTabSize.height >= 44)
    }
}
