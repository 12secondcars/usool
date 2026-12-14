import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("ManualDial")
struct ManualDialTests {
    private let locale = Locale(identifier: "en_CA")

    private func dial(_ degrees: Double = 55, onChange: @escaping (Double) -> Void = { _ in }) -> ManualDial {
        ManualDial(degrees: degrees, onChange: onChange, drawsStaticSlider: true)
    }

    private func realDial(_ degrees: Double = 55) -> ManualDial {
        ManualDial(degrees: degrees, onChange: { _ in }, drawsStaticSlider: false)
    }

    @Test func atTheStartAndTheEndsAtDefaultAndAX3() {
        let states = VStack(spacing: 20) {
            dial(55)
            dial(0)
            dial(359)
        }
        .padding(20)
        assertSnapshot(of: states, name: "manualdial_values", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func disabled() {
        assertSnapshot(
            of: dial().disabled(true).padding(20), name: "manualdial_disabled", sizes: [.standard],
            devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test func atAX5() {
        assertSnapshot(
            of: dial().padding(20), name: "manualdial_ax5", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test("A11Y-5 a swipe up adds 5 degrees and a swipe down takes 5 away")
    func adjustableStep() {
        var received: [Double] = []
        let manual = dial(55, onChange: { received.append($0) })
        manual.adjust(.increment)
        manual.adjust(.decrement)
        #expect(received == [60, 50])
    }

    @Test("A11Y-5 the value stops at 0 and at 359; it does not wrap and does not report a change")
    func bounds() {
        var received: [Double] = []
        dial(359, onChange: { received.append($0) }).adjust(.increment)
        dial(0, onChange: { received.append($0) }).adjust(.decrement)
        #expect(received.isEmpty)
        #expect(ManualDial.adjusted(357, .increment) == 359)
        #expect(ManualDial.adjusted(3, .decrement) == 0)
    }

    @Test("A11Y-5 a disabled dial ignores the adjustable action")
    func disabledIgnoresAdjust() {
        var received: [Double] = []
        dial(55, onChange: { received.append($0) }).adjust(.increment, isEnabled: false)
        #expect(received.isEmpty)
    }

    @Test("A11Y-3 the label is the prompt and the value is the heading in degrees")
    func labelAndValue() {
        #expect(dial().labelText == "No compass here? Turn the dial to try it")
        #expect(dial(55).valueText(locale: locale) == "Facing 55 degrees")
        #expect(dial(0).valueText(locale: locale) == "Facing 0 degrees")
        #expect(dial(54.6).valueText(locale: locale) == "Facing 55 degrees")
    }

    @Test("A11Y-1 the real slider and the snapshot stand-in are the same height at default and AX3")
    func standInIsTheSameHeight() {
        for size in [DynamicTypeSize.large, .accessibility3] {
            let real = LayoutMeasure.size(of: realDial(), width: 335, textSize: size)
            let standIn = LayoutMeasure.size(of: dial(), width: 335, textSize: size)
            #expect(abs(real.height - standIn.height) <= 1, "\(size): \(real.height) vs \(standIn.height)")
        }
    }

    @Test("A11Y-1 the card leaves room for a 44 pt slider row")
    func rowHeight() {
        let real = LayoutMeasure.size(of: realDial(), width: 335)
        #expect(real.height >= 44 + 2 * ManualDialMetrics.verticalPadding)
    }

    @Test("A11Y-3 VoiceOver reaches one label and one value on the slider; the visible label is hidden from it")
    func oneLabelOneValue() {
        for view in [realDial(), dial()] {
            let attachments = ViewReflection.attachments(in: view)
            #expect(attachments.flatMap(\.labels) == ["No compass here? Turn the dial to try it"])
            #expect(attachments.flatMap(\.values) == ["Facing 55 degrees"])
            let reachable = ViewReflection.texts(in: view).filter { !$0.hiddenFromVoiceOver }
            #expect(!reachable.contains { $0.string == "No compass here? Turn the dial to try it" })
        }
    }

    @Test("A11Y-5 the slider carries an adjustable action, in the real control and in the stand-in")
    func hasAdjustableAction() {
        for view in [realDial(), dial()] {
            var names = Set<String>()
            func visit(_ value: Any, _ depth: Int) {
                guard depth < 14 else { return }
                names.insert(String(describing: type(of: value)))
                for child in Mirror(reflecting: value).children { visit(child.value, depth + 1) }
            }
            ViewReflection.walk(view, hidden: false) { node, _ in visit(node, 0) }
            #expect(names.contains("AccessibilityAdjustableAction"))
        }
    }

    @Test("G2-36 the slider's binding reports only real changes: setting the value it already has says nothing")
    func bindingReportsRealChangesOnly() {
        var received: [Double] = []
        let manual = dial(55, onChange: { received.append($0) })
        manual.binding.wrappedValue = 55
        #expect(received.isEmpty)
        manual.binding.wrappedValue = 56
        #expect(received == [56])
        #expect(manual.binding.wrappedValue == 55)
    }

    /// The opacity of every `.opacity(...)` the view attaches, in order.
    private func opacities(in view: some View) -> [Double] {
        ViewReflection.values(of: _OpacityEffect.self, in: view).map(\.opacity)
    }

    @Test("G2-36 disabled is dimmed once: the real slider shows the system's look and the card adds no opacity")
    func disabledIsDimmedOnce() {
        #expect(opacities(in: realDial().content(isEnabled: false)).isEmpty)
        #expect(opacities(in: realDial().content(isEnabled: true)).isEmpty)
        // The diagram has no system look to borrow, so it draws its own dimming, once.
        #expect(opacities(in: dial().content(isEnabled: false)) == [ManualDialMetrics.disabledOpacity])
        #expect(opacities(in: dial().content(isEnabled: true)) == [1])
        // Positive control: the same reader sees the opacity a disabled mini card applies.
        let mini = QiblahMiniCardBody(
            bearingDegrees: 54.6, direction: .northEast, distanceKm: 10_496, isPressed: false, isEnabled: false
        )
        #expect(opacities(in: mini) == [0.5])
    }

    @Test("G2-30 the real control is a system Slider, so it takes keyboard focus and Voice Control")
    func realControlIsASlider() {
        let sliders = ViewReflection.values(of: Slider<EmptyView, EmptyView>.self, in: realDial())
        #expect(sliders.count == 1)
        #expect(ViewReflection.values(of: Slider<EmptyView, EmptyView>.self, in: dial()).isEmpty)
    }
}
