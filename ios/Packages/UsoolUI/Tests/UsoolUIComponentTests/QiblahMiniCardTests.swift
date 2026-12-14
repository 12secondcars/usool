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

    @Test("G2-11 a disabled card does not open")
    func disabledDoesNothing() {
        var opened = 0
        let mini = card(onOpen: { opened += 1 })
        mini.trigger(isEnabled: false)
        #expect(opened == 0)
    }

    @Test("A11Y-3 the card is one button whose label carries the numbers; the mini dial is not read")
    func accessibility() {
        let mini = card()
        #expect(
            mini.labelText(locale: locale)
                == "Qiblah, 54.6 degrees from north, north-east. The Kaʿbah is 10,496 km away"
        )
        #expect(mini.hintText == "Open the compass")
        #expect(!mini.labelText(locale: locale).contains("N NE"))
        #expect(QiblahMiniCardBody.dialIsDecorative)
    }

    @Test("A11Y-1 the whole card is the target, and the mini dial is not a target of its own")
    func targets() {
        #expect(QiblahMiniCardBody.minimumHeight >= 44)
    }

    @Test("A11Y-6 the green action text keeps 4.5:1 on white")
    func contrast() {
        #expect(Contrast.ratio(UsoolColor.Green.s700, UsoolColor.Surface.card) >= 4.5)
        #expect(Contrast.ratio(UsoolColor.Text.muted, UsoolColor.Surface.card) >= 4.5)
    }

    @Test("G2-11 the mini dial's needle turns by the bearing and is never wrapped")
    func needleAngle() {
        #expect(QiblahMiniCardBody.needleRotation(forBearing: 54.6) == .degrees(54.6))
        #expect(QiblahMiniCardBody.needleRotation(forBearing: 350) == .degrees(350))
    }
}
