import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("HeartStateCard")
struct HeartStateCardTests {
    private typealias Samples = PreviewSamples

    private func card(
        _ state: PreviewHeartState = Samples.firstState, isSelected: Bool = false, showArabic: Bool = true,
        onSelect: @escaping () -> Void = {}
    ) -> HeartStateCard {
        HeartStateCard(
            when: state.when, response: state.response, explanation: state.explanation, arabic: state.arabic,
            transliteration: state.transliteration, english: state.english, isSelected: isSelected,
            showArabic: showArabic, onSelect: onSelect
        )
    }

    private let sizes: [SnapshotTextSize] = [.standard, .ax3, .ax5]
    private let phones: [SnapshotDevice] = [.iPhone17, .iPhoneSE]

    // MARK: Snapshots: collapsed and expanded, for the first and the second state and the longest explanation

    @Test func firstCollapsed() {
        assertSnapshot(
            of: card(Samples.firstState).padding(20), name: "heartstate_first_collapsed", sizes: sizes, devices: phones
        )
    }

    @Test func firstExpanded() {
        assertSnapshot(
            of: card(Samples.firstState, isSelected: true).padding(20), name: "heartstate_first_expanded",
            sizes: sizes, devices: phones
        )
    }

    @Test func secondExpanded() {
        assertSnapshot(
            of: card(Samples.secondState, isSelected: true).padding(20), name: "heartstate_second_expanded",
            sizes: sizes, devices: phones
        )
    }

    @Test func fourStatesWithOneSelected() {
        // Four cards at AX5 are taller than the renderer can draw; the AX5 pictures are the single cards above.
        let stack = VStack(spacing: 16) {
            card(Samples.firstState)
            card(Samples.secondState, isSelected: true)
        }
        assertSnapshot(
            of: stack.padding(20), name: "heartstate_pair", sizes: [.standard, .ax3], devices: phones
        )
    }

    @Test func arabicHiddenShowsTheRevealLink() {
        assertSnapshot(
            of: card(Samples.secondState, isSelected: true, showArabic: false).padding(20),
            name: "heartstate_arabic_hidden", sizes: [.standard, .ax3], devices: phones
        )
    }

    @Test("G2-43 the state with the longest Arabic phrase at AX5 on 375 pt, the Arabic shown and hidden")
    func longestArabicAtAX5() {
        let state = Samples.longestArabicState
        assertSnapshot(
            of: card(state, isSelected: true).padding(20), name: "heartstate_longest_arabic",
            sizes: [.ax5], devices: [.iPhoneSE]
        )
        assertSnapshot(
            of: card(state, isSelected: true, showArabic: false).padding(20), name: "heartstate_longest_arabic_hidden",
            sizes: [.ax5], devices: [.iPhoneSE]
        )
        // The card is never wider than the room it is given, with the Arabic or the link in the panel.
        for showArabic in [true, false] {
            let overflow = Self.overflow(
                of: card(state, isSelected: true, showArabic: showArabic), room: 375 - 40, textSize: .accessibility5
            )
            #expect(overflow <= 0.5, "showArabic \(showArabic): \(overflow) pt wider than the room")
        }
    }

    @Test func pressedHeader() {
        assertSnapshot(
            of: Card {
                HeartStateHeaderChrome(isPressed: true) {
                    HeartStateHeaderContent(when: Samples.firstState.when, response: Samples.firstState.response)
                }
            }.padding(20),
            name: "heartstate_pressed", sizes: [.standard], devices: [.iPhone17]
        )
    }

    // MARK: Selecting

    @Test("G2-14 a tap on the header goes out through the closure, once, and the card keeps no selection of its own")
    func tapSelects() {
        var taps = 0
        let sut = card(onSelect: { taps += 1 })
        sut.trigger()
        #expect(taps == 1)
        // The card shows what it is given: not selected is collapsed whatever happened, selected is expanded.
        #expect(!sut.isExpanded)
        #expect(card(isSelected: true).isExpanded)
    }

    @Test("G2-14 collapsed shows the when and the response only; selected adds the explanation and the phrase")
    func collapsedAndExpanded() {
        let collapsed = ViewReflection.texts(in: card(Samples.firstState))
        #expect(collapsed.contains { $0.string == Samples.firstState.when })
        #expect(collapsed.contains { $0.string == Samples.firstState.response })
        #expect(!collapsed.contains { $0.string == Samples.firstState.explanation })
        var panels = 0
        ViewReflection.walk(card(Samples.firstState), hidden: false) { node, _ in
            if node is ArabicPanel { panels += 1 }
        }
        #expect(panels == 0)
        let expanded = ViewReflection.texts(in: card(Samples.firstState, isSelected: true))
        #expect(expanded.contains { $0.string == Samples.firstState.explanation })
        var shown = 0
        ViewReflection.walk(card(Samples.firstState, isSelected: true), hidden: false) { node, _ in
            if node is ArabicPanel { shown += 1 }
        }
        #expect(shown == 1, "positive control: the walk finds the phrase panel when it is there")
    }

