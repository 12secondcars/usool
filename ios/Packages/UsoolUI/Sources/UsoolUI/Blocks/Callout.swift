import SwiftUI
import UsoolDesign

/// A short aside on a gold tint. A `note` is a small remark inside a lesson; an `aid` is the learning-aid
/// disclaimer ("This is a learning aid, not a ruling"). An aid may be tappable, and then shows a chevron. A note with
/// a title is a lesson's story box (`Lesson.dc.html`): the title as a green kicker inside the box, over body text.
public struct Callout: View {
    public enum Tone: CaseIterable, Sendable {
        case note, aid

        var cornerRadius: CGFloat { self == .note ? UsoolRadius.m : UsoolRadius.l }
        var textStyle: UsoolFont.Style { self == .note ? .captionS : .caption }
    }

    static let fill = UsoolColor.Surface.goldTint
    static let minimumTappableHeight: CGFloat = 44

    private let text: String
    private let tone: Tone
    private let title: String?
    private let action: (() -> Void)?

    public init(_ text: String, tone: Tone = .note, title: String? = nil, action: (() -> Void)? = nil) {
        self.text = text
        self.tone = tone
        self.title = title
        self.action = action
    }

    @ViewBuilder private var content: some View {
        if let title {
            titled(title)
        } else {
            plain
        }
    }

    /// The frame's story box: 16 by 18 pt padding, an 8 pt gap, the kicker in green and the text at body size.
    private func titled(_ title: String) -> some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[4]) {
            UsoolText(verbatim: title, style: .kicker, color: UsoolColor.Green.s700)
                .accessibilityAddTraits(.isHeader)
            RichText(text, style: .body, color: UsoolColor.Text.primary)
        }
        .padding(.horizontal, UsoolSpace.scale[9])
        .padding(.vertical, UsoolSpace.scale[8])
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: UsoolRadius.l, style: .continuous).fill(Self.fill))
    }

    private var plain: some View {
        HStack(spacing: UsoolSpace.scale[6]) {
            RichText(text, style: tone.textStyle, color: UsoolColor.Gold.s900)
            if action != nil {
                Image(systemName: "chevron.right")
                    .foregroundStyle(UsoolColor.Gold.s700)
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, tone == .note ? UsoolSpace.scale[6] : UsoolSpace.scale[8])
        .padding(.vertical, tone == .note ? UsoolSpace.scale[5] : UsoolSpace.scale[7])
        .frame(
            maxWidth: .infinity, minHeight: action == nil ? nil : Self.minimumTappableHeight, alignment: .leading
        )
        .background(RoundedRectangle(cornerRadius: tone.cornerRadius, style: .continuous).fill(Self.fill))
    }

    public var body: some View {
        if let action {
            Button(action: action) { content }
                .buttonStyle(PressOpacityButtonStyle())
        } else {
            content.accessibilityElement(children: .combine)
        }
    }
}

#if DEBUG
#Preview("Note") {
    Callout("A short remark that sits inside a lesson.")
        .padding(20)
        .background(UsoolColor.Surface.card)
}

#Preview("Titled: the story box") {
    Callout("A short story that opens a lesson, in the body size.", title: "The story")
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Learning aid") {
    Callout(
        "This is a learning aid, not a ruling. Ask a teacher about your own situation.",
        tone: .aid
    )
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Learning aid, tappable") {
    Callout("This is a learning aid, not a ruling. **Ask a teacher about your own situation.**", tone: .aid, action: {})
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Note and aid, AX5") {
    ScrollView {
        VStack(spacing: 12) {
            Callout("A short remark that sits inside a lesson.")
            Callout("This is a learning aid, not a ruling.", tone: .aid, action: {})
        }
        .padding(20)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility5)
}
#endif
