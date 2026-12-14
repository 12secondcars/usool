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
}
