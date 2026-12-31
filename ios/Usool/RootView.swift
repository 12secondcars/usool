import SwiftUI
import UsoolFeatures

/// The app's root: the feature root with the launch options for this build. Routing lives in `AppRootView`.
struct RootView: View {
    static let accessibilityIdentifier = "root"

    let options: LaunchOptions

    var body: some View {
        AppRootView(startup: .live(options: options), copy: .main)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(Self.accessibilityIdentifier)
    }
}

#Preview {
    RootView(options: LaunchOptions())
}
