import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

/// G2-75, finding 2. The audit says "Text clipped" for the secondary button 'Choose a city instead'. It is not
/// clipped: the button wraps its title and grows with it. The audit's finding depends on the string and on how
/// `UsoolText` draws it (the 21-character bold title is flagged, the 20-character one is not; the same title in a
/// plain `Text` button is not), never on the button's structure; every variant of the chrome tried was flagged the same
/// way. This pins what is true: at every text size, on both phones, the title is whole and the button is as tall as
/// its lines.
@MainActor
@Suite("PermissionPrompt wrap")
struct PermissionPromptWrapTests {
    private typealias Samples = PreviewSamples

    private func button() -> some View {
        UsoolButton(
            text: .resource(Samples.resource(Samples.permissionsLocationCity)), variant: .secondary, width: .automatic,
            drawsBorder: true, isEnabled: true, action: {}
        )
    }

    private func title() -> some View {
        UsoolText(verbatim: Samples.permissionsLocationCity, style: .bodyS, weight: .bold, alignment: .center)
    }

    @Test(arguments: [CGFloat(375), 402], [DynamicTypeSize.large, .accessibility3, .accessibility5])
    func theButtonHoldsEveryLineOfItsTitle(phone: CGFloat, size: DynamicTypeSize) {
        let room = phone - 2 * UsoolSpace.scale[10] - 2 * PermissionPromptMetrics.actionSpacing
        let text = LayoutMeasure.size(of: title(), width: room - 2 * UsoolSpace.scale[8], textSize: size)
        let box = LayoutMeasure.size(of: button(), width: room, textSize: size)
        #expect(box.width <= room + 0.5, "\(box) in \(room)")
        #expect(box.height >= text.height + 2 * UsoolSpace.scale[6] - 0.5, "button \(box), title \(text)")
        #expect(box.height >= UsoolButton.Variant.secondary.height)
    }
}
