import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("QiblahMiniCard")
struct QiblahMiniCardTests {
    private typealias Samples = PreviewSamples
    private let locale = Locale(identifier: "en_CA")

    private func card(onOpen: @escaping () -> Void = {}) -> QiblahMiniCard {
        QiblahMiniCard(
            bearingDegrees: Samples.qiblahBearing, direction: .northEast, distanceKm: Samples.qiblahDistanceKm,
            onOpen: onOpen
        )
    }

    private func body(isPressed: Bool = false, isEnabled: Bool = true) -> some View {
        QiblahMiniCardBody(
            bearingDegrees: Samples.qiblahBearing, direction: .northEast, distanceKm: Samples.qiblahDistanceKm,
            isPressed: isPressed, isEnabled: isEnabled
        )
    }

    /// Half of the 375 pt phone's content width, the narrowest the Prayer tab's two-column row makes it.
    private var halfWidth: CGFloat { 162 }

    @Test func fullWidthAtDefaultAndAX3() {
        assertSnapshot(of: card().padding(20), name: "qiblahmini_full", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func halfWidthAtDefaultAndAX3() {
        assertSnapshot(
            of: card().frame(width: halfWidth).padding(20), name: "qiblahmini_half", devices: [.iPhone17, .iPhoneSE]
        )
    }

    /// The narrow half of the 375 pt phone (162 pt) and of the 402 pt phone (176 pt) at the default text size.
    @Test func bothPhoneWidthsAtDefault() {
        assertSnapshot(
            of: card().frame(width: 162).padding(20), name: "qiblahmini_162", sizes: [.standard]
        )
        assertSnapshot(
            of: card().frame(width: 176).padding(20), name: "qiblahmini_176", sizes: [.standard]
        )
    }

    @Test func pressedAndDisabled() {
        let states = VStack(spacing: 20) {
            body(isPressed: true)
            body(isEnabled: false)
        }
        .padding(20)
        assertSnapshot(of: states, name: "qiblahmini_states", sizes: [.standard], devices: [.iPhone17, .iPhoneSE])
    }

    @Test func atAX5() {
        assertSnapshot(
            of: card().padding(20), name: "qiblahmini_ax5", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test("G2-11 the card shows the bearing, the compass point, the distance and the action, in the fixture's words")
    func texts() {
        let mini = card()
        #expect(mini.bearingText(locale: locale) == "54.6°")
        #expect(mini.directionText == "from north, NE")
        #expect(mini.distanceText(locale: locale) == "The Kaʿbah is 10,496 km away")
        #expect(mini.actionText == "Open the compass")
    }

    @Test("G2-30 a bearing that rounds to 360.0 shows and says 0.0")
    func bearingRoundingUp() {
        let wrapped = QiblahMiniCard(
            bearingDegrees: 359.96, direction: .north, distanceKm: Samples.qiblahDistanceKm, onOpen: {}
        )
        #expect(wrapped.bearingText(locale: locale) == "0.0°")
        #expect(wrapped.labelText(locale: locale).hasPrefix("Qiblah, 0.0 degrees from north, north."))
    }

    @Test("G2-11 a tap opens the compass")
    func tapOpens() {
        var opened = 0
        card(onOpen: { opened += 1 }).trigger()
        #expect(opened == 1)
    }


    @Test("A11Y-3 the card is one button: its label carries the numbers, its hint is the action, nothing is read twice")
    func accessibility() {
        let attachments = ViewReflection.attachments(in: card())
        #expect(attachments.flatMap(\.labels) == [
            "Qiblah, 54.6 degrees from north, north-east. The Kaʿbah is 10,496 km away",
        ])
        #expect(attachments.flatMap(\.hints) == ["Open the compass"])
    }

    @Test("A11Y-3 the mini dial and its N are hidden from VoiceOver")
    func dialIsHidden() {
        let mini = ViewReflection.texts(in: body()).filter { $0.string == "N" }
        #expect(mini.count == 1)
        #expect(mini.allSatisfy { $0.hiddenFromVoiceOver })
    }

    @Test("A11Y-7 Voice Control and Full Keyboard Access can say what the button shows: Open the compass")
    func inputLabels() {
        // SwiftUI stores input labels as an optional array of `Text` under this entry; the hint is the non-optional one.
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
        #expect(found.contains("Open the compass"))
    }

    @Test("G2-30 the dial sits beside the number at both phone widths: the card is not a dial's height taller")
    func dialBesideTheNumber() {
        let narrow = LayoutMeasure.size(of: body(), width: 162)
        let wide = LayoutMeasure.size(of: body(), width: 176)
        #expect(abs(narrow.height - wide.height) < 30, "162 pt: \(narrow.height), 176 pt: \(wide.height)")
        let stacked = LayoutMeasure.size(of: body(), width: 162, textSize: .accessibility1)
        let besideAtAX1 = LayoutMeasure.size(of: body(), width: 162, textSize: .xxxLarge)
        #expect(stacked.height - besideAtAX1.height >= QiblahMiniDialGeometry.size, "the dial stacks from AX1")
    }

    @Test("G2-30 the mini dial is 44 pt, the frame's size")
    func dialSize() {
        let size = LayoutMeasure.size(of: QiblahMiniDial(bearingDegrees: Samples.qiblahBearing), width: nil)
        #expect(size == CGSize(width: 44, height: 44))
    }

    @Test("G2-30 the N is drawn above the needle, so the needle never covers it")
    func letterIsAboveTheNeedle() {
        var order: [String] = []
        ViewReflection.walk(QiblahMiniDial(bearingDegrees: 0), hidden: false) { node, _ in
            let name = String(describing: type(of: node))
            if name.hasPrefix("Canvas") { order.append("needle") }
            if node is Text { order.append("letter") }
        }
        let letter = order.firstIndex(of: "letter")
        let needle = order.firstIndex(of: "needle")
        #expect(letter != nil && needle != nil)
        #expect((letter ?? 0) > (needle ?? Int.max))
    }
}
