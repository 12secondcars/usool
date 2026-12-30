import SwiftUI
import UsoolDesign

/// One city the search offers. The id is opaque: only the search provider can turn it back into a place, and the
/// screen asks it to. A suggestion holds words to show and nothing else, so no coordinate can reach a view.
public struct PlaceSuggestion: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public let subtitle: String

    public init(id: String, title: String, subtitle: String) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
    }
}

enum PlacePickerMetrics {
    static var sectionSpacing: CGFloat { UsoolSpace.scale[6] }
    static var rowSpacing: CGFloat { UsoolSpace.scale[4] }
    static var fieldPadding: CGFloat { UsoolSpace.scale[6] }
    static var fieldMinimumHeight: CGFloat { 44 }
    static var borderWidth: CGFloat { 1 }
    static var textSpacing: CGFloat { UsoolSpace.scale[1] }
    static var indicatorSize: CGFloat { 20 }
    static var rowHorizontalPadding: CGFloat { UsoolSpace.scale[7] }
    static var rowVerticalPadding: CGFloat { UsoolSpace.scale[6] }
    static var rowMinimumHeight: CGFloat { UsoolSpace.scale[14] + 2 * rowVerticalPadding }
    static let disabledText = UsoolColor.Text.muted
    static let labelColor = UsoolColor.Text.primary
    static let messageColor = UsoolColor.Text.secondary
    static let subtitleColor = UsoolColor.Text.muted
    static let fieldFill = UsoolColor.Surface.card
    static let fieldText = UsoolColor.Text.primary
    /// The prompt in the empty field: `Text.muted` (about 6.5:1 on the field), not the system grey (about 1.7:1).
    static let placeholder = UsoolColor.Text.muted
    static let fieldBorder = UsoolColor.Border.default
    static let progressTint = UsoolColor.Green.s700
}

/// The box around the field, with the focus ring when it has focus. The live `TextField` and the snapshot's static
/// text both sit in it, so their height cannot drift apart. A hidden one-line `Text` in the field's font reserves
/// the line (as `TextArea`'s static field does), so the box is a line tall at every text size without a number.
/// The focus ring is drawn outside the bounds, like every other component's, so the box has no inset for it.
struct PlacePickerFieldChrome<Content: View>: View {
    let isFocused: Bool
    @ViewBuilder let content: Content

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: UsoolRadius.l, style: .continuous)
        // The hidden line sets the box's height; the content (a `TextField`, or the stand-in's text) is laid over it,
        // so the real field and its stand-in are exactly the same height.
        Text(verbatim: " ")
            .frame(maxWidth: .infinity, alignment: .leading)
            .hidden()
            .overlay(alignment: .leading) { content }
        .font(UsoolFont.font(.bodyS))
        .foregroundStyle(PlacePickerMetrics.fieldText)
        .padding(PlacePickerMetrics.fieldPadding)
        .frame(maxWidth: .infinity, minHeight: PlacePickerMetrics.fieldMinimumHeight, alignment: .leading)
        .background(shape.fill(PlacePickerMetrics.fieldFill))
        .overlay(shape.strokeBorder(PlacePickerMetrics.fieldBorder, lineWidth: PlacePickerMetrics.borderWidth))
        .overlay {
            if isFocused {
                shape
                    .stroke(UsoolColor.Ring.focus, lineWidth: FocusRing<RoundedRectangle>.lineWidth)
                    .padding(-(FocusRing<RoundedRectangle>.offset + FocusRing<RoundedRectangle>.lineWidth / 2))
                    .accessibilityHidden(true)
            }
        }
    }
}

/// The real text field. The text lives in the caller's binding.
struct PlacePickerField: View {
    let label: String
    @Binding var text: String
    let isEnabled: Bool
    /// Called when a tap on the box has asked the field for focus. A `FocusState` can only be read inside a window, so
    /// this is how a test sees that the tap really requested it; the app passes nothing.
    var focusRequested: () -> Void = {}
    @FocusState private var isFocused: Bool

    var body: some View {
        PlacePickerFieldChrome(isFocused: isFocused) {
            TextField(label, text: $text, prompt: Text(verbatim: label).foregroundStyle(PlacePickerMetrics.placeholder))
                .focused($isFocused)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .disabled(!isEnabled)
        }
        // The text field alone answers a tap on its own line; the box is taller than that, so a tap anywhere in it
        // focuses the field (the whole 44 pt is the target).
        .contentShape(Rectangle())
        .onTapGesture {
            guard isEnabled else { return }
            isFocused = true
            focusRequested()
        }
    }
}

