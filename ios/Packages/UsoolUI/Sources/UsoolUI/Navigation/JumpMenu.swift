import SwiftUI
import UsoolDesign

/// A white pill that opens a menu of places on a long page and jumps to the one chosen: "Go to a Name" over the 99
/// Names (PRD 6.14, marked NEW; no frame, so it takes the look of the school filter's unselected chips: card fill,
/// 1 pt `border.default`, 44 pt tall, bold caption text). The rows are the caller's ("1. Ar-Rahmaan"); the menu is the
/// system's, so it scrolls, reads with VoiceOver and works with Voice Control and a keyboard as any menu does.
public struct JumpMenu: View {
    /// One place to jump to: the id the caller scrolls to, and the row's words.
    public struct Item: Identifiable, Hashable, Sendable {
        public let id: Int
        public let label: String

        public init(id: Int, label: String) {
            self.id = id
            self.label = label
        }
    }

    static let height: CGFloat = 44
    static let fill = UsoolColor.Surface.card
    static let foreground = UsoolColor.Text.primary

    private let title: String
    private let items: [Item]
    private let onJump: (Int) -> Void

    /// - Parameters:
    ///   - title: the control's words, already localised by the caller.
    ///   - items: the rows, in order.
    ///   - onJump: called with the chosen row's id.
    public init(title: String, items: [Item], onJump: @escaping (Int) -> Void) {
        self.title = title
        self.items = items
        self.onJump = onJump
    }

    func choose(_ item: Item) { onJump(item.id) }

    public var body: some View {
        Menu {
            ForEach(items) { item in
                Button(item.label) { choose(item) }
            }
        } label: {
            JumpMenuChrome(isPressed: false) { JumpMenuTitle(title: title) }
        }
        .accessibilityLabel(Text(verbatim: title))
    }
}

private struct JumpMenuTitle: View {
    let title: String

    var body: some View {
        HStack(spacing: UsoolSpace.scale[3]) {
            UsoolText(verbatim: title, style: .caption, weight: .bold, color: JumpMenu.foreground)
            Image(systemName: "chevron.up.chevron.down")
                .font(UsoolFont.font(.micro))
                .foregroundStyle(JumpMenu.foreground)
                .accessibilityHidden(true)
        }
    }
}

/// The pill around the title, shared by the live menu and the fixed-state face.
private struct JumpMenuChrome<Label: View>: View {
    let isPressed: Bool
    @ViewBuilder let label: Label

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: JumpMenu.height / 2, style: .continuous)
        label
            .padding(.horizontal, UsoolSpace.scale[7])
            .padding(.vertical, UsoolSpace.scale[4])
            .frame(minHeight: JumpMenu.height)
            .fixedSize(horizontal: false, vertical: true)
            .background(shape.fill(JumpMenu.fill))
            .overlay(shape.strokeBorder(UsoolColor.Border.default))
            .usoolPressable(shape: shape, isPressed: isPressed)
    }
}

/// The pill in a fixed state (previews and snapshots).
struct JumpMenuBody: View {
    let title: String
    let isPressed: Bool

    var body: some View {
        JumpMenuChrome(isPressed: isPressed) { JumpMenuTitle(title: title) }
    }
}

#if DEBUG
#Preview("Go to a Name") {
    JumpMenu(
        title: "Go to a Name",
        items: [JumpMenu.Item(id: 1, label: "1. Ar-Rahmaan"), JumpMenu.Item(id: 2, label: "2. Ar-Raheem")]
    ) { _ in }
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Pressed, AX3") {
    JumpMenuBody(title: "Go to a Name", isPressed: true)
        .padding(20)
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility3)
}
#endif
