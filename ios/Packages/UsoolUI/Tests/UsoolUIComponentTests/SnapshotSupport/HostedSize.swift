import SwiftUI
import UIKit
import UsoolDesign
@testable import UsoolUI

/// The size UIKit's hosting controller gives a view at a width and text size. Unlike `ImageRenderer` it draws and
/// measures real controls (a `TextField`), so a test can hold a snapshot's static stand-in to the height of the
/// real thing.
@MainActor
enum HostedSize {
    static func size(
        of view: some View, width: CGFloat, textSize: SnapshotTextSize = .standard
    ) -> CGSize {
        UsoolFonts.register()
        let host = UIHostingController(
            rootView: view
                .frame(width: width)
                .environment(\.dynamicTypeSize, textSize.dynamicType)
        )
        return host.sizeThatFits(in: CGSize(width: width, height: .greatestFiniteMagnitude))
    }

    /// The same, with the view installed in a real `UIWindow` first, so UIKit-backed controls are laid out as they
    /// are on screen. `nil` when the test host has no window scene to put one in.
    static func sizeInWindow(
        of view: some View, width: CGFloat, textSize: SnapshotTextSize = .standard
    ) -> CGSize? {
        UsoolFonts.register()
        guard let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first else {
            return nil
        }
        let host = UIHostingController(
            rootView: view
                .frame(width: width)
                .environment(\.dynamicTypeSize, textSize.dynamicType)
        )
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(x: 0, y: 0, width: width, height: 4000)
        window.rootViewController = host
        window.isHidden = false
        host.view.layoutIfNeeded()
        let size = host.sizeThatFits(in: CGSize(width: width, height: .greatestFiniteMagnitude))
        window.isHidden = true
        window.rootViewController = nil
        return size
    }
}
