import SwiftUI
import Testing
import UIKit
import UsoolUI

/// H-55, decided by Josh on 1 Jan 2027: the journey audit reports Circle's intro as "Text clipped"; the finding is
/// approved if the intro is proven whole up to AX5. The intro is a `UsoolText` in the page's column with no limit on
/// its height, so SwiftUI can cut it only if a word is wider than the column. This pins, at every text size from
/// xSmall to AX5, on the iPhone SE and the iPhone 17: every word fits the column, the text takes no more than the
/// column, and every pixel of its ink lies inside its own frame (the declared line height leaves no glyph hanging
/// outside, so even a parent that clipped to the frame would cut nothing). The words come from the app catalog.
@MainActor
@Suite("Circle intro wrap")
struct CircleIntroWrapTests {
    private static let phones: [CGFloat] = [375, 402]

    private func intro() throws -> String { try #require(CatalogFixture.value(of: "circle.intro")) }

    /// The page's column: the phone less Circle's side padding.
    private func column(_ phone: CGFloat) -> CGFloat { phone - 2 * UsoolSpace.scale[10] }

    private func text(_ string: String) -> some View {
        UsoolText(verbatim: string, style: .bodyS, color: UsoolColor.Text.secondary, lineHeight: .declared)
    }

    private func image(_ view: some View, width: CGFloat?, size: DynamicTypeSize) -> UIImage? {
        UsoolFonts.register()
        let renderer = ImageRenderer(
            content: view.environment(\.dynamicTypeSize, size).environment(\.colorScheme, .light)
                .transaction { $0.disablesAnimations = true }
        )
        renderer.scale = 2
        renderer.proposedSize = ProposedViewSize(width: width, height: nil)
        return renderer.uiImage
    }

    private func laidOut(_ view: some View, width: CGFloat?, size: DynamicTypeSize) -> CGSize {
        image(view, width: width, size: size)?.size ?? .zero
    }

    /// Pixels that are not the canvas, in a render on the canvas.
    private func ink(_ view: some View, width: CGFloat, size: DynamicTypeSize) throws -> Int {
        let rendered = try #require(image(view.background(UsoolColor.Surface.canvas), width: width, size: size))
        let cgImage = try #require(rendered.cgImage)
        let width = cgImage.width, height = cgImage.height
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        let context = try #require(
            CGContext(
                data: &bytes, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            )
        )
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        let canvas = (bytes[0], bytes[1], bytes[2])
        var count = 0
        for pixel in stride(from: 0, to: bytes.count, by: 4) {
            let distance = abs(Int(bytes[pixel]) - Int(canvas.0)) + abs(Int(bytes[pixel + 1]) - Int(canvas.1))
                + abs(Int(bytes[pixel + 2]) - Int(canvas.2))
            if distance > 24 { count += 1 }
        }
        return count
    }

    @Test(arguments: DynamicTypeSize.allCases)
    func everyWordFitsTheColumnAndTheTextTakesNoMoreThanIt(size: DynamicTypeSize) throws {
        let intro = try intro()
        for phone in Self.phones {
            let column = column(phone)
            for word in intro.split(separator: " ") {
                let width = laidOut(text(String(word)).fixedSize(), width: nil, size: size).width
                #expect(width <= column, "\(phone) \(size) '\(word)' \(width) in \(column)")
            }
            let whole = laidOut(text(intro), width: column, size: size)
            #expect(whole.width <= column + 0.5, "\(phone) \(size) \(whole) in \(column)")
        }
    }

    @Test(arguments: [DynamicTypeSize.large, .accessibility1, .accessibility3, .accessibility5])
    func everyPixelOfInkIsInsideTheTextsOwnFrame(size: DynamicTypeSize) throws {
        let intro = try intro()
        let margin = UsoolSpace.scale[14]
        for phone in Self.phones {
            let column = column(phone)
            let free = try ink(text(intro).padding(margin), width: column + 2 * margin, size: size)
            let clipped = try ink(text(intro).clipped().padding(margin), width: column + 2 * margin, size: size)
            #expect(free > 0)
            #expect(clipped == free, "\(phone) \(size): \(free - clipped) pixels of ink outside the frame")
        }
    }
}
