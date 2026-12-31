import SwiftUI
import Testing

/// The accessibility-tree reader the component tests rely on must not pass on nothing, and must not leave the
/// process-wide automation flag changed.
@MainActor
@Suite("AccessibilityTree reader")
struct AccessibilityTreeTests {
    // The reader reports a missing private symbol as an issue (a test using it fails) instead of returning no nodes.
    @Test func aMissingSymbolIsRecordedAsAnIssue() {
        withKnownIssue("the setter symbol is deliberately missing") {
            AutomationFlag.whileEnabled(setter: "_AXSNoSuchSymbolForTests") {}
        }
    }

    @Test func theRealSymbolsAreThere() {
        #expect(AutomationFlag.current() != nil, "the getter symbol")
        #expect(AutomationFlag.current(getter: "_AXSNoSuchSymbolForTests") == nil, "positive control")
    }

    // The flag is on while the tree is read and is back as it was found afterwards.
    @Test func theFlagIsOnOnlyWhileReading() {
        guard let before = AutomationFlag.current() else {
            Issue.record("the getter symbol is missing")
            return
        }
        let during = AutomationFlag.whileEnabled { AutomationFlag.current() }
        #expect(during == true, "positive control: the flag is on inside")
        #expect(AutomationFlag.current() == before)
        _ = accessibilityNodes(of: Text(verbatim: "x"))
        #expect(AutomationFlag.current() == before)
    }

    @Test func theFlagIsRestoredToItsEarlierOnStateToo() {
        guard let before = AutomationFlag.current() else {
            Issue.record("the getter symbol is missing")
            return
        }
        AutomationFlag.whileEnabled {}
        AutomationFlag.whileEnabled {
            AutomationFlag.whileEnabled {}
            // The inner call found the flag on and left it on.
            #expect(AutomationFlag.current() == true)
        }
        #expect(AutomationFlag.current() == before)
    }

    // Positive control for the reader itself: a labelled button is found.
    @Test func aButtonIsFoundWithItsLabel() throws {
        let button = Button(action: {}, label: { Text(verbatim: "Go").frame(width: 100, height: 60) })
        let nodes = accessibilityNodes(of: button)
        let node = try #require(nodes.first)
        #expect(node.label == "Go")
        #expect(node.traits.contains(.button))
    }
}
