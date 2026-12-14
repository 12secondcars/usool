#if DEBUG
import SwiftUI
import UsoolDesign

struct ContinueCardCatalogPage: View {
    var body: some View {
        ContinueCard.sample(progress: 0.27)
        ContinueCard.sample(essentialLabel: nil, progress: 0)
        ContinueCard.sample(essentialLabel: nil, progress: 1)
    }
}
#endif
