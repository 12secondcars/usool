import SwiftUI
import UsoolFeatures
import UsoolUI

@main
struct UsoolApp: App {
    init() {
        UsoolFonts.register()
    }

    var body: some Scene {
        WindowGroup {
            content
        }
    }

    @ViewBuilder private var content: some View {
        #if DEBUG
        if DebugLaunch.showsComponentCatalog {
            DebugCatalogRoot()
        } else {
            RootView()
        }
        #else
        RootView()
        #endif
    }
}
