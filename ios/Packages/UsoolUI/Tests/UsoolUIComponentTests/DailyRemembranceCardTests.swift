import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

// G3-05: Today's Daily remembrance card. VoiceOver hears the words once and the counter as one button.

@MainActor
@Suite("DailyRemembranceCard")
struct DailyRemembranceCardTests {
    @Test func theWordsAreOneElementAndTheCounterIsAButton() throws {
        let nodes = accessibilityNodes(of: DailyRemembranceCard(
            kicker: DhikrCounter.sampleKicker, line: DhikrCounter.sampleLine, count: 3,
            counterLabel: DhikrCounter.sampleLabel, action: {}
        ))
        try #require(nodes.count == 2, "the words and the counter")
        let words = try #require(nodes[0].label)
        #expect(words.contains(DhikrCounter.sampleKicker))
        #expect(words.contains(DhikrCounter.sampleLine))
        #expect(nodes[1].label == DhikrCounter.sampleLabel)
        #expect(nodes[1].traits.contains(.button))
    }
}
