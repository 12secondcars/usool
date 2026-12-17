import SwiftUI
import Testing
import UIKit
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("FrameCoverage")
struct FrameCoverageTests {
    /// A PNG with `top` and `bottom` transparent rows around opaque ones.
    private func image(top: Int, bottom: Int) -> SnapshotPixels? {
        let size = CGSize(width: 12, height: 20)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        let data = UIGraphicsImageRenderer(size: size, format: format).pngData { context in
            UIColor.white.setFill()
            context.fill(CGRect(x: 0, y: CGFloat(top), width: size.width, height: size.height - CGFloat(top + bottom)))
        }
        return SnapshotPixels(pngData: data)
    }

    @Test func aFullyCoveredImagePasses() throws {
        let coverage = FrameCoverage(try #require(image(top: 0, bottom: 0)))
        #expect(coverage.isCovered, "\(coverage.description)")
    }

    @Test func transparentRowsAtTheTopAndBottomAreCounted() throws {
        let coverage = FrameCoverage(try #require(image(top: 6, bottom: 2)))
        #expect(!coverage.isCovered)
        #expect(coverage.uncoveredTopRows == 6)
        #expect(coverage.uncoveredBottomRows == 2)
        #expect(coverage.uncoveredLeftColumns == 0 && coverage.uncoveredRightColumns == 0)
    }

    /// A last row at alpha 254 (a height a step under a whole pixel) is covered; a half-covered one is not.
    @Test func aRowOneStepShortOfOpaqueIsCoveredAndAHalfCoveredRowIsNot() throws {
        func image(lastRowAlpha: CGFloat) -> SnapshotPixels? {
            let size = CGSize(width: 12, height: 20)
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1
            format.opaque = false
            let data = UIGraphicsImageRenderer(size: size, format: format).pngData { context in
                UIColor.white.setFill()
                context.fill(CGRect(x: 0, y: 0, width: size.width, height: size.height - 1))
                context.cgContext.setBlendMode(.copy)
                UIColor.white.withAlphaComponent(lastRowAlpha).setFill()
                context.fill(CGRect(x: 0, y: size.height - 1, width: size.width, height: 1))
            }
            return SnapshotPixels(pngData: data)
        }
        #expect(FrameCoverage(try #require(image(lastRowAlpha: 254.0 / 255))).isCovered)
        #expect(!FrameCoverage(try #require(image(lastRowAlpha: 0.5))).isCovered)
        #expect(!FrameCoverage(try #require(image(lastRowAlpha: 0))).isCovered)
    }

    @Test func aSingleTransparentRowIsEnough() throws {
        #expect(!FrameCoverage(try #require(image(top: 0, bottom: 1))).isCovered)
    }

    /// G2-47: a stack of buttons at AX3 was rendered with canvas missing along the top and bottom edges, because the
    /// button's `.frame(minHeight:)` left its height flexible (see `UsoolButtonChrome`).
    @Test func aStackOfButtonsIsCoveredAtAX3() throws {
        let stack = VStack(spacing: 16) {
            UsoolButtonBody(title: "Continue", variant: .primary, isPressed: false, isEnabled: true)
            UsoolButtonBody(title: "Continue", variant: .secondary, isPressed: false, isEnabled: true)
        }
        .padding(20)
        let coverage = try #require(FrameCoverage.measure(stack, textSize: .ax3))
        #expect(coverage.isCovered, "\(coverage.description)")
    }

    /// The note field of a reflect card (a vertical-axis `TextField` in a flexible frame) at AX3.
    @Test func aReflectCardWithANoteFieldIsCoveredAtAX3() throws {
        let card = ReflectCard(prompt: PreviewSamples.position, note: .constant("Note text")).padding(20)
        let coverage = try #require(FrameCoverage.measure(card, textSize: .ax3))
        #expect(coverage.isCovered, "\(coverage.description)")
    }
}
