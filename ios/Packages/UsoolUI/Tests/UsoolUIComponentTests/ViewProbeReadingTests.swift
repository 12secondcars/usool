import SwiftUI
import Testing
@testable import UsoolUI

/// Controls for what `ViewProbe` absorbed from `ViewReflection` (lane B's reader, G2-33; deleted in G2-69): a static
/// `walk(visit:)`, `labels`, `has(_:)`, `nonEmptyAttachments` and the typed `values(of:in:)`. Each finding is
/// shown present on a view that has it and absent on one that does not. Also the overlay and background walk.
@MainActor
@Suite("ViewProbe, walking and reading")
struct ViewProbeReadingTests {
    private struct Custom: View {
        var body: some View {
            VStack {
                Button {} label: { Color.clear }
                    .accessibilityLabel(Text(verbatim: "Label"))
                    .accessibilityValue(Text(verbatim: "Value"))
                    .accessibilityHint(Text(verbatim: "Hint"))
                    .accessibilityAddTraits(.isSelected)
                Text(verbatim: "Quiet").accessibilityHidden(true)
                Text(verbatim: "Loud")
                HStack { Text(verbatim: "Inside") }.accessibilityHidden(true)
            }
        }
    }

    // labels, values, hints and traits

    @Test func findsLabelValueHintAndTraitsOnAView() {
        let probe = ViewProbe(Custom())
        #expect(probe.labels == ["Label"])
        #expect(probe.attachments.contains { $0.values == ["Value"] })
        #expect(probe.attachments.contains { $0.hints == ["Hint"] })
        #expect(probe.has(.isSelected))
        #expect(!probe.has(.isHeader))
    }

    @Test func hasAskedOfAnAttachmentNeedsEveryTraitAskedFor() throws {
        let probe = ViewProbe(Text(verbatim: "x").accessibilityAddTraits([.isHeader, .isButton]))
        let attachment = try #require(probe.nonEmptyAttachments.first)
        #expect(attachment.has(.isHeader) && attachment.has(.isButton))
        #expect(attachment.has([.isHeader, .isButton]))
        #expect(!attachment.has([.isHeader, .isSelected]))
        #expect(!attachment.has(.isSelected))
        // A trait the probe has no name for is still read (`traits` only names a few).
        let unnamed = ViewProbe(Text(verbatim: "x").accessibilityAddTraits(.isSearchField))
        #expect(unnamed.has(.isSearchField))
        #expect(!unnamed.has(.isHeader))
    }

    @Test func traitsAreDistinct() {
        let selected = ViewProbe(Text(verbatim: "x").accessibilityAddTraits(.isSelected))
        let header = ViewProbe(Text(verbatim: "x").accessibilityAddTraits(.isHeader))
        #expect(selected.has(.isSelected) && !selected.has(.isHeader))
        #expect(header.has(.isHeader) && !header.has(.isSelected))
    }

    @Test func aViewWithNoModifiersAppliesNothing() {
        let plain = VStack { Text(verbatim: "a"); Button {} label: { Color.clear } }
        let probe = ViewProbe(plain)
        #expect(probe.nonEmptyAttachments.isEmpty)
        #expect(probe.labels.isEmpty)
        #expect(!probe.has(.isHeader))
        #expect(probe.textLeaves.allSatisfy { !$0.isHiddenFromVoiceOver })
        // Control: the same finding is not empty once a modifier is applied.
        #expect(!ViewProbe(Color.clear.accessibilityLabel(Text(verbatim: "b"))).nonEmptyAttachments.isEmpty)
        #expect(!ViewProbe(Text(verbatim: "a").accessibilityHidden(true)).nonEmptyAttachments.isEmpty)
    }

    // The static walk

    private func visited(_ view: some View) -> [(text: String, hidden: Bool)] {
        var found: [(text: String, hidden: Bool)] = []
        ViewProbe.walk(view) { node, hidden in
            if let text = node as? Text { found.append((ViewProbe.firstString(in: text) ?? "", hidden)) }
        }
        return found
    }

    @Test func theStaticWalkTellsHiddenTextAndTextInsideAHiddenAncestor() {
        let texts = visited(Custom())
        #expect(texts.first { $0.text == "Quiet" }?.hidden == true)
        #expect(texts.first { $0.text == "Loud" }?.hidden == false)
        #expect(texts.first { $0.text == "Inside" }?.hidden == true)
    }

