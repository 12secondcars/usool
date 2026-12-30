import SwiftUI
import UsoolDesign

/// What the schools-compared screens can be filtered to: everything, or one of the four schools.
public enum SchoolFilterChoice: String, CaseIterable, Hashable, Sendable {
    case all, hanafi, maliki, shafii, hanbali

    /// The school whose colour fills the chip when it is selected; "All" has none and is green.
    var school: TagSchool? {
        switch self {
        case .all: nil
        case .hanafi: .hanafi
        case .maliki: .maliki
        case .shafii: .shafii
        case .hanbali: .hanbali
        }
    }
}

/// The filter on "Where the four schools differ": All and the four schools as single-select chips, built on
/// `ChipGroup` (the chip is 44 pt tall, the selected one is filled with its school's colour and white text, and the
/// text is always shown, so colour is never the only signal; VoiceOver hears "selected" and each chip's place).
///
/// Values in, a closure out. The selection is an input: the screen decides what is selected (the user's own school
/// when it opens, PRD §6.13) and passes the new choice back in from `onSelect`. The five names and the group label
/// come from the caller (the school names from the String Catalog), so nothing is typed here.
public struct SchoolFilter: View {
    /// The five chip labels.
    public struct Labels: Sendable {
        public let all: String
        public let hanafi: String
        public let maliki: String
        public let shafii: String
        public let hanbali: String

        public init(all: String, hanafi: String, maliki: String, shafii: String, hanbali: String) {
            self.all = all
            self.hanafi = hanafi
            self.maliki = maliki
            self.shafii = shafii
            self.hanbali = hanbali
        }

        func label(for choice: SchoolFilterChoice) -> String {
            switch choice {
            case .all: all
            case .hanafi: hanafi
            case .maliki: maliki
            case .shafii: shafii
            case .hanbali: hanbali
            }
        }
    }

    private let labels: Labels
    let selection: SchoolFilterChoice
    private let groupLabel: String
    private let isEnabled: Bool
    private let onSelect: (SchoolFilterChoice) -> Void

    /// - Parameters:
    ///   - labels: the five names, in the order All, Hanafi, Maliki, Shafiʿi, Hanbali.
    ///   - selection: the chosen chip.
    ///   - accessibilityLabel: the name of the group for VoiceOver.
    ///   - isEnabled: `false` greys every chip and stops taps.
    ///   - onSelect: called with the chip the user chose (also when it is the selected one).
    public init(
        labels: Labels,
        selection: SchoolFilterChoice,
        accessibilityLabel: String,
        isEnabled: Bool = true,
        onSelect: @escaping (SchoolFilterChoice) -> Void
    ) {
        self.labels = labels
        self.selection = selection
        self.groupLabel = accessibilityLabel
        self.isEnabled = isEnabled
        self.onSelect = onSelect
    }

    /// Reports the chosen chip. The filter keeps no selection of its own.
    func select(_ choice: SchoolFilterChoice) { onSelect(choice) }

    private var options: [ChipGroup<SchoolFilterChoice>.Option] {
        SchoolFilterChoice.allCases.map { .init(id: $0, label: labels.label(for: $0), school: $0.school) }
    }

    public var body: some View {
        ChipGroup(
            options: options, selection: selection, accessibilityLabel: groupLabel, isEnabled: isEnabled,
            onSelect: select
        )
    }
}

#if DEBUG
private extension SchoolFilter {
    static let sampleLabels = Labels(
        all: SchoolFilterSample.all, hanafi: SchoolFilterSample.hanafi, maliki: SchoolFilterSample.maliki,
        shafii: SchoolFilterSample.shafii, hanbali: SchoolFilterSample.hanbali
    )

    static func sample(_ selection: SchoolFilterChoice, isEnabled: Bool = true) -> SchoolFilter {
        SchoolFilter(
            labels: sampleLabels, selection: selection, accessibilityLabel: SchoolFilterSample.groupLabel,
            isEnabled: isEnabled, onSelect: { _ in }
        )
    }
}

#Preview("All") {
    SchoolFilter.sample(.all).padding(22).background(UsoolColor.Surface.canvas)
}

#Preview("Hanafi") {
    SchoolFilter.sample(.hanafi).padding(22).background(UsoolColor.Surface.canvas)
}

#Preview("Maliki") {
    SchoolFilter.sample(.maliki).padding(22).background(UsoolColor.Surface.canvas)
}

#Preview("Shafiʿi") {
    SchoolFilter.sample(.shafii).padding(22).background(UsoolColor.Surface.canvas)
}

#Preview("Hanbali") {
    SchoolFilter.sample(.hanbali).padding(22).background(UsoolColor.Surface.canvas)
}

#Preview("Disabled") {
    SchoolFilter.sample(.maliki, isEnabled: false).padding(22).background(UsoolColor.Surface.canvas)
}

#Preview("A screen holding the selection") {
    SchoolFilterPreviewHost().padding(22).background(UsoolColor.Surface.canvas)
}

private struct SchoolFilterPreviewHost: View {
    @State private var selection = SchoolFilterChoice.maliki

    var body: some View {
        SchoolFilter(
            labels: SchoolFilter.sampleLabels, selection: selection,
            accessibilityLabel: SchoolFilterSample.groupLabel, onSelect: { selection = $0 }
        )
    }
}

#Preview("AX3") {
    ScrollView { SchoolFilter.sample(.shafii).padding(22) }
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility3)
}

#Preview("AX5") {
    ScrollView { SchoolFilter.sample(.hanbali).padding(22) }
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility5)
}
#endif
