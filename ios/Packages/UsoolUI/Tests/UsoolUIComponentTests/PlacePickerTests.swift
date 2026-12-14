import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

/// A suggester the test controls: it returns what it is told, throws when told to, or waits to be released, and it
/// records every query it receives. It stands in for the MapKit adapter (G3, `UsoolPlatform`).
actor MockPlaceSuggester: PlaceSuggesting {
    enum Behaviour {
        case answer([PlaceSuggestion])
        case fail
        case wait
    }

    private var behaviours: [String: Behaviour] = [:]
    private var waiting: [String: CheckedContinuation<[PlaceSuggestion], Error>] = [:]
    private(set) var queries: [String] = []

    struct Failure: Error {}

    func set(_ behaviour: Behaviour, for query: String) { behaviours[query] = behaviour }

    func suggestions(for query: String) async throws -> [PlaceSuggestion] {
        queries.append(query)
        switch behaviours[query] ?? .answer([]) {
        case .answer(let items): return items
        case .fail: throw Failure()
        case .wait:
            return try await withCheckedThrowingContinuation { waiting[query] = $0 }
        }
    }

    func release(_ query: String, with items: [PlaceSuggestion]) {
        waiting.removeValue(forKey: query)?.resume(returning: items)
    }

    func waits(for query: String) -> Bool { waiting[query] != nil }
}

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

    @Test func theStandInFieldIsAsTallAsTheRealOneAtDefaultAX3AndAX5() {
        for size in SnapshotTextSize.allCases {
            let real = HostedSize.size(
                of: PlacePickerLayout(copy: Self.copy, state: PlacePicker.State.idle, rows: [EmptyView]()) {
                    PlacePickerField(label: "Choose a city", text: .constant(""), isEnabled: true)
                } indicator: { EmptyView() } failure: { EmptyView() },
                width: 402, textSize: size
            ).height
            let standIn = HostedSize.size(
                of: PlacePickerLayout(copy: Self.copy, state: PlacePicker.State.idle, rows: [EmptyView]()) {
                    PlacePickerStaticField(text: "", isEnabled: true)
                } indicator: { EmptyView() } failure: { EmptyView() },
                width: 402, textSize: size
            ).height
            #expect(abs(real - standIn) <= 1, "\(size): real \(real) pt, stand-in \(standIn) pt")
        }
    }

    // No word breaks in the middle

    @Test func theLongestCopyFitsWithoutBreakingAWordAtAX5OnTheNarrowWidth() {
        let pagePadding: CGFloat = 20
        let width = SnapshotDevice.iPhoneSE.width - 2 * pagePadding
        for text in [Samples.placeNoResults, Samples.placeFieldLabel] {
            let widest = WordFit.widestWord(in: text, style: .bodyS, weight: .bold, textSize: .ax5)
            #expect(widest.width <= width, "\(widest.word) is \(widest.width) pt in \(width) pt")
        }
        let error = width - 2 * ErrorInlineMetrics.padding
        let message = WordFit.widestWord(in: Samples.placeError, style: .bodyS, textSize: .ax5)
        #expect(message.width <= error, "\(message.word) is \(message.width) pt in \(error) pt")
        let retry = WordFit.widestWord(in: Samples.placeRetry, style: .bodyS, weight: .bold, textSize: .ax5)
        #expect(retry.width <= error - 2 * StateActionMetrics.horizontalPadding)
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

    @Test func theSearchingIndicatorIsDecorativeAndTheStateHasNoButtons() {
        let probe = ViewProbe(picker(state: .searching))
        #expect(probe.buttons.isEmpty)
        #expect(probe.typeNames.contains { $0.contains("ProgressView") })
        #expect(probe.attachments.contains { $0.isHidden == true })
    }

    // The search behind the view: a protocol, a mock, no MapKit

    @Test func anEmptyQueryIsIdleAndAsksNobody() async {
        let mock = MockPlaceSuggester()
        let search = PlaceSearch(suggester: mock)
        await search.update(query: "   ")
        #expect(search.state == .idle)
        #expect(await mock.queries.isEmpty)
    }

    @Test func resultsNoResultsAndFailureMapToTheirStates() async {
        let mock = MockPlaceSuggester()
        await mock.set(.answer(Self.three), for: "abc")
        await mock.set(.answer([]), for: "zzz")
        await mock.set(.fail, for: "err")
        let search = PlaceSearch(suggester: mock)
        await search.update(query: "abc")
        #expect(search.state == .results(Self.three))
        await search.update(query: "zzz")
        #expect(search.state == .noResults)
        await search.update(query: "err")
        #expect(search.state == .failed)
        await search.update(query: "")
        #expect(search.state == .idle)
    }

    @Test func theQueryIsTrimmedBeforeItIsSent() async {
        let mock = MockPlaceSuggester()
        let search = PlaceSearch(suggester: mock)
        await search.update(query: "  Cit \n")
        #expect(await mock.queries == ["Cit"])
    }

    @Test func aSlowEarlierAnswerNeverReplacesALaterQuery() async {
        let mock = MockPlaceSuggester()
        await mock.set(.wait, for: "slow")
        await mock.set(.answer(Self.three), for: "fast")
        let search = PlaceSearch(suggester: mock)
        let first = Task { await search.update(query: "slow") }
        while !(await mock.waits(for: "slow")) { await Task.yield() }
        #expect(search.state == .searching)
        await search.update(query: "fast")
        #expect(search.state == .results(Self.three))
        await mock.release("slow", with: [Self.suggestion(9)])
        await first.value
        #expect(search.state == .results(Self.three))
    }

    // Privacy: no system framework

    @Test func theSourceImportsOnlySwiftUIAndUsoolDesign() throws {
        let sources = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Sources/UsoolUI/System", isDirectory: true)
        let allowed: [String: Set<String>] = [
            "PlacePicker.swift": ["SwiftUI", "UsoolDesign"],
            "PlaceSearch.swift": ["Foundation", "Observation"],
        ]
        for (name, modules) in allowed {
            let text = try String(contentsOf: sources.appendingPathComponent(name), encoding: .utf8)
            let lines = text.split(separator: "\n").filter { $0.hasPrefix("import ") }
            let imports = Set(lines.map { String($0.dropFirst(7)) })
            #expect(imports.isSubset(of: modules), "\(name) imports \(imports)")
            #expect(!imports.contains("MapKit") && !imports.contains("CoreLocation"), "\(name) imports \(imports)")
        }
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
        #expect(PlaceRowStyle.opacity(isPressed: true, isEnabled: true) == 0.82)
        #expect(PlaceRowStyle.opacity(isPressed: true, isEnabled: false) == 1)
        #expect(PlaceRowStyle.opacity(isPressed: false, isEnabled: true) == 1)
    }

    @Test func aDisabledRowLooksDifferentFromAnEnabledOne() {
        #expect(PlaceRowStyle.fill(isEnabled: false) != PlaceRowStyle.fill(isEnabled: true))
        #expect(PlacePickerMetrics.disabledText != PlacePickerMetrics.labelColor)
    }
}
