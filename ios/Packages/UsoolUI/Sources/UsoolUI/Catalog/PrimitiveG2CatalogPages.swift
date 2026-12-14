#if DEBUG
import SwiftUI
import UsoolDesign

struct SegmentedProgressCatalogPage: View {
    var body: some View {
        SegmentedProgress(count: 3, current: 0)
        SegmentedProgress(count: 3, current: 1)
        SegmentedProgress(count: 3, current: 2)
        SegmentedProgress(count: 3, current: 3)
        SegmentedProgress(count: 7, current: 4)
    }
}

struct ChipCatalogPage: View {
    @State private var school: String? = "maliki"

    var body: some View {
        ChipGroup(
            options: ChipGroup.Option.schools, selection: school, accessibilityLabel: "School of law",
            onSelect: { school = $0 }
        )
        ChipGroup.schools(selection: nil)
        ChipGroup(
            options: ChipGroup.Option.schools, selection: "hanafi", accessibilityLabel: "Disabled group",
            isEnabled: false, onSelect: { _ in }
        )
        HStack {
            Chip(label: "Selected", isSelected: true, action: {})
            Chip(label: "Unselected", isSelected: false, action: {})
        }
    }
}
#endif
