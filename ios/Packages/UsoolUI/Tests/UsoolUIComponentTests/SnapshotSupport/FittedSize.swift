import SwiftUI
import UIKit
import UsoolDesign

/// Lays a view out in a real window and reports the size it asks for. Tests use this to assert on what is drawn
/// (a 44 pt target, a field's height) instead of restating constants. Same locale and text-size setup as the snapshots.
@MainActor
func hostedController<V: View>(
    _ view: V, width: CGFloat, textSize: SnapshotTextSize = .standard
) -> (UIWindow?, UIHostingController<AnyView>) {
    UsoolFonts.register()
    let root = AnyView(
        view
            .environment(\.dynamicTypeSize, textSize.dynamicType)
            .environment(\.locale, SnapshotSettings.locale)
            .environment(\.layoutDirection, .leftToRight)
    )
    let controller = UIHostingController(rootView: root)
    // Inside a window when the test host has a scene (the real field needs one to measure like on screen).
    let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
    let window = scene.map { UIWindow(windowScene: $0) }
    window?.frame = CGRect(x: 0, y: 0, width: width, height: 4000)
    window?.rootViewController = controller
    window?.isHidden = false
    controller.view.frame = CGRect(x: 0, y: 0, width: width, height: 4000)
    controller.view.layoutIfNeeded()
    return (window, controller)
}

@MainActor
func fittedSize<V: View>(
    of view: V, width: CGFloat = 375, textSize: SnapshotTextSize = .standard
) -> CGSize {
    let (window, controller) = hostedController(view, width: width, textSize: textSize)
    let size = controller.sizeThatFits(in: CGSize(width: width, height: 4000))
    window?.isHidden = true
    return size
}

/// Holds a value a hosted view reports back (preferences arrive on the main actor during layout).
final class Reported<Value: Sendable>: @unchecked Sendable {
    var value: Value
    init(_ value: Value) { self.value = value }
}
