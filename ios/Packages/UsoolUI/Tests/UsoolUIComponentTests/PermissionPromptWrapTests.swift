import SwiftUI
import Testing
import UIKit
@testable import UsoolDesign
@testable import UsoolUI

/// G2-75, finding 2. The audit says "Text clipped" for the secondary button 'Choose a city instead'. This pins that
/// the text is whole, with numbers, so the finding can be judged against a measurement and not against a hunch.
///
/// Suspect: `UsoolText` giving the 21-character bold `bodyS` title less width than its glyphs need (its tracking
/// path, or the device-pixel rounding of the frame). It does not. At every size the text's frame is at least the
/// width CoreText gives the same string in the same font with the same tracking (+0.01 pt a glyph, the hairline
/// that keeps the ligatures off), and the drawn ink ends inside the frame with the last glyph present. A plain
/// `Text` in the same font is 0.33 pt narrower than `UsoolText` (the tracking, rounded up to the device pixel), never
/// wider. Measured (pt), default / AX3 / AX5: UsoolText 146.0 / 322.7 / 416.3, plain Text 145.7 / 322.3 / 416.0,
/// CoreText with tracking 145.74 / 319.0 / 416.01 (at AX3 `UIFontMetrics` scales the 14 pt a little less than
/// SwiftUI does, so CoreText is the floor there and the plain `Text` is the exact reference).
@MainActor
@Suite("PermissionPrompt wrap")
struct PermissionPromptWrapTests {
    private typealias Samples = PreviewSamples

    private let label = Samples.permissionsLocationCity
    private let sizes: [SnapshotTextSize] = [.standard, .ax3, .ax5]

    private func button() -> some View {
        UsoolButton(
            text: .resource(Samples.resource(label)), variant: .secondary, width: .automatic,
            drawsBorder: true, isEnabled: true, action: {}
        )
    }

    private func title() -> some View {
        UsoolText(verbatim: label, style: .bodyS, weight: .bold, alignment: .center)
    }

    private func category(_ size: SnapshotTextSize) -> UIContentSizeCategory {
        switch size {
        case .standard: .large
        case .xxxLarge: .extraExtraExtraLarge
        case .ax2: .accessibilityLarge
        case .ax3: .accessibilityExtraLarge
        case .ax5: .accessibilityExtraExtraExtraLarge
        }
    }

    /// The width CoreText needs for `text` in the title's font at `size`, with the tracking `UsoolText` applies.
    private func needed(_ text: String, size: SnapshotTextSize) throws -> CGFloat {
        let traits = UITraitCollection(preferredContentSizeCategory: category(size))
        let points = UIFontMetrics(forTextStyle: .callout)
            .scaledValue(for: UsoolFont.Style.bodyS.size, compatibleWith: traits)
        let font = try #require(UIFont(name: UsoolFonts.sansName(.bold, italic: false), size: points))
        let tracking = UsoolTrackingModifier.tracking(
            base: UsoolFont.tracking(.bodyS), reference: UsoolTrackingModifier.scaleReference
        )
        return NSAttributedString(string: text, attributes: [.font: font, .kern: tracking]).size().width
    }

    /// The columns of ink in a render of `view` set at the leading edge (in points, from the view's own left edge).
    private func inkExtent(_ view: some View, size: SnapshotTextSize, leading: CGFloat) -> ClosedRange<CGFloat>? {
        let host = HStack(spacing: 0) { view; Spacer(minLength: 0) }.padding(.leading, leading).padding(.vertical, 10)
        guard let probe = PixelProbe(host, textSize: size) else { return nil }
        let background = PixelProbe.RGB(UsoolColor.Surface.canvas)
        var first = Int.max, last = -1
        for row in 0..<probe.pixels.height {
            for column in 0..<probe.pixels.width where probe.isInk(column: column, row: row, against: background) {
                first = min(first, column)
                last = max(last, column)
            }
        }
        guard last >= 0 else { return nil }
        return (CGFloat(first) / probe.scale - leading)...(CGFloat(last + 1) / probe.scale - leading)
    }

    @Test func theTextFrameIsAtLeastAsWideAsItsGlyphsNeedWithTracking() throws {
        for size in sizes {
            let frame = LayoutMeasure.size(of: title(), width: nil, textSize: size.dynamicType).width
            let glyphs = try needed(label, size: size)
            #expect(frame >= glyphs - 0.01, "\(size): frame \(frame), glyphs need \(glyphs)")
        }
    }

    @Test func usoolTextIsNotNarrowerThanPlainTextInTheSameFont() {
        let plain = Text(verbatim: label).font(UsoolFont.font(.bodyS, weight: .bold)).fixedSize()
        for size in sizes {
            let ours = LayoutMeasure.size(of: title(), width: nil, textSize: size.dynamicType).width
            let theirs = LayoutMeasure.size(of: plain, width: nil, textSize: size.dynamicType).width
            #expect(ours >= theirs, "\(size): UsoolText \(ours), plain Text \(theirs)")
            // The difference is the tracking (0.01 pt a glyph) rounded up to the device pixel, nothing more.
            #expect(ours - theirs <= 2 / SnapshotSettings.scale, "\(size): UsoolText \(ours), plain Text \(theirs)")
        }
    }

