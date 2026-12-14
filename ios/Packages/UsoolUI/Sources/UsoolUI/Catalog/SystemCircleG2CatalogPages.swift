#if DEBUG
import SwiftUI
import UsoolDesign

private typealias Samples = PreviewSamples

struct EmptyStateCatalogPage: View {
    var body: some View {
        EmptyState(
            systemImage: "location", title: Samples.resource(Samples.emptyNoLocationTitle),
            message: Samples.resource(Samples.emptyNoLocationBody),
            action: StateAction(title: Samples.resource(Samples.emptyNoLocationPrimaryAction), perform: {}),
            secondaryAction: StateAction(
                title: Samples.resource(Samples.emptyNoLocationSecondaryAction), perform: {}
            )
        )
        EmptyState(
            systemImage: "person.3", title: Samples.resource(Samples.emptyCircleNoPartnersTitle),
            message: Samples.resource(Samples.emptyCircleNoPartnersBody)
        )
        EmptyState(
            systemImage: "location", title: Samples.resource(Samples.emptyNoLocationTitle),
            message: Samples.resource(Samples.emptyNoLocationBody),
            action: StateAction(
                title: Samples.resource(Samples.emptyNoLocationPrimaryAction), isEnabled: false, perform: {}
            ),
            secondaryAction: StateAction(
                title: Samples.resource(Samples.emptyNoLocationSecondaryAction), isEnabled: false, perform: {}
            )
        )
    }
}

struct ErrorInlineCatalogPage: View {
    private func retry(isEnabled: Bool = true) -> StateAction {
        StateAction(title: Samples.resource(Samples.errorTimesFailedAction), isEnabled: isEnabled, perform: {})
    }

    var body: some View {
        ErrorInline(
            title: Samples.resource(Samples.errorTimesFailedTitle),
            message: Samples.resource(Samples.errorTimesFailedBody), retry: retry()
        )
        ErrorInline(title: nil, message: Samples.resource(Samples.errorCompassMagneticBody), retry: retry())
        ErrorInline(
            title: Samples.resource(Samples.errorTimesFailedTitle),
            message: Samples.resource(Samples.errorTimesFailedBody), retry: retry(isEnabled: false)
        )
    }
}

struct OfflineBannerCatalogPage: View {
    var body: some View {
        OfflineBanner(message: Samples.resource(Samples.bannerOffline))
    }
}

struct SkeletonCatalogPage: View {
    var body: some View {
        Skeleton(.line)
        Skeleton(.card)
        Card {
            UsoolText(verbatim: Samples.circleNearYouJumuah, style: .bodyS, weight: .bold)
            UsoolText(
                verbatim: NearYouList.detailText(
                    name: Samples.syntheticPartnerName, time: Samples.syntheticJumuahTime()
                ),
                style: .captionS, color: UsoolColor.Text.muted
            )
        }
        .skeleton(true)
    }
}

struct MentorCardCatalogPage: View {
    var body: some View {
        MentorCard(
            title: Samples.resource(Samples.emptyMentorTitle), message: Samples.resource(Samples.emptyMentorBody),
            primary: StateAction(title: Samples.resource(Samples.emptyMentorAction), perform: {})
        )
        MentorCard(
            title: Samples.resource(Samples.emptyMentorTitle), message: Samples.resource(Samples.emptyMentorBody),
            primary: StateAction(title: Samples.resource(Samples.emptyMentorAction), perform: {}),
            secondary: StateAction(title: Samples.resource(Samples.emptyCircleNoLocationAction), perform: {})
        )
        MentorCard(
            title: Samples.resource(Samples.emptyMentorTitle), message: Samples.resource(Samples.emptyMentorBody),
            primary: StateAction(
                title: Samples.resource(Samples.emptyMentorAction), isEnabled: false, perform: {}
            )
        )
    }
}

struct NearYouListCatalogPage: View {
    private var rows: [NearYouList.Row] {
        [
            NearYouList.Row(
                id: "jumuah", kind: .fridayPrayer, title: Samples.resource(Samples.circleNearYouJumuah),
                name: Samples.syntheticPartnerName, time: Samples.syntheticJumuahTime()
            ),
            NearYouList.Row(
                id: "circle", kind: .newMuslimCircle, title: Samples.resource(Samples.circleNearYouCircle),
                name: Samples.syntheticPartnerName, time: Samples.syntheticCircleTime()
            ),
        ]
    }

    private var emptyState: EmptyState {
        EmptyState(
            systemImage: "person.3", title: Samples.resource(Samples.emptyCircleNoPartnersTitle),
            message: Samples.resource(Samples.emptyCircleNoPartnersBody)
        )
    }

    var body: some View {
        NearYouList(heading: Samples.resource(Samples.circleNearYouTitle), rows: rows, emptyState: emptyState)
        NearYouList(heading: Samples.resource(Samples.circleNearYouTitle), rows: [], emptyState: emptyState)
    }
}
#endif