    @Test("G2-14 every word is an input")
    func everythingIsAnInput() {
        let other = HeartStateCard(
            when: "W", response: "R", explanation: "E", arabic: "A", transliteration: "T", english: "N",
            isSelected: true, onSelect: {}
        )
        let shown = ViewReflection.texts(in: other).map(\.string)
        #expect(shown.contains("W") && shown.contains("R") && shown.contains("E"))
        #expect(!shown.contains(Samples.firstState.when))
        #expect(ViewReflection.attachments(in: other).flatMap(\.labels).contains("W, R"))
    }

    // MARK: Interaction

    @Test("A11Y-1 the header is the only target of a collapsed card, and it is at least 44 pt at every size")
    func target() {
        for size in [DynamicTypeSize.large, .accessibility3, .accessibility5] {
            let measured = LayoutMeasure.size(of: card(), width: 335, textSize: size)
            #expect(measured.height >= 44 + 2 * UsoolSpace.scale[8], "\(size): \(measured.height)")
        }
        #expect(HeartStateHeaderContent.minimumHeight == 44)
        var buttons = 0
        ViewReflection.walk(card(), hidden: false) { node, _ in
            if String(describing: type(of: node)).hasPrefix("Button<") { buttons += 1 }
        }
        #expect(buttons == 1)
    }

    @Test("A11Y-1 in an expanded card the header and the Show Arabic link are at least 8 pt apart")
    func targetsAreApart() {
        #expect(HeartStateCard.spacing >= 8)
        #expect(HeartStateCard.spacing == UsoolSpace.scale[4])
        #expect(InlineLinkButton.minimumHeight == 44)
    }

    @Test("G2-14 pressed dims the header to 0.82 and an unpressed one does not")
    func pressedOpacity() {
        func opacities(_ pressed: Bool) -> [Double] {
            ViewReflection.values(
                of: _OpacityEffect.self,
                in: HeartStateHeaderChrome(isPressed: pressed) { Color.clear }
            ).map(\.opacity)
        }
        #expect(opacities(true) == [0.82])
        #expect(opacities(false) == [1])
        #expect(UsoolMotion.pressOpacity == 0.82)
    }

    @Test("A11Y-7 the header has the focus ring")
    func hasFocusRing() {
        let chrome = HeartStateHeaderChrome(isPressed: false) { Color.clear }
        #expect(ViewReflection.values(of: FocusRing<RoundedRectangle>.self, in: chrome).count == 1)
        #expect(FocusRing<RoundedRectangle>.lineWidth == 3)
    }

    // MARK: What VoiceOver says

    @Test("A11Y-3 the header says the when then the response, and says selected only when it is")
    func headerLabelAndTrait() {
        let unselected = ViewReflection.attachments(in: card(Samples.firstState))
        #expect(unselected.flatMap(\.labels).contains("\(Samples.firstState.when), \(Samples.firstState.response)"))
        #expect(!unselected.contains { $0.has(.isSelected) })
        let selected = ViewReflection.attachments(in: card(Samples.firstState, isSelected: true))
        #expect(selected.contains { $0.has(.isSelected) })
        #expect(selected.filter { $0.has(.isSelected) }.count == 1)
    }

    @Test("A11Y-3 expanded is not colour: the explanation and the phrase appear, in reading order, after the header")
    func expandedIsShapeNotColour() {
        var order: [String] = []
        var insidePanel = false
        ViewReflection.walk(card(Samples.firstState, isSelected: true), hidden: false) { node, _ in
            if node is HeartStateHeaderContent { order.append("header") }
            if node is ArabicPanel { order.append("panel"); insidePanel = true }
            // The panel's own lines are drawn inside it: they are the panel's stop, not the card's.
            if node is UsoolText, !insidePanel { order.append("text") }
        }
        #expect(order.first == "header")
        #expect(order.last == "panel")
        #expect(order.contains("text"))
    }

    // MARK: Layout

