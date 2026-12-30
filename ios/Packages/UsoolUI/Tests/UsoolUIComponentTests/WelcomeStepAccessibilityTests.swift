import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
extension WelcomeStepTests {
    // Read from the hosted view's accessibility elements, not from constants the view also reads.

    private func nodes(
        step: Int, canContinue: Bool = true, visibleLabel: String = "visible words, not the spoken ones"
    ) -> [AccessibilityNode] {
        accessibilityNodes(
            of: WelcomeStep(
                step: step, stepCount: Samples.welcomeStepCount, stepLabel: visibleLabel,
                title: step == 1 ? Samples.welcomeTitle : nil, detail: step == 1 ? Samples.welcomeBody : nil,
                continueTitle: Samples.placeholderContinue, canContinue: canContinue, onContinue: {},
                backTitle: Samples.placeholderBack, onBack: {}, content: { EmptyView() }
            )
        )
    }

    @Test(arguments: [1, 2, 3])
    func voiceOverHearsTheStepFromTheGenericKeyAndNotTheVisibleWords(step: Int) throws {
        let visible = "visible words, not the spoken ones"
        let drawn = nodes(step: step, visibleLabel: visible)
        let spoken = try #require(
            drawn.first { $0.label == "Step \(step) of \(Samples.welcomeStepCount)" }, "no element reads the step"
        )
        #expect(spoken.traits.contains(.staticText))
        #expect(!drawn.contains { $0.label == visible }, "the visible step words are also read")
    }

    @Test func theTitleIsAHeadingTheParagraphAndTheStepAreNot() throws {
        let drawn = nodes(step: 1)
        let title = try #require(drawn.first { $0.label == Samples.welcomeTitle }, "no element reads the title")
        #expect(title.traits.contains(.header))
        let detail = try #require(drawn.first { $0.label == Samples.welcomeBody })
        #expect(!detail.traits.contains(.header))
        #expect(drawn.filter { $0.traits.contains(.header) }.count == 1)
        // The later steps have no heading.
        #expect(nodes(step: 2).filter { $0.traits.contains(.header) }.isEmpty)
    }

    @Test func continueIsAButtonAndNotEnabledUntilTheStepHasAnAnswer() throws {
        let enabled = try #require(nodes(step: 2).first { $0.label == Samples.placeholderContinue })
        #expect(enabled.traits.contains(.button))
        #expect(!enabled.traits.contains(.notEnabled))
        let off = nodes(step: 2, canContinue: false)
        let disabled = try #require(off.first { $0.label == Samples.placeholderContinue })
        #expect(disabled.traits.contains(.button) && disabled.traits.contains(.notEnabled))
    }

    @Test func backIsAButtonAfterTheFirstStepAndNotThereBefore() throws {
        #expect(!nodes(step: 1).contains { $0.label == Samples.placeholderBack })
        let back = try #require(nodes(step: 2).first { $0.label == Samples.placeholderBack })
        #expect(back.traits.contains(.button))
    }
}
