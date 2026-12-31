import SwiftUI
import UsoolDesign

/// A small green pill for a screen header's one link: "How to pray" on the Prayer tab (frame 07, 44 pt tall, 13 pt
/// bold white text, hugging its title). The title wraps at large text sizes rather than being cut.
public struct PillLink: View {
    static let height: CGFloat = 44
    static let fill = UsoolColor.Green.s700
    static let foreground = UsoolColor.Text.onDark

    private let title: String
    private let action: () -> Void

    /// - Parameter title: the link's words, already localised by the caller.
    public init(_ title: String, action: @escaping () -> Void) {
        self.title = title
        self.action = action
    }

    func trigger() { action() }

    public var body: some View {
        Button(action: trigger) {
            PillLinkTitle(title: title)
        }
        .buttonStyle(PillLinkStyle())
    }
}

private struct PillLinkTitle: View {
    let title: String

    var body: some View {
        UsoolText(verbatim: title, style: .caption, weight: .bold, color: PillLink.foreground)
    }
}

/// The pill around the title, shared by the live button and the fixed-state face.
private struct PillLinkChrome<Label: View>: View {
    let isPressed: Bool
    @ViewBuilder let label: Label

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: PillLink.height / 2, style: .continuous)
        label
            .padding(.horizontal, UsoolSpace.scale[7])
            .padding(.vertical, UsoolSpace.scale[4])
            .frame(minHeight: PillLink.height)
            .fixedSize(horizontal: false, vertical: true)
            .background(shape.fill(PillLink.fill))
            .usoolPressable(shape: shape, isPressed: isPressed)
    }
}

private struct PillLinkStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        PillLinkChrome(isPressed: configuration.isPressed) { configuration.label }
    }
}

/// The pill in a fixed state (previews and snapshots).
struct PillLinkBody: View {
    let title: String
    let isPressed: Bool

    var body: some View {
        PillLinkChrome(isPressed: isPressed) { PillLinkTitle(title: title) }
    }
}

#Preview("How to pray") {
    PillLink("How to pray", action: {})
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Pressed, AX3") {
    PillLinkBody(title: "How to pray", isPressed: true)
        .padding(20)
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility3)
}
