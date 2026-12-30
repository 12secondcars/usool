import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("PlacePicker")
struct PlacePickerTests {
    private typealias Samples = PreviewSamples

    private static var copy: PlacePicker.Copy {
        PlacePicker.Copy(
            fieldLabel: Samples.resource(Samples.placeFieldLabel), noResults: Samples.resource(Samples.placeNoResults),
            errorMessage: Samples.resource(Samples.placeError), retryTitle: Samples.resource(Samples.placeRetry)
        )
    }

    private static func suggestion(_ number: Int) -> PlaceSuggestion {
        PlaceSuggestion(
            id: "opaque-\(number)", title: "\(Samples.syntheticCityTitle) \(number)",
            subtitle: Samples.syntheticCitySubtitle
        )
    }

    private static let three = (1...3).map { suggestion($0) }

    private func face(
        query: String = "", state: PlacePicker.State, pressedRow: Int? = nil, enabled: Bool = true
    ) -> some View {
        PlacePickerFace(
            query: query, state: state, copy: Self.copy, pressedRow: pressedRow, isEnabled: enabled
        )
        .padding(20)
    }

    private func picker(
        state: PlacePicker.State, enabled: Bool = true, onSelect: @escaping (PlaceSuggestion) -> Void = { _ in },
        onRetry: @escaping () -> Void = {}
    ) -> PlacePicker {
        PlacePicker(
            query: .constant("Cit"), state: state, copy: Self.copy, isEnabled: enabled, onSelect: onSelect,
            onRetry: onRetry
        )
    }

    // Snapshots (the field is a stand-in: ImageRenderer cannot draw a TextField)