/// Plain text in the same box. A `TextField` is hosted by UIKit, which `ImageRenderer` cannot draw, so snapshots use
/// this stand-in.
struct PlacePickerStaticField: View {
    let text: String
    let isEnabled: Bool

    var body: some View {
        PlacePickerFieldChrome(isFocused: false) {
            Text(verbatim: text.isEmpty ? " " : text)
        }
    }
}

/// The system spinner. `ImageRenderer` cannot draw it (it paints a "not drawable" glyph), so snapshots use
/// `PlaceSearchingStandIn`, a still symbol of the same size.
struct PlaceSearchingIndicator: View {
    var body: some View {
        ProgressView().tint(PlacePickerMetrics.progressTint)
    }
}

struct PlaceSearchingStandIn: View {
    @ScaledMetric(relativeTo: .body) private var size = PlacePickerMetrics.indicatorSize

    var body: some View {
        Image(systemName: "progress.indicator")
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .foregroundStyle(PlacePickerMetrics.progressTint)
    }
}

/// The one layout: the label, the field, then whatever the state calls for.
struct PlacePickerLayout<Field: View, RowView: View, Indicator: View, Failure: View>: View {
    let copy: PlacePicker.Copy
    let state: PlacePicker.State
    /// The rows, built by the caller (not inside a closure, so tests can read them).
    let rows: [RowView]
    @ViewBuilder let field: Field
    @ViewBuilder let indicator: Indicator
    @ViewBuilder let failure: Failure

