import SwiftUI

/// Gives its content a height that is a whole number of device pixels when the content's own height is one by a
/// hair of floating-point noise.
///
/// `ImageRenderer` makes the picture ceil(height x scale) pixels tall. Layout adds up many heights that are each a
/// whole number of pixels, and the sum can come out a few trillionths of a point above the pixel boundary (found in
/// G2-44: a sheet whose children were 724.99999, 907.99999, ... pixels came to 4027.0000000000005), so the picture
/// has one row more than the view's background covers and the row is empty. `FrameCoverage` reports that row, and
/// it is real: the row is not part of the view. Nothing in the view is wrong; the sum is. This removes only that
/// noise (a height within `tolerance` pixels of a whole pixel is set to it) and never changes a real fraction of a
/// pixel, so a view that really overflows still fails the coverage check.
struct PixelSnapped: Layout {
    /// How far from a whole pixel a height may be and still be noise (a trillionth of a pixel is far above it).
    static let tolerance = 1e-6

    static func snapped(_ height: CGFloat, scale: CGFloat) -> CGFloat {
        let pixels = height * scale
        let whole = pixels.rounded()
        return abs(pixels - whole) < tolerance ? whole / scale : height
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let content = subviews.first else { return .zero }
        let size = content.sizeThatFits(proposal)
        return CGSize(width: size.width, height: Self.snapped(size.height, scale: SnapshotSettings.scale))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: bounds.origin, anchor: .topLeading, proposal: ProposedViewSize(bounds.size))
    }
}

extension View {
    /// See `PixelSnapped`. The view sits in a `ZStack` so the layout always has one subview to measure: a view that
    /// builds no content of its own (a hidden `ArabicText` with padding) gives a `Layout` none, and the picture would
    /// be empty instead of the padding's size.
    func pixelSnapped() -> some View {
        PixelSnapped { ZStack { self } }
    }
}
