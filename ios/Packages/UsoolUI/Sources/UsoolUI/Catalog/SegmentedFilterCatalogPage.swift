#if DEBUG
import SwiftUI

private enum CatalogPick: Hashable {
    case all, essentials, third
}

/// The filter holds no selection, so the page keeps the ones a screen would. Two segments (as the Path has them),
/// three, and the disabled look.
struct SegmentedFilterCatalogPage: View {
    @State private var two = CatalogPick.all
    @State private var three = CatalogPick.essentials

    private var twoOptions: [SegmentedFilter<CatalogPick>.Option] {
        [
            .init(id: .all, label: SegmentedFilterSample.allLessons),
            .init(id: .essentials, label: SegmentedFilterSample.essentialsFirst),
        ]
    }

    private var threeOptions: [SegmentedFilter<CatalogPick>.Option] {
        twoOptions + [.init(id: .third, label: SegmentedFilterSample.third)]
    }

    var body: some View {
        SegmentedFilter(
            options: twoOptions, selection: two, accessibilityLabel: SegmentedFilterSample.groupLabel,
            onSelect: { two = $0 }
        )
        SegmentedFilter(
            options: threeOptions, selection: three, accessibilityLabel: SegmentedFilterSample.groupLabel,
            onSelect: { three = $0 }
        )
        SegmentedFilter(
            options: twoOptions, selection: .essentials, accessibilityLabel: SegmentedFilterSample.groupLabel,
            isEnabled: false, onSelect: { _ in }
        )
    }
}
#endif
