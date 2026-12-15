import SwiftUI
import Testing

/// Positive controls for `ViewProbe`: each kind of finding is shown to be seen when it is present and absent when
/// it is not, so a "not applied" assertion in a component test means something.
@MainActor
@Suite("ViewProbe")
struct ViewProbeTests {
    private struct Custom: View {
        let withHeader: Bool
        var body: some View {
            if withHeader {
                Text(verbatim: "Heading").accessibilityAddTraits(.isHeader)
            } else {
                Text(verbatim: "Heading")
            }
        }
    }

    @Test func seesAHeaderTraitThroughACustomViewsBody() {
        #expect(ViewProbe(Custom(withHeader: true)).hasHeader(containing: "Heading"))
        #expect(!ViewProbe(Custom(withHeader: false)).hasHeader(containing: "Heading"))
    }

    @Test func seesAnAccessibilityLabel() {
        let labelled = ViewProbe(Image(systemName: "star").accessibilityLabel(Text(verbatim: "Favourite")))
        #expect(labelled.attachments.contains { $0.label == "Favourite" })
        #expect(ViewProbe(Image(systemName: "star")).attachments.isEmpty)
    }

    @Test func seesWhetherAnImageIsHiddenFromVoiceOver() {
        #expect(ViewProbe(Image(systemName: "star").accessibilityHidden(true)).everyImageIsHidden)
        #expect(!ViewProbe(Image(systemName: "star").accessibilityHidden(false)).everyImageIsHidden)
        #expect(!ViewProbe(Image(systemName: "star")).everyImageIsHidden)
    }

    @Test func seesGroupingOfChildren() {
        let combined = ViewProbe(VStack { Text(verbatim: "a") }.accessibilityElement(children: .combine))
        #expect(combined.attachments.contains { $0.behavior?.lowercased().contains("combine") == true })
        let plain = ViewProbe(VStack { Text(verbatim: "a") })
        #expect(!plain.attachments.contains { $0.behavior?.lowercased().contains("combine") == true })
    }

    @Test func seesAButtonItsRoleAndWhetherItIsDisabled() {
        let probe = ViewProbe(
            VStack {
                Button(role: .destructive) {} label: { Text(verbatim: "Delete") }
                Button {} label: { Text(verbatim: "Keep") }.disabled(true)
                Button {} label: { Text(verbatim: "Open") }
            }
        )
        let delete = probe.button(titled: "Delete")
        #expect(delete?.role == .destructive)
        #expect(delete?.isDisabled == false)
        #expect(probe.button(titled: "Keep")?.isDisabled == true)
        #expect(probe.button(titled: "Open")?.role == nil)
        #expect(probe.button(titled: "Open")?.isDisabled == false)
    }

    @Test func seesAnAppearActionAndRunsIt() {
        var appeared = 0
        let probe = ViewProbe(Text(verbatim: "x").onAppear { appeared += 1 })
        #expect(probe.appearActions.count == 1)
        probe.appearActions.first?()
        #expect(appeared == 1)
        #expect(ViewProbe(Text(verbatim: "x")).appearActions.isEmpty)
    }

    @Test func tellsTransitionsApart() {
        let fade = ViewProbe(Text(verbatim: "x").transition(.opacity)).transitions
        let none = ViewProbe(Text(verbatim: "x").transition(.identity)).transitions
        let slide = ViewProbe(Text(verbatim: "x").transition(.move(edge: .bottom))).transitions
        #expect(fade.count == 1 && none.count == 1 && slide.count == 1)
        #expect(fade != none && slide != none && slide != fade)
        #expect(ViewProbe(Text(verbatim: "x")).transitions.isEmpty)
    }

    @Test func onlyTheIsEnabledKeyCountsAsDisabled() {
        // `.scrollDisabled(true)` also writes a Bool environment key, through the same kind of modifier.
        let scrolled = ViewProbe(
            VStack { Button {} label: { Text(verbatim: "Open") } }.scrollDisabled(true)
        )
        #expect(scrolled.button(titled: "Open")?.isDisabled == false)
        let disabled = ViewProbe(VStack { Button {} label: { Text(verbatim: "Open") } }.disabled(true))
        #expect(disabled.button(titled: "Open")?.isDisabled == true)
    }

    @Test func seesRedactionAndHitTestingSettings() {
        let applied = ViewProbe(Text(verbatim: "x").redacted(reason: .placeholder).allowsHitTesting(false))
        #expect(applied.appliedRedactions.contains(.placeholder))
        #expect(applied.modifierDescriptions.contains { $0.contains("allowsHitTesting: false") })
        let off = ViewProbe(Text(verbatim: "x").redacted(reason: []).allowsHitTesting(true))
        #expect(!off.appliedRedactions.contains(.placeholder))
        #expect(!off.modifierDescriptions.contains { $0.contains("allowsHitTesting: false") })
        #expect(ViewProbe(Text(verbatim: "x")).appliedRedactions.isEmpty)
    }

    @Test func readsTextsLocalisedAndVerbatim() {
        let probe = ViewProbe(VStack { Text(verbatim: "Plain words"); Text("Key words") })
        #expect(probe.texts.contains("Plain words"))
        #expect(probe.texts.contains("Key words"))
    }
}
