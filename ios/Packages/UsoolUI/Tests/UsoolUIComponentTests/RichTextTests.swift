import SwiftUI
import Testing
import UsoolDesign
import UsoolUI

/// G1-48: `RichText` is public, so a feature can draw lesson prose without its own copy of the markup parser.
/// This file imports `UsoolUI` the ordinary way (no `@testable`): it only compiles while the view is public.
@MainActor
@Suite("RichText public prose view")
struct RichTextTests {
    private func size(of view: some View) -> CGSize? {
        UsoolFonts.register()
        let renderer = ImageRenderer(content: view.frame(width: 402))
        renderer.proposedSize = ProposedViewSize(width: 402, height: nil)
        return renderer.uiImage?.size
    }

    @Test func drawsMarkedUpProseFromAnotherModule() {
        let prose = RichText("Plain **strong** and *slanted* words.")
        #expect((size(of: prose)?.height ?? 0) > 0)
    }

    @Test func takesAStyleAndColourFromTheTokens() {
        let small = RichText("Plain words.", style: .captionS, color: UsoolColor.Text.muted)
        let large = RichText("Plain words.", style: .titleL)
        #expect((size(of: small)?.height ?? 0) < (size(of: large)?.height ?? 0))
    }
}
