import SwiftUI
import Testing
@testable import UsoolDesign
@testable import UsoolUI

/// H-55, decided by Josh on 1 Jan 2027: the journey audit reports Circle's no-partners action, "Find Friday prayer
/// near me" (`circle.noPartners.friday`), as "Text clipped"; approved if proven whole up to AX5. The action is the
/// empty state's primary `UsoolButton`, in Circle's column (the phone less 20 pt a side, then the empty state's own
/// padding). As in PermissionPromptWrapTests: the title has no limit on its lines, so it is whole if every word fits
/// the room the pill leaves it and the pill is as tall as the title's lines plus its padding. Pinned at every text
/// size from xSmall to AX5, on the iPhone SE and the iPhone 17.
@MainActor
@Suite("EmptyState action wrap")
struct EmptyStateActionWrapTests {
    private let label = "Find Friday prayer near me"
    private let variant = UsoolButton.Variant.primary
    private static let phones: [CGFloat] = [SnapshotDevice.iPhoneSE.width, SnapshotDevice.iPhone17.width]

    /// Circle's column, then the empty state's side padding.
    private func stateWidth(_ phone: CGFloat) -> CGFloat {
        phone - 2 * UsoolSpace.scale[10] - 2 * EmptyStateMetrics.horizontalPadding
    }

    /// The title's room inside the pill.
    private func room(phone: CGFloat, size: DynamicTypeSize) -> CGFloat {
        stateWidth(phone)
            - 2 * UsoolButtonChrome<EmptyView>.horizontalPadding(isAccessibilitySize: size.isAccessibilitySize)
    }

    private func title(_ text: String) -> some View {
        UsoolText(verbatim: text, style: variant.textStyle, weight: .bold, alignment: .center)
    }

    private func button() -> some View {
        UsoolButton(
            text: .resource(LocalizedStringResource(stringLiteral: label)), variant: variant, width: .automatic,
            drawsBorder: true, isEnabled: true, action: {}
        )
    }

    @Test(arguments: DynamicTypeSize.allCases)
    func everyWordFitsThePillAndThePillHoldsEveryLine(size: DynamicTypeSize) {
        for phone in Self.phones {
            let room = room(phone: phone, size: size)
            for word in label.split(separator: " ") {
                let width = LayoutMeasure.size(of: title(String(word)).fixedSize(), width: nil, textSize: size).width
                #expect(width <= room, "\(phone) \(size) '\(word)' \(width) in \(room)")
            }
            let text = LayoutMeasure.size(of: title(label), width: room, textSize: size)
            let pill = LayoutMeasure.size(of: button(), width: stateWidth(phone), textSize: size)
            #expect(text.width <= room + 0.5, "\(phone) \(size) title \(text) in \(room)")
            #expect(pill.width <= stateWidth(phone) + 0.5, "\(phone) \(size) pill \(pill)")
            #expect(pill.height >= text.height + 2 * UsoolSpace.scale[6] - 0.5, "\(phone) \(size) \(pill), \(text)")
            #expect(pill.height >= variant.height)
        }
    }
}
