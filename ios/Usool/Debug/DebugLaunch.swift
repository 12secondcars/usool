#if DEBUG
import SwiftUI
import UsoolUI

/// Debug-only launch switches. `-componentCatalog` shows the UsoolUI component catalog instead of the app.
enum DebugLaunch {
    static var showsComponentCatalog: Bool {
        CommandLine.arguments.contains("-componentCatalog")
    }
}

struct DebugCatalogRoot: View {
    var body: some View {
        ComponentCatalog()
    }
}
#endif
