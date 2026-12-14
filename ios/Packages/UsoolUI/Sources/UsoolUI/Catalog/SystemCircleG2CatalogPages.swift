#if DEBUG
import SwiftUI
import UsoolDesign

private typealias Samples = PreviewSamples

struct EmptyStateCatalogPage: View {
    var body: some View {
        EmptyState(
            systemImage: "location.slash", title: Samples.resource(Samples.emptyNoLocationTitle),
            message: Samples.resource(Samples.emptyNoLocationBody),
            action: StateAction(title: Samples.resource(Samples.emptyCircleNoLocationAction), perform: {})
        )
        EmptyState(
            systemImage: "person.3", title: Samples.resource(Samples.emptyCircleNoPartnersTitle),
            message: Samples.resource(Samples.emptyCircleNoPartnersBody)
        )
        EmptyState(
            systemImage: "location.slash", title: Samples.resource(Samples.emptyNoLocationTitle),
            message: Samples.resource(Samples.emptyNoLocationBody),
            action: StateAction(
                title: Samples.resource(Samples.emptyCircleNoLocationAction), isEnabled: false, perform: {}
            )
        )
    }
}
#endif
