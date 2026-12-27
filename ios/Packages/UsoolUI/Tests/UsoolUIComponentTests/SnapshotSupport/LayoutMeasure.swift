import SwiftUI
import UIKit
import UsoolDesign

/// The size SwiftUI gives a view, for layout tests ("does this word fit on one line", "are the rows 8 pt apart").
@MainActor
enum LayoutMeasure {
    /// The view's size when offered `width` (or all the room, when nil) at the given text size.
    static func size(of view: some View, width: CGFloat?, textSize: DynamicTypeSize = .large) -> CGSize {
        UsoolFonts.register()
        let root = view
            .environment(\.dynamicTypeSize, textSize)
            .environment(\.locale, SnapshotSettings.locale)
            .environment(\.layoutDirection, .leftToRight)
        let host = UIHostingController(rootView: root)
        return host.sizeThatFits(in: CGSize(width: width ?? 10_000, height: 10_000))
    }
}
