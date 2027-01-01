import SwiftUI
import UsoolFeatures
import UsoolUI
import UserNotifications

@main
struct UsoolApp: App {
    init() {
        UsoolFonts.register()
        // Set before launch finishes, so a tap on a prayer reminder that opened the app reaches Today (G3-20).
        UNUserNotificationCenter.current().delegate = NotificationTaps.shared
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
            RootView(options: LaunchOptions(arguments: CommandLine.arguments))
        }
        #else
        // A release build ignores launch arguments: no test switch can reach a user's data.
        RootView(options: LaunchOptions())
        #endif
    }
}
