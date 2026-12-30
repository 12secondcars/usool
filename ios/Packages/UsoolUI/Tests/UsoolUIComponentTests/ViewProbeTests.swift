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

    @Test func readsAStringOnChangeActionAndRunsIt() {
        var seen: [String] = []
        let probe = ViewProbe(Text(verbatim: "x").onChange(of: "a") { old, new in seen.append("\(old)>\(new)") })
        #expect(probe.stringChangeActions.count == 1)
        probe.stringChangeActions.forEach { $0("one", "two") }
        #expect(seen == ["one>two"])
        #expect(ViewProbe(Text(verbatim: "x")).stringChangeActions.isEmpty)
    }

    @Test func countsInstancesNotJustTypeNames() {
        let two = ViewProbe(VStack { Custom(withHeader: true); Custom(withHeader: false) })
        #expect(two.instanceCount(ofTypeEndingWith: "Custom") == 2)
        #expect(two.typeNames.filter { $0.hasSuffix("Custom") }.count == 1)  // the name alone would say "one"
        #expect(ViewProbe(Custom(withHeader: true)).instanceCount(ofTypeEndingWith: "Custom") == 1)
        #expect(ViewProbe(Text(verbatim: "x")).instanceCount(ofTypeEndingWith: "Custom") == 0)
    }

    @Test func tellsWhichAttachmentWrapsWhichViewType() {
        let hiddenSpinner = ViewProbe(ProgressView().accessibilityHidden(true))
        let wrapping = hiddenSpinner.attachments.filter { $0.containedTypes.contains { $0.contains("ProgressView") } }
        #expect(!wrapping.isEmpty && wrapping.allSatisfy { $0.isHidden == true })
        let shownSpinner = ViewProbe(ProgressView().accessibilityHidden(false))
        let shown = shownSpinner.attachments.filter { $0.containedTypes.contains { $0.contains("ProgressView") } }
        #expect(!shown.isEmpty && shown.allSatisfy { $0.isHidden == false })
        // Something else being hidden does not make the spinner hidden.
        let other = ViewProbe(VStack { ProgressView(); Text(verbatim: "x").accessibilityHidden(true) })
        #expect(!other.attachments.contains { $0.containedTypes.contains { $0.contains("ProgressView") } })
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

    // What `ViewReflection` (since deleted) read, absorbed so the kit keeps one reader (G2-44)

    @Test func readsAnAccessibilityValueAndHint() {
        let probe = ViewProbe(
            Text(verbatim: "Counter")
                .accessibilityValue(Text(verbatim: "3 of 5"))
                .accessibilityHint(Text(verbatim: "Double tap"))
        )
        #expect(probe.attachments.contains { $0.values == ["3 of 5"] })
        #expect(probe.attachments.contains { $0.hints == ["Double tap"] })
        // Positive control for the negative: nothing is reported when nothing is applied.
        let bare = ViewProbe(Text(verbatim: "Counter").accessibilityLabel(Text(verbatim: "Counter")))
        #expect(bare.attachments.allSatisfy { $0.values.isEmpty && $0.hints.isEmpty })
    }

    @Test func tellsWhetherAnAncestorHidesAnAttachmentAndWhetherATextIsReachable() {
        let probe = ViewProbe(
            VStack {
                Text(verbatim: "Hidden").accessibilityLabel(Text(verbatim: "inner"))
                Text(verbatim: "Reachable")
            }
            .accessibilityHidden(false)
            .accessibilityElement(children: .contain)
            .overlay(Text(verbatim: "Beside"))
        )
        #expect(probe.textLeaves.allSatisfy { !$0.isHiddenFromVoiceOver })
        // The overlay is walked too (it was not before G2-65, so this line asserted nothing about "Beside").
        #expect(probe.textLeaves.contains { $0.string == "Beside" && !$0.isHiddenFromVoiceOver })
        let hiding = ViewProbe(
            VStack {
                Text(verbatim: "Gone")
                Image(systemName: "star").accessibilityLabel(Text(verbatim: "inner"))
            }
            .accessibilityHidden(true)
        )
        #expect(hiding.textLeaves.contains { $0.string == "Gone" && $0.isHiddenFromVoiceOver })
        #expect(hiding.attachments.contains { $0.label == "inner" && $0.isHiddenByAncestor })
        // The hiding attachment itself is not hidden by an ancestor.
        #expect(hiding.attachments.contains { $0.isHidden == true && !$0.isHiddenByAncestor })
    }

    @Test func countsDisabledModifiersAndReadsValuesOfAType() {
        #expect(ViewProbe(Text(verbatim: "x").disabled(true)).disabledModifierCount == 1)
        #expect(ViewProbe(Text(verbatim: "x")).disabledModifierCount == 0)
        let shortcut = Button {} label: { Text(verbatim: "x") }.keyboardShortcut(.defaultAction)
        #expect(!ViewProbe.values(of: KeyboardShortcut.self, in: shortcut).isEmpty)
        let plain = Button {} label: { Text(verbatim: "x") }
        #expect(ViewProbe.values(of: KeyboardShortcut.self, in: plain).isEmpty)
        let stroked = Circle().stroke(Color.red, style: StrokeStyle(lineWidth: 2, lineCap: .butt))
        #expect(ViewProbe.values(of: StrokeStyle.self, in: stroked).first?.lineCap == .butt)
    }

    /// Positive control for every sort priority assertion: the probe finds a priority that is set, and none that is
    /// not, and an attachment that sets only a priority is not empty.
    @Test func findsASortPriority() {
        let ranked = ViewProbe(Color.clear.accessibilitySortPriority(3))
        #expect(ranked.attachments.compactMap(\.sortPriority) == [3])
        #expect(ranked.nonEmptyAttachments.count == 1)
        #expect(ViewProbe(Color.clear.accessibilityLabel("x")).attachments.compactMap(\.sortPriority).isEmpty)
        #expect(ViewProbe(Color.clear.accessibilitySortPriority(-2)).attachments.compactMap(\.sortPriority) == [-2])
        #expect(ViewProbe(Color.clear).nonEmptyAttachments.isEmpty)
    }

    @Test func readsTextsLocalisedAndVerbatim() {
        let probe = ViewProbe(VStack { Text(verbatim: "Plain words"); Text("Key words") })
        #expect(probe.texts.contains("Plain words"))
        #expect(probe.texts.contains("Key words"))
    }
}
