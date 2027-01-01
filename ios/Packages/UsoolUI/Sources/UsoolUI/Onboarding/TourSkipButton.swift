import SwiftUI
import UsoolDesign

/// The header's "Skip tour": green text on a 44 pt target.
struct TourSkipButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            UsoolText(verbatim: title, style: .bodyS, weight: .bold, color: UsoolColor.Green.s700, alignment: .trailing)
                .padding(.horizontal, UsoolSpace.scale[2])
                .frame(minHeight: TourOverlay<EmptyView>.minimumTargetHeight)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableSurfaceStyle(cornerRadius: UsoolRadius.s))
    }
}