    /// On one line, the ink is inside the text's frame and reaches its end. This renders the title with `fixedSize`,
    /// which cannot truncate, so it shows where the glyphs are drawn against the frame, not that nothing is cut; the
    /// test below renders the button itself for that. Default and AX3 fit on one line in a 402 pt render; AX5 is
    /// 416 pt wide and wraps in the button.
    @Test(arguments: [SnapshotTextSize.standard, .ax3])
    func theInkIsInsideTheFrameAndTheLastGlyphIsDrawn(size: SnapshotTextSize) throws {
        let leading = UsoolSpace.scale[10]
        let frame = LayoutMeasure.size(of: title(), width: nil, textSize: size.dynamicType).width
        let ink = try #require(inkExtent(title().fixedSize(), size: size, leading: leading))
        #expect(ink.lowerBound >= -0.5, "\(size): ink starts at \(ink.lowerBound)")
        #expect(ink.upperBound <= frame + 0.01, "\(size): ink ends at \(ink.upperBound), frame \(frame)")
        // The last glyph is drawn: the ink reaches to within the glyph's own side bearing of the frame's edge.
        #expect(ink.upperBound >= frame - 3, "\(size): ink ends at \(ink.upperBound), frame \(frame)")
    }

    /// The width the title has inside the button in the prompt: the prompt's side padding, then the button's own.
    private func room(phone: CGFloat, size: DynamicTypeSize) -> CGFloat {
        phone - 2 * EmptyStateMetrics.horizontalPadding
            - 2 * UsoolButtonChrome<EmptyView>.horizontalPadding(isAccessibilitySize: size.isAccessibilitySize)
    }

    @Test(arguments: [CGFloat(375), 402], [DynamicTypeSize.large, .accessibility3, .accessibility5])
    func everyWordFitsTheRoomItHasInTheButtonAndTheButtonHoldsEveryLine(phone: CGFloat, size: DynamicTypeSize) throws {
        let texts = size == .large ? SnapshotTextSize.standard : (size == .accessibility3 ? .ax3 : .ax5)
        let room = room(phone: phone, size: size)
        let widest = try label.split(separator: " ").map { try needed(String($0), size: texts) }.max() ?? 0
        #expect(widest <= room, "widest word \(widest) in \(room)")

        let text = LayoutMeasure.size(of: title(), width: room, textSize: size)
        let box = LayoutMeasure.size(
            of: button().padding(.horizontal, EmptyStateMetrics.horizontalPadding), width: phone, textSize: size
        )
        #expect(text.width <= room + 0.5, "title \(text) in \(room)")
        #expect(box.width <= phone + 0.5, "\(box) in \(phone)")
        #expect(box.height >= text.height + 2 * UsoolSpace.scale[6] - 0.5, "button \(box), title \(text)")
        #expect(box.height >= UsoolButton.Variant.secondary.height)
    }

    /// The title's drawn ink in `view` over the card or canvas: the pixels in the title's own colour (the secondary
    /// button's green), counted and bounded, so the border and the fill are left out.
    private func titleInk(
        _ view: some View, device: SnapshotDevice, size: SnapshotTextSize
    ) throws -> (count: Int, bounds: CGRect) {
        let probe = try #require(PixelProbe(view, device: device, textSize: size))
        let target = PixelProbe.RGB(UsoolButton.Variant.secondary.foreground)
        var count = 0
        var minX = Int.max, minY = Int.max, maxX = -1, maxY = -1
        for row in 0..<probe.pixels.height {
            for column in 0..<probe.pixels.width
            where probe.color(column: column, row: row).distance(to: target) <= 30 {
                count += 1
                minX = min(minX, column); maxX = max(maxX, column)
                minY = min(minY, row); maxY = max(maxY, row)
            }
        }
        try #require(maxX >= 0, "no title ink")
        let scale = probe.scale
        return (
            count,
            CGRect(
                x: CGFloat(minX) / scale, y: CGFloat(minY) / scale, width: CGFloat(maxX - minX + 1) / scale,
                height: CGFloat(maxY - minY + 1) / scale
            )
        )
    }

    /// The button itself, at the room it has, draws every word whole: its title's ink matches a render of the same
    /// title with no limit on its lines (same count of ink pixels to a few per cent, same extent to a point), so
    /// there is no ellipsis and no cut line at any phone width or size.
    @Test(arguments: [SnapshotDevice.iPhoneSE, .iPhone17], [SnapshotTextSize.standard, .ax3, .ax5])
    func theButtonDrawsTheWholeTitleAtEveryPhoneAndSize(device: SnapshotDevice, size: SnapshotTextSize) throws {
        let room = room(phone: device.width, size: size.dynamicType)
        let inButton = try titleInk(
            button().padding(.horizontal, EmptyStateMetrics.horizontalPadding), device: device, size: size
        )
        let reference = try titleInk(
            UsoolText(
                verbatim: label, style: .bodyS, weight: .bold, color: UsoolButton.Variant.secondary.foreground,
                alignment: .center
            )
            .frame(width: room).fixedSize(horizontal: false, vertical: true),
            device: device, size: size
        )
        let share = Double(inButton.count) / Double(reference.count)
        #expect(abs(share - 1) <= 0.04, "\(device) \(size): \(inButton.count) ink, whole title \(reference.count)")
        #expect(
            abs(inButton.bounds.width - reference.bounds.width) <= 1
                && abs(inButton.bounds.height - reference.bounds.height) <= 1,
            "\(device) \(size): ink \(inButton.bounds.size), whole title \(reference.bounds.size)"
        )
    }
}
