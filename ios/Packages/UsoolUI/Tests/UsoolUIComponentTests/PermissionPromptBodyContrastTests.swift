import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

/// G2-77, finding 4. The audit reported low contrast on the prompt's body text at AX3 in one pass (it does not at the
/// default size, and a pass of the same page on this branch at default, AX3 and AX5 reports nothing there). This
/// measures the rendered prompt: the body text's solid pixels against the canvas, at the three sizes.
@MainActor
@Suite("PermissionPrompt body contrast")
struct PermissionPromptBodyContrastTests {
    private typealias Samples = PreviewSamples

    private func prompt() -> some View {
        PermissionPromptFace(
            kind: .location, title: Samples.resource(Samples.permissionsLocationTitle),
            message: Samples.resource(Samples.permissionsLocationBody),
            continueTitle: Samples.resource(Samples.permissionsLocationAllow),
            notNowTitle: Samples.resource(Samples.permissionsLocationCity), isContinuePressed: false,
            isNotNowPressed: false, isEnabled: true
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    @Test func theTokensGiveAtLeast4Point5() {
        let text = PixelProbe.RGB(EmptyStateMetrics.messageColor)
        let ratio = text.contrast(with: PixelProbe.RGB(UsoolColor.Surface.canvas))
        #expect(ratio >= 4.5, "body on canvas \(ratio)")
    }

    @Test(arguments: [SnapshotTextSize.standard, .ax3, .ax5])
    func theBodyTextIsReadableOnTheCanvasAtEverySize(size: SnapshotTextSize) throws {
        let probe = try #require(PixelProbe(prompt(), textSize: size))
        let text = PixelProbe.RGB(EmptyStateMetrics.messageColor)
        let canvas = PixelProbe.RGB(UsoolColor.Surface.canvas)
        let core = probe.nearest(to: text, in: CGRect(origin: .zero, size: probe.pointSize))
        #expect(core.contrast(with: canvas) >= 4.5, "\(size): darkest text pixel \(core) on canvas")
    }
}