    @Test func everyStateAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: face(state: .idle), name: "placepicker_empty", devices: [.iPhone17, .iPhoneSE])
        assertSnapshot(
            of: face(query: "Cit", state: .searching), name: "placepicker_searching", devices: [.iPhone17, .iPhoneSE]
        )
        assertSnapshot(
            of: face(query: "Cit", state: .results(Self.three)), name: "placepicker_results",
            devices: [.iPhone17, .iPhoneSE]
        )
        assertSnapshot(
            of: face(query: "Cit", state: .noResults), name: "placepicker_noresults", devices: [.iPhone17, .iPhoneSE]
        )
        assertSnapshot(
            of: face(query: "Cit", state: .failed), name: "placepicker_error", devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test func everyStateHoldsAtAX5OnBothWidths() {
        let devices: [SnapshotDevice] = [.iPhone17, .iPhoneSE]
        assertSnapshot(of: face(state: .idle), name: "placepicker_empty", sizes: [.ax5], devices: devices)
        assertSnapshot(
            of: face(query: "Cit", state: .results(Self.three)), name: "placepicker_results", sizes: [.ax5],
            devices: devices
        )
        assertSnapshot(
            of: face(query: "Cit", state: .noResults), name: "placepicker_noresults", sizes: [.ax5], devices: devices
        )
        assertSnapshot(
            of: face(query: "Cit", state: .failed), name: "placepicker_error", sizes: [.ax5], devices: devices
        )
    }

    @Test func pressedRowAndDisabledPickerAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(
            of: face(query: "Cit", state: .results(Self.three), pressedRow: 1), name: "placepicker_pressed",
            devices: [.iPhone17, .iPhoneSE]
        )
        assertSnapshot(
            of: face(query: "Cit", state: .results(Self.three), enabled: false), name: "placepicker_disabled",
            devices: [.iPhone17, .iPhoneSE]
        )
    }

    // The field: one hidden line reserves its height, the box has no inset, and the stand-in matches the real field

    private func fieldLayout<Field: View>(@ViewBuilder _ field: () -> Field) -> some View {
        PlacePickerLayout(copy: Self.copy, state: PlacePicker.State.idle, rows: [EmptyView]()) {
            field()
        } indicator: { EmptyView() } failure: { EmptyView() }
    }

    @Test func theStandInFieldIsAsTallAsTheRealOneAtDefaultAX3AndAX5() {
        for size in SnapshotTextSize.allCases {
            let real = fieldLayout { PlacePickerField(label: "Choose a city", text: .constant(""), isEnabled: true) }
            let standIn = fieldLayout { PlacePickerStaticField(text: "", isEnabled: true) }
            // Measure in a real window when the test host has one. Found on the iPhone 17 simulator: the test host has
            // no window scene, so `sizeInWindow` returns nil and the (unwindowed) hosting controller is what measures.
            let realSize = HostedSize.sizeInWindow(of: real, width: 402, textSize: size)
            let standInSize = HostedSize.sizeInWindow(of: standIn, width: 402, textSize: size)
            let (realHeight, standInHeight) = (
                (realSize ?? HostedSize.size(of: real, width: 402, textSize: size)).height,
                (standInSize ?? HostedSize.size(of: standIn, width: 402, textSize: size)).height
            )
            #expect(
                abs(realHeight - standInHeight) <= 1, "\(size): real \(realHeight) pt, stand-in \(standInHeight) pt"
            )
        }
    }

    @Test func theBoxIsOneReservedLineTallPlusItsPaddingWithNoInsetAndNoLiteralHeight() {
        for size in SnapshotTextSize.allCases {
            let line = HostedSize.size(
                of: Text(verbatim: "X").font(UsoolFont.font(.bodyS)).fixedSize(), width: 402, textSize: size
            ).height
            // The text field itself, not an empty box: it is what a person taps. Measured in a window when the test
            // host has one, as the stand-in test does.
            let real = PlacePickerField(label: Samples.placeFieldLabel, text: .constant(""), isEnabled: true)
            let box = (
                HostedSize.sizeInWindow(of: real, width: 402, textSize: size)
                    ?? HostedSize.size(of: real, width: 402, textSize: size)
            ).height
            let expected = max(PlacePickerMetrics.fieldMinimumHeight, line + 2 * PlacePickerMetrics.fieldPadding)
            #expect(abs(box - expected) <= 1, "\(size): box \(box) pt, a line is \(line) pt, expected \(expected) pt")
        }
    }

    // The whole 44 pt box focuses the field, and the placeholder is a token colour

    @Test func tappingAnywhereInTheBoxFocusesTheField() {
        let probe = ViewProbe(PlacePickerField(label: Samples.placeFieldLabel, text: .constant(""), isEnabled: true))
        #expect(probe.typeNames.contains { $0.contains("TapGesture") }, "no tap gesture on the box")
        #expect(probe.typeNames.contains { $0.contains("_ContentShapeModifier") }, "the box has no content shape")
        // Positive control: the same box without the field's own gesture has neither.
        let plain = ViewProbe(PlacePickerFieldChrome(isFocused: false) { Text(verbatim: "x") })
        #expect(!plain.typeNames.contains { $0.contains("TapGesture") })
    }

    @Test func thePlaceholderIsTheMutedTokenNotTheSystemGrey() {
        let field = PlacePickerField(label: Samples.placeFieldLabel, text: .constant(""), isEnabled: true)
        #expect(Self.reflects(field.body, containing: PlacePickerMetrics.placeholder), "the prompt has no token colour")
        // Positive and negative controls for the search.
        let coloured = Text(verbatim: "x").foregroundStyle(PlacePickerMetrics.placeholder)
        #expect(Self.reflects(coloured, containing: PlacePickerMetrics.placeholder))
        #expect(!Self.reflects(Text(verbatim: "x"), containing: PlacePickerMetrics.placeholder))
        #expect(Contrast.ratio(PlacePickerMetrics.placeholder, PlacePickerMetrics.fieldFill) >= 4.5)
    }

    private static func reflects(_ value: Any, containing color: Color, depth: Int = 0) -> Bool {
        guard depth < 24 else { return false }
        if let found = value as? Color, found == color { return true }
        return Mirror(reflecting: value).children.contains { reflects($0.value, containing: color, depth: depth + 1) }
    }

    @Test func theFocusRingChangesNothingAboutTheBoxItIsDrawnOutside() {
        let plain = HostedSize.size(of: PlacePickerFieldChrome(isFocused: false) { Text(verbatim: "x") }, width: 300)
        let focused = HostedSize.size(of: PlacePickerFieldChrome(isFocused: true) { Text(verbatim: "x") }, width: 300)
        #expect(plain == focused)
    }

    // No word breaks in the middle

    @Test func noWordBreaksInTheMiddleAtAX5OnTheNarrowWidth() {
        func copy(
            field: String? = nil, noResults: String? = nil, error: String? = nil, retry: String? = nil
        ) -> PlacePicker.Copy {
            PlacePicker.Copy(
                fieldLabel: Samples.resource(field ?? Samples.placeFieldLabel),
                noResults: Samples.resource(noResults ?? "x"), errorMessage: Samples.resource(error ?? "x"),
                retryTitle: Samples.resource(retry ?? "x")
            )
        }
        func view(_ copy: PlacePicker.Copy, _ state: PlacePicker.State) -> some View {
            PlacePickerFace(query: "Cit", state: state, copy: copy, pressedRow: nil, isEnabled: true).padding(20)
        }
        let field = WordFit.wordsThatBreak(in: Samples.placeFieldLabel) { view(copy(field: $0), .idle) }
        #expect(field.isEmpty, "field label \(field)")
        let none = WordFit.wordsThatBreak(in: Samples.placeNoResults) { view(copy(noResults: $0), .noResults) }
        #expect(none.isEmpty, "no results \(none)")
        let message = WordFit.wordsThatBreak(in: Samples.placeError) { view(copy(error: $0), .failed) }
        #expect(message.isEmpty, "error \(message)")
        let retry = WordFit.wordsThatBreak(in: Samples.placeRetry) { view(copy(retry: $0), .failed) }
        #expect(retry.isEmpty, "retry \(retry)")
    }

    // What the view reports: the chosen suggestion, and nothing else

    @Test func choosingARowReportsThatSuggestionAndNoCoordinates() {
        var chosen: [PlaceSuggestion] = []
        let view = picker(state: .results(Self.three), onSelect: { chosen.append($0) })
        view.choose(Self.three[1])
        #expect(chosen == [Self.three[1]])
        #expect(chosen.first?.id == "opaque-2")
    }

    @Test func aSuggestionHoldsAnOpaqueIdATitleAndASubtitleAndNothingElse() {
        let labels = Mirror(reflecting: Self.three[0]).children.compactMap(\.label)
        #expect(labels == ["id", "title", "subtitle"])
    }

    @Test func aDisabledPickerSelectsNothingAndRetriesNothing() {
        var events = 0
        let view = picker(state: .results(Self.three), enabled: false, onSelect: { _ in events += 1 })
        view.choose(Self.three[0])
        #expect(events == 0)
        var retries = 0
        let failed = picker(state: .failed, enabled: false, onRetry: { retries += 1 })
        failed.retry()
        #expect(retries == 0)
    }

    @Test func retryRunsItsClosure() {
        var retries = 0
        picker(state: .failed, onRetry: { retries += 1 }).retry()
        #expect(retries == 1)
    }

    // What the real view is built from

    @Test func eachResultIsAButtonAndTheDisabledStateReachesIt() {
        let titles = Self.three.map(\.title)
        let live = ViewProbe(picker(state: .results(Self.three)))
        for title in titles { #expect(live.button(titled: title)?.isDisabled == false) }
        let off = ViewProbe(picker(state: .results(Self.three), enabled: false))
        for title in titles { #expect(off.button(titled: title)?.isDisabled == true) }
    }

    @Test func eachRowIsOneElementReadingTheTitleAndTheSubtitle() {
        let probe = ViewProbe(picker(state: .results(Self.three)))
        let combined = probe.attachments.filter { $0.behavior?.lowercased().contains("combine") == true }
        for item in Self.three {
            #expect(combined.contains { $0.texts.contains(item.title) && $0.texts.contains(item.subtitle) })
        }
    }

    @Test func theFieldIsARealTextFieldAndTheOtherStatesShowTheirWords() {
        #expect(ViewProbe(picker(state: .idle)).typeNames.contains { $0.contains("TextField") })
        #expect(ViewProbe(picker(state: .noResults)).texts.contains(Samples.placeNoResults))
        #expect(ViewProbe(picker(state: .failed)).texts.contains(Samples.placeError))
        #expect(ViewProbe(picker(state: .failed)).button(titled: Samples.placeRetry) != nil)
        #expect(ViewProbe(picker(state: .idle)).buttons.isEmpty)
    }

    @Test func theSearchingIndicatorIsWrappedInAnAttachmentThatIsHiddenFromVoiceOver() {
        let probe = ViewProbe(picker(state: .searching))
        #expect(probe.buttons.isEmpty)
        #expect(probe.typeNames.contains { $0.contains("ProgressView") })
        let wrapping = probe.attachments.filter { $0.containedTypes.contains { $0.contains("ProgressView") } }
        #expect(!wrapping.isEmpty)
        #expect(wrapping.allSatisfy { $0.isHidden == true })
    }

    // Accessibility

    @Test func rowsAreAtLeast44PointsTallAndEightPointsApart() {
        let height = HostedSize.size(
            of: PlaceRowChrome(isPressed: false, isEnabled: true) {
                PlaceRowContent(suggestion: Self.three[0])
            },
            width: 300
        ).height
        #expect(height >= 44, "a row is \(height) pt tall")
        #expect(PlacePickerMetrics.rowSpacing >= 8)
        #expect(PlacePickerMetrics.fieldMinimumHeight >= 44)
    }

    @Test func textMeetsContrastOnItsSurface() {
        #expect(Contrast.ratio(PlacePickerMetrics.labelColor, UsoolColor.Surface.canvas) >= 4.5)
        #expect(Contrast.ratio(PlacePickerMetrics.messageColor, UsoolColor.Surface.canvas) >= 4.5)
        #expect(Contrast.ratio(PlacePickerMetrics.fieldText, PlacePickerMetrics.fieldFill) >= 4.5)
        #expect(Contrast.ratio(PlacePickerMetrics.subtitleColor, UsoolColor.Surface.card) >= 4.5)
    }

    @Test func pressedDimsTo082AndOnlyWhileEnabled() {
        #expect(UsoolPressFade.opacity(isPressed: true, isEnabled: true) == 0.82)
        #expect(UsoolPressFade.opacity(isPressed: true, isEnabled: false) == 1)
        #expect(UsoolPressFade.opacity(isPressed: false, isEnabled: true) == 1)
    }

    @Test func theRowFadesThroughTheKitsOnePressedModifier() {
        let row = ViewProbe(PlaceRowChrome(isPressed: true, isEnabled: true) { Text(verbatim: "x") })
        #expect(row.typeNames.contains { $0.hasPrefix("UsoolUI.UsoolPressable<") })
        // Positive control: a view that fades on its own does not carry the shared modifier.
        let own = ViewProbe(Text(verbatim: "x").opacity(0.82))
        #expect(!own.typeNames.contains { $0.hasPrefix("UsoolUI.UsoolPressable<") })
    }

    @Test func aDisabledRowLooksDifferentFromAnEnabledOne() {
        #expect(PlaceRowStyle.fill(isEnabled: false) != PlaceRowStyle.fill(isEnabled: true))
        #expect(PlacePickerMetrics.disabledText != PlacePickerMetrics.labelColor)
    }
}
