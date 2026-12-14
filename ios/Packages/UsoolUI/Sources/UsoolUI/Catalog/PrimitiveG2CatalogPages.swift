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
#endif
