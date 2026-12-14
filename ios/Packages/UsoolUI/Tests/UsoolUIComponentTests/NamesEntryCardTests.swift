import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("NamesEntryCard")
struct NamesEntryCardTests {
    private typealias Samples = PreviewSamples

    private func card(onOpen: @escaping () -> Void = {}) -> NamesEntryCard {
        NamesEntryCard(
            arabic: Samples.namesEntryArabic, title: Samples.namesEntryTitle, caption: Samples.namesEntryCaption,
            onOpen: onOpen
        )
    }

    private func content() -> NamesEntryCardContent {
        NamesEntryCardContent(
            arabic: Samples.namesEntryArabic, title: Samples.namesEntryTitle, caption: Samples.namesEntryCaption
        )
    }

    @Test func defaultAX3AndAX5() {
        assertSnapshot(
            of: NamesEntryCardChrome(isPressed: false) { content() }.padding(20), name: "namesentrycard",
            sizes: [.standard, .ax3, .ax5], devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test func pressed() {
        assertSnapshot(
            of: NamesEntryCardChrome(isPressed: true) { content() }.padding(20), name: "namesentrycard_pressed",
            sizes: [.standard], devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test("G2-13 the whole card is one button; a tap opens the Names")
    func tapOpens() {
        var opened = 0
        card(onOpen: { opened += 1 }).trigger()
        #expect(opened == 1)
        let buttons = ViewReflection.values(of: Button<NamesEntryCardContent>.self, in: card())
        #expect(buttons.count == 1)
    }

    @Test("G2-13 pressed dims to 0.82 and an unpressed card does not")
    func pressedOpacity() {
        func opacities(_ pressed: Bool) -> [Double] {
            ViewReflection.values(of: _OpacityEffect.self, in: NamesEntryCardChrome(isPressed: pressed) { content() })
                .map(\.opacity)
        }
        #expect(opacities(true) == [0.82])
        #expect(opacities(false) == [1])
        #expect(UsoolMotion.pressOpacity == 0.82)
    }

    @Test("A11Y-7 the card has the focus ring")
    func hasFocusRing() {
        let chrome = NamesEntryCardChrome(isPressed: false) { content() }
        let rings = ViewReflection.values(of: FocusRing<RoundedRectangle>.self, in: chrome)
        #expect(rings.count == 1)
        #expect(FocusRing<RoundedRectangle>.lineWidth == 3)
    }

    @Test("A11Y-1 the target is at least 44 pt tall at every size")
    func target() {
        for size in [DynamicTypeSize.large, .accessibility3, .accessibility5] {
            let measured = LayoutMeasure.size(of: card(), width: 335, textSize: size)
            #expect(measured.height >= 44, "\(size): \(measured.height)")
        }
        #expect(NamesEntryCardContent.minimumHeight == 44)
    }

    @Test("A11Y-3 VoiceOver reads the Arabic in the Arabic voice, then the title, then the line; the chevron is hidden")
    func readingOrder() {
        var order: [String] = []
        ViewReflection.walk(card(), hidden: false) { node, hidden in
            if node is ArabicText { order.append("arabic") }
            if node is UsoolText { order.append("text") }
            if node is Image { order.append(hidden ? "chevron hidden" : "chevron") }
        }
        #expect(order == ["arabic", "text", "text", "chevron hidden"], "\(order)")
        // The Arabic run is an attributed string, so its leaf reads as the font name; the Latin lines are plain.
        let texts = ViewReflection.texts(in: card()).map(\.string)
            .filter { !$0.isEmpty && $0 != "Amiri-Regular" }
        #expect(texts == [Samples.namesEntryTitle, Samples.namesEntryCaption])
    }

    @Test("A11Y-7 Voice Control and Full Keyboard Access say the title")
    func inputLabels() {
        func strings(in node: Any) -> [String] {
            if let string = node as? String { return [string] }
            return Mirror(reflecting: node).children.flatMap { strings(in: $0.value) }
        }
        var found: [String] = []
        func visit(_ value: Any, _ depth: Int) {
            guard depth < 14 else { return }
            if String(describing: type(of: value)) == "AccessibilityPropertiesEntry<Optional<Array<Text>>>" {
                found += Mirror(reflecting: value).children.flatMap { strings(in: $0.value) }
            }
            for child in Mirror(reflecting: value).children { visit(child.value, depth + 1) }
        }
        ViewReflection.walk(card(), hidden: false) { node, _ in visit(node, 0) }
        #expect(found.contains(Samples.namesEntryTitle))
    }

    @Test("G2-13 the Arabic is the Name of God from the content, in ArabicText, in the 26 pt style")
    func arabic() {
        let arabics = ViewReflection.values(of: ArabicText.self, in: card())
        #expect(arabics.count == 1)
        #expect(arabics.first?.baseLineSpacing == UsoolFont.arabicLineSpacing(.quran))
        #expect(UsoolFont.ArabicStyle.quran.size == 26)
    }

    @Test("G2-13 at AX5 on the 375 pt phone no Latin word of the title or the line is wider than its line")
    func noWordBreaksAtAX5() {
        // 335 wide (375 less 20 each side), less 16 of padding each side; from AX1 the text has the whole width.
        let line = 335 - 2 * UsoolSpace.scale[8]
        func width(_ text: String, _ style: UsoolFont.Style, _ weight: UsoolFonts.SansWeight?) -> CGFloat {
            LayoutMeasure.size(
                of: UsoolText(verbatim: text, style: style, weight: weight).fixedSize(), width: nil,
                textSize: .accessibility5
            ).width
        }
        for piece in Samples.namesEntryTitle.split(separator: " ") {
            #expect(width(String(piece), .bodyL, .extrabold) <= line, "title word \(piece)")
        }
        for piece in Samples.namesEntryCaption.split(separator: " ") {
            #expect(width(String(piece), .captionS, .regular) <= line, "caption word \(piece)")
        }
        #expect(width(String(repeating: "W", count: 20), .bodyL, .extrabold) > line, "control")
    }

    @Test("G2-13 the Arabic goes above the text from the accessibility sizes")
    func stacking() {
        #expect(!NamesEntryCardContent.stacksArabic(for: .xxxLarge))
        #expect(NamesEntryCardContent.stacksArabic(for: .accessibility1))
    }
}
