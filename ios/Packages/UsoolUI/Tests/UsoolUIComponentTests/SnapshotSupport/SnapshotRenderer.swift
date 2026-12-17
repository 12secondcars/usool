import SwiftUI
import UIKit
import UsoolDesign

/// Renders a SwiftUI view to PNG data with `ImageRenderer` (no third-party package, ADR 012).
@MainActor
enum SnapshotRenderer {
    static func render(
        _ view: some View,
        device: SnapshotDevice = .iPhone17,
        textSize: SnapshotTextSize = .standard,
        background: Color = UsoolColor.Surface.canvas,
        isOpaque: Bool = true
    ) -> Data? {
        UsoolFonts.register()
        // `PixelSnapped` first, so the picture is as tall as the view's background and nothing else: layout can add
        // up whole-pixel heights to a trillionth of a pixel over the boundary, which leaves an empty row (G2-44).
        let framed = PixelSnapped { view }
            .frame(width: device.width)
            .background(background)
            .environment(\.dynamicTypeSize, textSize.dynamicType)
            .environment(\.locale, SnapshotSettings.locale)
            .environment(\.timeZone, SnapshotSettings.timeZone)
            .environment(\.layoutDirection, .leftToRight)
            .environment(\.colorScheme, .light)
            .environment(\.legibilityWeight, .regular)
            .transaction { $0.disablesAnimations = true }
        let renderer = ImageRenderer(content: framed)
        renderer.scale = SnapshotSettings.scale
        renderer.proposedSize = ProposedViewSize(width: device.width, height: nil)
        renderer.isOpaque = isOpaque
        return renderer.uiImage?.pngData()
    }
}
