import SwiftUI
import UsoolDesign

/// A short aside on a gold tint. A `note` is a small remark inside a lesson; an `aid` is the learning-aid
/// disclaimer ("This is a learning aid, not a ruling"). An aid may be tappable, and then shows a chevron.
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
    private let action: (() -> Void)?

    public init(_ text: String, tone: Tone = .note, action: (() -> Void)? = nil) {
        self.text = text
        self.tone = tone
        self.action = action
    }

    private var content: some View {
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
