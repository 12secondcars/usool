import SwiftUI

/// The app's root. A blank black screen for now; routing (Opening, Welcome, tabs) comes later.
struct RootView: View {
    static let accessibilityIdentifier = "root"

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(Self.accessibilityIdentifier)
    }
}

#Preview {
    RootView()
}