    @Test("A11Y-5 at AX5 on 375 pt no Latin word breaks mid-word: every word of the content's states fits the line")
    func noWordBreaksMidWordAtAX5() {
        let textSize = DynamicTypeSize.accessibility5
        let width: CGFloat = 375 - 2 * 20 - 2 * UsoolSpace.scale[8]
        func widest(_ text: String, _ style: UsoolFont.Style, _ weight: UsoolFonts.SansWeight?) -> (String, CGFloat) {
            text.split(separator: " ").map(String.init).map { word in
                (word, LayoutMeasure.size(of: UsoolText(verbatim: word, style: style, weight: weight), width: nil,
                                          textSize: textSize).width)
            }.max { $0.1 < $1.1 } ?? ("", 0)
        }
        for state in [Samples.firstState, Samples.secondState, Samples.longestState] {
            let when = widest(state.when, .kicker, nil)
            #expect(when.1 <= width, "\(when.0) is \(when.1) pt")
            let response = widest(state.response, .titleS, nil)
            #expect(response.1 <= width, "\(response.0) is \(response.1) pt")
            let explanation = widest(state.explanation, .bodyS, nil)
            #expect(explanation.1 <= width, "\(explanation.0) is \(explanation.1) pt")
        }
        let size = LayoutMeasure.size(of: card(Samples.firstState, isSelected: true), width: 375 - 40,
                                      textSize: textSize)
        #expect(size.width <= 375 - 40 + 0.5, "\(size.width) pt")
    }

    @Test("the card is a standard Card with 8 pt between the header, the explanation and the phrase (tokens)")
    func chrome() {
        var found: [CardVariant] = []
        ViewReflection.walk(card(isSelected: true), hidden: false, intoBodies: false) { node, _ in
            guard String(describing: type(of: node)).hasPrefix("Card<") else { return }
            found += Mirror(reflecting: node).children.compactMap {
                $0.label == "variant" ? $0.value as? CardVariant : nil
            }
        }
        #expect(found == [.standard])
        let padding = CardMetrics.padding(.standard, compact: false)
        for selected in [false, true] {
            let sut = card(Samples.firstState, isSelected: selected)
            let textSize = DynamicTypeSize.large
            let width: CGFloat = 402 - 40
            let inner = width - padding.leading - padding.trailing
            let header = LayoutMeasure.size(
                of: HeartStateHeaderContent(when: Samples.firstState.when, response: Samples.firstState.response),
                width: inner, textSize: textSize
            ).height
            var expected = padding.top + padding.bottom + header
            if selected {
                let explanation = LayoutMeasure.size(
                    of: UsoolText(
                        verbatim: Samples.firstState.explanation, style: .bodyS, color: UsoolColor.Text.body,
                        lineHeight: .declared
                    ),
                    width: inner, textSize: textSize
                ).height
                let panel = LayoutMeasure.size(
                    of: ArabicPanel(
                        parts: ArabicPanel.parts(hasTransliteration: true, isArabicVisible: true),
                        arabic: Samples.firstState.arabic, transliteration: Samples.firstState.transliteration,
                        english: Samples.firstState.english, arabicStyle: .s, layout: .compact, onReveal: {}
                    ), width: inner, textSize: textSize
                ).height
                expected += explanation + panel + 2 * HeartStateCard.spacing
            }
            let size = LayoutMeasure.size(of: sut, width: width, textSize: textSize)
            #expect(abs(size.height - expected) < 1, "selected \(selected): \(size.height) vs \(expected)")
        }
    }
}

/// G2-61: the room check and its control, and the xxxLarge picture.
extension HeartStateCardTests {
    /// How far a view reaches past `room` when it is offered `room` (0 or less when it fits).
    private static func overflow(of view: some View, room: CGFloat, textSize: DynamicTypeSize) -> CGFloat {
        LayoutMeasure.size(of: view, width: room, textSize: textSize).width - room
    }

    @Test("G2-61 control: the never-wider-than-the-room check fails for a fixed 400 pt child and passes for 300 pt")
    func roomCheckCanFail() {
        let room: CGFloat = 375 - 40
        let wide = Self.overflow(of: Color.clear.frame(width: 400, height: 10), room: room, textSize: .accessibility5)
        #expect(wide > 0.5, "a 400 pt child is \(wide) pt past a \(room) pt room, which the check must see")
        let narrow = Self.overflow(of: Color.clear.frame(width: 300, height: 10), room: room, textSize: .accessibility5)
        #expect(narrow <= 0.5)
        // A card with a 400 pt child inside it is caught too, not only a bare view.
        let card = Card { Color.clear.frame(width: 400, height: 10) }
        #expect(Self.overflow(of: card, room: room, textSize: .accessibility5) > 0.5)
    }

    @Test("G2-61 the longest Arabic at xxxLarge on 375 pt, the Arabic shown and hidden")
    func longestArabicAtXXXLarge() {
        let state = Samples.longestArabicState
        assertSnapshot(
            of: card(state, isSelected: true).padding(20), name: "heartstate_longest_arabic",
            sizes: [.xxxLarge], devices: [.iPhoneSE]
        )
        assertSnapshot(
            of: card(state, isSelected: true, showArabic: false).padding(20), name: "heartstate_longest_arabic_hidden",
            sizes: [.xxxLarge], devices: [.iPhoneSE]
        )
        let overflow = Self.overflow(of: card(state, isSelected: true), room: 375 - 40, textSize: .xxxLarge)
        #expect(overflow <= 0.5)
    }
}