    var body: some View {
        VStack(alignment: .leading, spacing: PlacePickerMetrics.sectionSpacing) {
            UsoolText(
                verbatim: String(localized: copy.fieldLabel), style: .bodyS, weight: .bold,
                color: PlacePickerMetrics.labelColor
            )
            field
            switch state {
            case .idle:
                EmptyView()
            case .searching:
                // Decorative: the one fitting word ("Searching") has no approved key, so nothing is announced.
                indicator
                    .frame(maxWidth: .infinity)
                    .accessibilityHidden(true)
            case .results:
                VStack(spacing: PlacePickerMetrics.rowSpacing) {
                    ForEach(Array(rows.enumerated()), id: \.offset) { $0.element }
                }
            case .noResults:
                UsoolText(
                    verbatim: String(localized: copy.noResults), style: .bodyS, color: PlacePickerMetrics.messageColor
                )
            case .failed:
                failure
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Search for a city when location is off: a text field and, under it, what the search found. The view is values in,
/// closures out. It receives the typed text as a binding and the current `State` (the search model that decides it
/// is a view model with data access, so it is built in `UsoolFeatures` in G3, not here), shows the suggestions it
/// is given (a title and a region each, never a coordinate) and reports
/// the one the person taps through `onSelect`. It searches nothing, imports no MapKit and keeps nothing; the typed
/// text goes only where the screen sends it. Copy comes from the caller.
public struct PlacePicker: View {
    public enum State: Equatable, Sendable {
        /// Nothing typed yet.
        case idle
        case searching
        case results([PlaceSuggestion])
        case noResults
        case failed
    }

    public struct Copy {
        let fieldLabel: LocalizedStringResource
        let noResults: LocalizedStringResource
        let errorMessage: LocalizedStringResource
        let retryTitle: LocalizedStringResource

        public init(
            fieldLabel: LocalizedStringResource,
            noResults: LocalizedStringResource,
            errorMessage: LocalizedStringResource,
            retryTitle: LocalizedStringResource
        ) {
            self.fieldLabel = fieldLabel
            self.noResults = noResults
            self.errorMessage = errorMessage
            self.retryTitle = retryTitle
        }
    }

    @Binding private var query: String
    private let state: State
    private let copy: Copy
    private let isEnabled: Bool
    private let onSelect: (PlaceSuggestion) -> Void
    private let onRetry: () -> Void

    public init(
        query: Binding<String>,
        state: State,
        copy: Copy,
        isEnabled: Bool = true,
        onSelect: @escaping (PlaceSuggestion) -> Void,
        onRetry: @escaping () -> Void
    ) {
        self._query = query
        self.state = state
        self.copy = copy
        self.isEnabled = isEnabled
        self.onSelect = onSelect
        self.onRetry = onRetry
    }

    func choose(_ suggestion: PlaceSuggestion) {
        guard isEnabled else { return }
        onSelect(suggestion)
    }

    func retry() {
        guard isEnabled else { return }
        onRetry()
    }

    private var suggestions: [PlaceSuggestion] {
        if case .results(let items) = state { items } else { [] }
    }

    private var rows: [some View] {
        suggestions.map { suggestion in
            Button { choose(suggestion) } label: { PlaceRowContent(suggestion: suggestion) }
                .buttonStyle(PlaceRowStyle())
                .disabled(!isEnabled)
        }
    }

    public var body: some View {
        PlacePickerLayout(copy: copy, state: state, rows: rows) {
            PlacePickerField(label: String(localized: copy.fieldLabel), text: $query, isEnabled: isEnabled)
        } indicator: {
            PlaceSearchingIndicator()
        } failure: {
            ErrorInline(
                title: nil, message: copy.errorMessage,
                retry: StateAction(title: copy.retryTitle, isEnabled: isEnabled, perform: retry)
            )
        }
    }
}

/// The picker with a static field and a fixed pressed or disabled state (previews and snapshots).
struct PlacePickerFace: View {
    let query: String
    let state: PlacePicker.State
    let copy: PlacePicker.Copy
    let pressedRow: Int?
    let isEnabled: Bool

    private func isPressed(_ suggestion: PlaceSuggestion) -> Bool {
        guard let pressedRow, case .results(let items) = state else { return false }
        return items.indices.contains(pressedRow) && items[pressedRow] == suggestion
    }

    private var suggestions: [PlaceSuggestion] {
        if case .results(let items) = state { items } else { [] }
    }

    private var rows: [some View] {
        suggestions.map { suggestion in
            PlaceRowChrome(isPressed: isPressed(suggestion), isEnabled: isEnabled) {
                PlaceRowContent(suggestion: suggestion, isEnabled: isEnabled)
            }
        }
    }

    var body: some View {
        PlacePickerLayout(copy: copy, state: state, rows: rows) {
            PlacePickerStaticField(text: query, isEnabled: isEnabled)
        } indicator: {
            PlaceSearchingStandIn()
        } failure: {
            ErrorInlineFace(
                title: nil, message: copy.errorMessage, retryTitle: copy.retryTitle, isPressed: false,
                isEnabled: isEnabled
            )
        }
    }
}

#if DEBUG
private typealias Samples = PreviewSamples

private var sampleCopy: PlacePicker.Copy {
    PlacePicker.Copy(
        fieldLabel: Samples.resource(Samples.placeFieldLabel), noResults: Samples.resource(Samples.placeNoResults),
        errorMessage: Samples.resource(Samples.placeError), retryTitle: Samples.resource(Samples.placeRetry)
    )
}

private var sampleSuggestions: [PlaceSuggestion] {
    (1...3).map {
        PlaceSuggestion(
            id: "opaque-\($0)", title: "\(Samples.syntheticCityTitle) \($0)", subtitle: Samples.syntheticCitySubtitle
        )
    }
}

private struct PlacePickerPreview: View {
    @State var query: String
    let state: PlacePicker.State
    var isEnabled = true

    var body: some View {
        PlacePicker(
            query: $query, state: state, copy: sampleCopy, isEnabled: isEnabled, onSelect: { _ in }, onRetry: {}
        )
        .padding(20)
        .background(UsoolColor.Surface.canvas)
    }
}

#Preview("Empty query") { PlacePickerPreview(query: "", state: .idle) }

#Preview("Searching") { PlacePickerPreview(query: "Cit", state: .searching) }

#Preview("Results") { PlacePickerPreview(query: "Cit", state: .results(sampleSuggestions)) }

#Preview("No results") { PlacePickerPreview(query: "Cit", state: .noResults) }

#Preview("Error") { PlacePickerPreview(query: "Cit", state: .failed) }

#Preview("Row pressed") {
    PlacePickerFace(
        query: "Cit", state: .results(sampleSuggestions), copy: sampleCopy, pressedRow: 0, isEnabled: true
    )
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Disabled") {
    PlacePickerPreview(query: "Cit", state: .results(sampleSuggestions), isEnabled: false)
}

#Preview("Results, AX3") {
    ScrollView { PlacePickerPreview(query: "Cit", state: .results(sampleSuggestions)) }
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility3)
}

#Preview("Results, AX5") {
    ScrollView { PlacePickerPreview(query: "Cit", state: .results(sampleSuggestions)) }
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility5)
}
#endif
