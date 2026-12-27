import SwiftUI

/// Gives its content a height that is a whole number of device pixels: the content's height, rounded up to the next
/// pixel, and the content itself is placed at its own height.
///
/// `ImageRenderer` makes the picture ceil(height x scale) pixels tall, and the view's background covers only the
/// view's own height, so any height that is not a whole number of pixels leaves a last row the background does not
/// reach (a picture that is opaque paints it black, one that is not leaves it clear). Two things make such heights:
/// - Noise. Layout adds up many heights that are each a whole number of pixels, and the sum can come out a few
///   trillionths of a point over the pixel boundary (found in G2-44: a sheet whose children were 724.99999,
///   907.99999, ... pixels came to 4027.0000000000005). Heights within `noise` of a whole pixel are set to it.
/// - A real fraction. An exact line height (13 pt at 1.5 is 19.5 pt, half a pixel at 3x) makes a view a fraction of
///   a pixel tall. It is rounded up to the next pixel, never down and never by a pixel or more, so the picture is as
///   tall as the container and the extra sliver is the container's, not an empty row.
///
/// The content is placed at its own size, so nothing inside is stretched. A band of more than a pixel (the rows the
/// renderer leaves at the top and bottom of a very tall image) is not a rounding and is still reported by
/// `FrameCoverage`.
struct PixelSnapped: Layout {
    /// How far from a whole pixel a height may be and still be noise (a trillionth of a pixel is far above it).
    static let noise = 1e-6

    static func snapped(_ height: CGFloat, scale: CGFloat) -> CGFloat {
        let pixels = height * scale
        let whole = pixels.rounded()
        return (abs(pixels - whole) < noise ? whole : pixels.rounded(.up)) / scale
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let content = subviews.first else { return .zero }
        let size = content.sizeThatFits(proposal)
        return CGSize(width: size.width, height: Self.snapped(size.height, scale: SnapshotSettings.scale))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard let content = subviews.first else { return }
        let own = content.sizeThatFits(proposal)
        content.place(at: bounds.origin, anchor: .topLeading, proposal: ProposedViewSize(own))
    }
}

extension View {
    /// See `PixelSnapped`. The view sits in a `ZStack`, which makes a list of views (a `ForEach`, a group of
    /// siblings) one subview for the layout to measure; a view with no content of its own measures zero.
    func pixelSnapped() -> some View {
        PixelSnapped { ZStack { self } }
    }
}
