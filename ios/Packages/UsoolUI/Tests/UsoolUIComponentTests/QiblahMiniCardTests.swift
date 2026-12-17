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

    /// The 402 pt phone's half (176 pt) at the default text size. The 375 pt phone's half (162 pt) is
    /// `qiblahmini_half_default`, so it has no second baseline.
    @Test func halfOfThe402PhoneAtDefault() {
        assertSnapshot(
            of: card().frame(width: 176).padding(20), name: "qiblahmini_176", sizes: [.standard]
        )
    }

    /// docs/13 §4.3 QB-10 (Jakarta, 295.2 degrees) in the half-width card of the 375 pt phone (162 pt, 130 pt inside
    /// the padding). The number is measured on one line at the text size; the room it gets is what the layout leaves
    /// it, beside the dial or, when the layout stacks, the whole width. It must fit that room, or it would break in
    /// the middle.
    @Test(
        "G2-36 the bearing stays on one line in the half-width card at the biggest non-accessibility sizes",
        arguments: [DynamicTypeSize.xxLarge, .xxxLarge]
    )
    func threeDigitBearingStaysOnOneLine(size: DynamicTypeSize) {
        let number = LayoutMeasure.size(
            of: UsoolText(
                verbatim: QiblahMiniCardBody.bearingText(Samples.qiblahBearingJakarta, locale: locale),
                style: .titleS, weight: .extrabold
            )
            .fixedSize(),
            width: nil, textSize: size
        )
        let inner = 162 - 2 * CardVariant.standard.padding
        let dial = QiblahMiniDialGeometry.size
        let spacing = UsoolSpace.scale[5]
        let stacks = QiblahMiniBearingLayout.stacks(
            dialWidth: dial, spacing: spacing, probeWidth: number.width, available: inner, alwaysStacked: false
        )
        let room = stacks ? inner : inner - dial - spacing
        #expect(number.width <= room, "\(size): \(number.width) pt in \(room) pt")
    }

    @Test("G2-36 control: beside the dial, at xxxLarge, the three-digit number would not fit; so the layout stacks")
    func besideTheDialItDoesNotFit() {
        let number = LayoutMeasure.size(
            of: UsoolText(
                verbatim: QiblahMiniCardBody.bearingText(Samples.qiblahBearingJakarta, locale: locale),
                style: .titleS, weight: .extrabold
            )
            .fixedSize(),
            width: nil, textSize: .xxxLarge
        )
        let inner = 162 - 2 * CardVariant.standard.padding
        let beside = inner - QiblahMiniDialGeometry.size - UsoolSpace.scale[5]
        #expect(number.width > beside, "\(number.width) pt would have fitted in \(beside) pt")
    }

    @Test("G2-36 the layout puts the dial beside the text when the number fits, above it when it does not")
    func layoutChoosesByTheNumber() {
        func arranged(probeWidth: CGFloat, alwaysStacked: Bool = false, width: CGFloat) -> CGSize {
            let layout = QiblahMiniBearingLayout(spacing: 10, stackedSpacing: 8, alwaysStacked: alwaysStacked)
            return LayoutMeasure.size(
                of: layout {
                    Color.clear.frame(width: 44, height: 44)
                    Color.clear.frame(minWidth: 0, maxWidth: .infinity, minHeight: 30, maxHeight: 30)
                    Color.clear.frame(width: probeWidth, height: 1)
                        .layoutValue(key: QiblahStatsProbeKey.self, value: true)
                },
                width: width
            )
        }
        let beside = arranged(probeWidth: 60, width: 130)
        let tooWide = arranged(probeWidth: 90, width: 130)
        let forced = arranged(probeWidth: 10, alwaysStacked: true, width: 300)
        #expect(abs(beside.height - 44) < 0.5, "fits: beside, as tall as the dial: \(beside)")
        #expect(abs(tooWide.height - 82) < 0.5, "does not fit: dial above the text: \(tooWide)")
        #expect(abs(forced.height - 82) < 0.5, "forced: \(forced)")
    }

    private func jakartaBody() -> QiblahMiniCardBody {
        QiblahMiniCardBody(
            bearingDegrees: Samples.qiblahBearingJakarta, direction: .northWest,
            distanceKm: Samples.qiblahDistanceKmJakarta, isPressed: false, isEnabled: true
        )
    }

    /// Where the dial (its green-tint disc) and the bearing number (the only black text on the card) were drawn.
    private func placement(of view: some View) throws -> (dial: CGRect, number: CGRect) {
        let pixels = try #require(RenderedPixels(
            SnapshotRenderer.render(view.frame(width: 162).padding(20).dynamicTypeSize(.xxxLarge))
        ))
        let dial = try #require(pixels.solidBounds(of: UsoolColor.Surface.greenTint, minimumRun: 20))
        let number = try #require(pixels.bounds { $0.allSatisfy { $0 < 60 } })
        return (dial, number)
    }

    @Test("G2-41 QB-10: the real card, at xxxLarge in 162 pt, is stacked, with the dial above the number")
    func threeDigitCardIsStacked() throws {
        let tall = LayoutMeasure.size(of: jakartaBody(), width: 162, textSize: .xxxLarge).height
        let fixture = LayoutMeasure.size(of: body(), width: 162, textSize: .xxxLarge).height
        // Not a whole dial taller: stacked, the text gets the full width and wraps less, which gives some of it back.
        #expect(tall > fixture, "\(tall) pt against \(fixture) pt")
        // Placement, not only size: the dial sits above the number, and the number starts at the dial's left edge.
        let stacked = try placement(of: jakartaBody())
        #expect(stacked.dial.maxY <= stacked.number.minY + 1, "dial \(stacked.dial), number \(stacked.number)")
        #expect(abs(stacked.dial.minX - stacked.number.minX) < 6, "dial \(stacked.dial), number \(stacked.number)")
        // Control: the 54.6 degree card, which fits beside the dial, is drawn with the number beside the dial.
        let beside = try placement(of: body())
        #expect(beside.number.minY < beside.dial.maxY, "dial \(beside.dial), number \(beside.number)")
        #expect(beside.number.minX > beside.dial.maxX, "dial \(beside.dial), number \(beside.number)")
    }

    @Test("G2-41 the distance is one unit: no line break between the number and km")
    func distanceDoesNotBreak() {
        let text = QiblahMiniCardBody.distanceText(Samples.qiblahDistanceKmJakarta, locale: locale)
        let scalars = Array(text.unicodeScalars)
        let unit = Array(" km".unicodeScalars).dropFirst()
        let unitStart = scalars.indices.first { index in
            scalars[index...].starts(with: unit) && index > 0 && scalars[index - 1].properties.isWhitespace
        }
        let gap = unitStart.map { scalars[$0 - 1] }
        // A no-break space (U+00A0) or a narrow one (U+202F): a line may not break at either.
        #expect(gap == "\u{00A0}" || gap == "\u{202F}", "the gap before km is \(String(describing: gap)) in \(text)")
        // Control: the sentence around it does break at ordinary spaces.
        #expect(scalars.contains(" "))
    }

    @Test("G2-36 the three-digit card at 162 pt, on the 375 pt phone")
    func threeDigitSnapshots() {
        let jakarta = QiblahMiniCard(
            bearingDegrees: Samples.qiblahBearingJakarta, direction: .northWest,
            distanceKm: Samples.qiblahDistanceKmJakarta, onOpen: {}
        )
        assertSnapshot(
            of: jakarta.frame(width: 162).padding(20), name: "qiblahmini_jakarta", sizes: [.standard],
            devices: [.iPhoneSE]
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
        #expect(mini.distanceText(locale: locale) == "The Kaʿbah is 10,496\u{00A0}km away")
        #expect(mini.actionText == "Open the compass")
    }

    @Test("G2-36 the two parts of the spoken sentence are joined by a UsoolUI catalog key, not by code")
    func spokenSentenceJoinIsACatalogKey() throws {
        let catalog = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Sources/UsoolUI/Resources/Localizable.xcstrings")
        let root = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: catalog)) as? [String: Any])
        let strings = try #require(root["strings"] as? [String: Any])
        #expect(strings["QiblahMiniCard.spoken"] != nil)
        #expect(strings["no such key, a control for this reader"] == nil)
        let sentence = "Qiblah, 54.6 degrees from north, north-east. The Kaʿbah is 10,496\u{00A0}km away"
        #expect(card().labelText(locale: locale) == sentence)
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
            "Qiblah, 54.6 degrees from north, north-east. The Kaʿbah is 10,496\u{00A0}km away",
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
        // SwiftUI stores input labels as an optional array of `Text` under this entry; the hint is not optional.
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
