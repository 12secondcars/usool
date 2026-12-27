import SwiftUI
import Testing
@testable import UsoolUI

/// G2-75. The audit scrolls the page itself to reach an element that is off screen (a programmatic scroll ignores
/// `scrollDisabled`), and then judges sections that are not the one on screen. Only the current section is in the
/// accessibility tree, so there is nothing off screen to scroll to. Neither the hosted accessibility tree nor
/// `ViewProbe` can see into the page's `Group(subviews:)`, so the test pins the rule the page applies; the audit
/// run at AX5 shows the effect.
@MainActor
@Suite("AuditSectionsPage")
struct AuditSectionsPageTests {
    @Test func everySectionButTheCurrentOneIsHiddenFromAccessibility() {
        for current in 0..<4 {
            for index in 0..<4 {
                #expect(
                    AuditSectionsPage<EmptyView>.isHiddenFromAccessibility(index: index, current: current)
                        == (index != current)
                )
            }
        }
    }
}