    private struct Inner: View {
        var body: some View { Text(verbatim: "Deep") }
    }

    private struct Outer: View {
        var body: some View { VStack { Text(verbatim: "Shallow"); Inner() } }
    }

    @Test func theStaticWalkStopsAtTheFirstBodyOnlyWhenAsked() {
        func seen(intoBodies: Bool) -> [String] {
            var found: [String] = []
            ViewProbe.walk(Outer(), intoBodies: intoBodies) { node, _ in
                if let text = node as? Text { found.append(ViewProbe.firstString(in: text) ?? "") }
            }
            return found
        }
        #expect(seen(intoBodies: true) == ["Shallow", "Deep"])
        #expect(seen(intoBodies: false) == ["Shallow"])
    }

    @Test func theStaticWalkVisitsModifiers() {
        var modifiers: [String] = []
        ViewProbe.walk(Custom()) { node, _ in
            let name = String(reflecting: type(of: node))
            if name.hasSuffix("AccessibilityAttachmentModifier") { modifiers.append(name) }
        }
        #expect(!modifiers.isEmpty)
    }

    // Overlay and background content

    @Test func overlayAndBackgroundContentIsWalked() {
        let probe = ViewProbe(
            Text(verbatim: "Base")
                .overlay(alignment: .top) { Text(verbatim: "Over") }
                .background(alignment: .bottom) { Text(verbatim: "Under") }
        )
        #expect(probe.texts.contains("Base"))
        #expect(probe.texts.contains("Over"))
        #expect(probe.texts.contains("Under"))
        // Control: a view with neither reports only its own text.
        #expect(ViewProbe(Text(verbatim: "Base")).texts == ["Base"])
        // The static walk reaches them too.
        let found = visited(Text(verbatim: "Base").overlay { Text(verbatim: "Over") })
        #expect(found.map(\.text) == ["Base", "Over"])
    }

    @Test func anAncestorsHidingReachesItsOverlayButASiblingsDoesNot() {
        let hiddenAbove = ViewProbe(Text(verbatim: "Base").overlay { Text(verbatim: "Over") }.accessibilityHidden(true))
        #expect(hiddenAbove.textLeaves.allSatisfy { $0.isHiddenFromVoiceOver })
        let hiddenBelow = ViewProbe(Text(verbatim: "Base").accessibilityHidden(true).overlay { Text(verbatim: "Over") })
        #expect(hiddenBelow.textLeaves.first { $0.string == "Base" }?.isHiddenFromVoiceOver == true)
        #expect(hiddenBelow.textLeaves.first { $0.string == "Over" }?.isHiddenFromVoiceOver == false)
    }

    @Test func anImageInAnOverlayIsCounted() {
        #expect(ViewProbe(Color.clear.overlay { Image(systemName: "star") }).imageCount == 1)
        #expect(ViewProbe(Color.clear).imageCount == 0)
    }

    // Typed values: the modifier settings lane B's tests read

    @Test func valuesOfATypeFindPaddingOpacityAndFocusRingSettings() {
        let padded = ViewProbe.values(of: _PaddingLayout.self, in: Text(verbatim: "x").padding(.horizontal, 7))
        #expect(padded.count == 1)
        #expect(padded.first?.insets?.leading == 7)
        #expect(ViewProbe.values(of: _PaddingLayout.self, in: Text(verbatim: "x")).isEmpty)

        let faded = ViewProbe.values(of: _OpacityEffect.self, in: Text(verbatim: "x").opacity(0.25))
        #expect(faded.map(\.opacity) == [0.25])
        #expect(ViewProbe.values(of: _OpacityEffect.self, in: Text(verbatim: "x")).isEmpty)

        let ringed = Color.clear.modifier(FocusRing(shape: Circle()))
        #expect(ViewProbe.values(of: FocusRing<Circle>.self, in: ringed).count == 1)
        // A ring of another shape is another type: it is not counted as this one.
        #expect(ViewProbe.values(of: FocusRing<Capsule>.self, in: ringed).isEmpty)
        #expect(ViewProbe.values(of: FocusRing<Circle>.self, in: Color.clear).isEmpty)
    }

    @Test func valuesOfATypeStopAtTheFirstBodyOnlyWhenAsked() {
        let outer = Outer()
        #expect(ViewProbe.values(of: Text.self, in: outer).count == 2)
        #expect(ViewProbe.values(of: Text.self, in: outer, intoBodies: false).count == 1)
    }
}
