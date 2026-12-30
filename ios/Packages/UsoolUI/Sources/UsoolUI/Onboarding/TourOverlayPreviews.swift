import SwiftUI
import UsoolDesign

#if DEBUG
#Preview("Stop 1 of 8, no tab") {
    ScrollView { TourOverlay.sample(profile: 0, position: 1) }
        .background(UsoolColor.Surface.canvas)
}

#Preview("Stop 3 of 8, Path highlighted") {
    ScrollView { TourOverlay.sample(profile: 0, position: 3) }
        .background(UsoolColor.Surface.canvas)
}

#Preview("Stop 8 of 8, last, with the start list") {
    ScrollView { TourOverlayFinishSample(profile: 0) }
        .background(UsoolColor.Surface.canvas)
}

#Preview("Months profile, stop 3") {
    ScrollView { TourOverlay.sample(profile: 1, position: 3) }
        .background(UsoolColor.Surface.canvas)
}

#Preview("Refresh profile, stop 3") {
    ScrollView { TourOverlay.sample(profile: 2, position: 3) }
        .background(UsoolColor.Surface.canvas)
}

#Preview("Stop 4, AX3") {
    ScrollView { TourOverlay.sample(profile: 0, position: 4) }
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility3)
}

#Preview("Stop 3, AX5") {
    ScrollView { TourOverlay.sample(profile: 0, position: 3) }
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility5)
}

#Preview("Lesson count 3") {
    ScrollView { TourOverlay.sample(profile: 0, position: 3, lessonCount: 3) }
        .background(UsoolColor.Surface.canvas)
}

#Preview("Stepping through, motion on") {
    TourOverlayStepper()
        .environment(\.tourReduceMotion, false)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Stepping through, Reduce Motion on") {
    TourOverlayStepper()
        .environment(\.tourReduceMotion, true)
        .background(UsoolColor.Surface.canvas)
}

private struct TourOverlayStepper: View {
    @State private var position = 1
    private let stopCount = OnboardingSamples.tourProfiles[0].stops.count

    var body: some View {
        ScrollView {
            TourOverlay.sample(
                profile: 0, position: position, interactiveTabs: true,
                onBack: { position = max(position - 1, 1) }, onNext: { position = min(position + 1, stopCount) }
            )
        }
    }
}
#endif
