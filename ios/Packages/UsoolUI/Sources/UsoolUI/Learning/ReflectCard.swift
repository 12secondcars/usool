import SwiftUI
import UsoolDesign

/// "Reflect" prompt at the end of a lesson, with an optional private note. The note stays on the device. When the
/// notes lock is on and not yet opened, the note is not shown at all: the card shows a lock and an unlock button,
/// and the note text is never passed to a view. The unlock action lives with the caller (`NotesLockGate`, G2-21).
public struct ReflectCard: View {
    enum State: Equatable { case promptOnly, editing, locked }

    private let prompt: String
    private let note: Binding<String>?
    private let isLocked: Bool
    private let onUnlock: (() -> Void)?
    @FocusState private var isFocused: Bool
    @Environment(\.reflectNoteIsDrawnStatically) private var drawsStatically

    public init(
        prompt: String,
        note: Binding<String>? = nil,
        isLocked: Bool = false,
        onUnlock: (() -> Void)? = nil
    ) {
        self.prompt = prompt
        self.note = note
        self.isLocked = isLocked
        self.onUnlock = onUnlock
    }

    var state: State {
        if isLocked { return .locked }
        return note == nil ? .promptOnly : .editing
    }

    /// Everything the card says to VoiceOver as text. It never includes the note.
    var spokenText: String {
        [String(localized: "Reflect", bundle: .module), prompt].joined(separator: ". ")
    }

    func unlock() { onUnlock?() }

    private var lockedView: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[4]) {
            HStack(spacing: UsoolSpace.scale[3]) {
                Image(systemName: "lock.fill")
                    .foregroundStyle(UsoolColor.Gold.s700)
                    .accessibilityHidden(true)
                UsoolText("Your note is locked", style: .caption, weight: .semibold, color: UsoolColor.Gold.s900)
            }
            UsoolButton("Unlock to write or read", variant: .secondary, action: unlock)
        }
    }

    private func editor(_ text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[2]) {
            Group {
                if drawsStatically {
                    ReflectNoteStaticField(text: text.wrappedValue)
                } else {
                    TextField(
                        text: text,
                        prompt: Text("Write a note for yourself", bundle: .module)
                            .foregroundStyle(ReflectNoteMetrics.placeholder),
                        axis: .vertical,
                        label: { Text("Write a note for yourself", bundle: .module) }
                    )
                    .font(ReflectNoteMetrics.font)
                    .foregroundStyle(UsoolColor.Text.body)
                    .lineLimit(ReflectNoteMetrics.lineLimits)
                    .focused($isFocused)
                    .reflectNoteBox()
                }
            }
            .background(
                RoundedRectangle(cornerRadius: UsoolRadius.m, style: .continuous).fill(UsoolColor.Surface.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: UsoolRadius.m, style: .continuous)
                    .strokeBorder(UsoolColor.Border.default, lineWidth: 1)
            )
            UsoolText("Only saved on this device", style: .micro, color: UsoolColor.Gold.s700)
        }
    }

    public var body: some View {
        Card(.tintGold) {
            VStack(alignment: .leading, spacing: UsoolSpace.scale[2]) {
                UsoolText("Reflect", style: .kicker, color: UsoolColor.Gold.s700)
                    .accessibilityAddTraits(.isHeader)
                UsoolText(verbatim: prompt, style: .bodyS, color: UsoolColor.Gold.s900, lineHeight: .declared)
            }
            switch state {
            case .promptOnly: EmptyView()
            case .editing: if let note { editor(note) }
            case .locked: lockedView
            }
        }
    }
}

/// What the real note field and the snapshot stand-in share, so they cannot drift apart.
enum ReflectNoteMetrics {
    static var lineLimits: ClosedRange<Int> { 3...8 }
    static var minimumHeight: CGFloat { 44 }
    static var padding: CGFloat { UsoolSpace.scale[6] }
    static var font: Font { UsoolFont.font(.bodyS) }
    /// The placeholder colour of both: the system's grey is about 1.7:1 on the box, `Text.muted` about 6.5:1.
    static var placeholder: Color { UsoolColor.Text.muted }
}

extension View {
    /// The padding and minimum height inside the bordered note box.
    fileprivate func reflectNoteBox() -> some View {
        padding(ReflectNoteMetrics.padding)
            .frame(maxWidth: .infinity, minHeight: ReflectNoteMetrics.minimumHeight, alignment: .topLeading)
    }
}

extension EnvironmentValues {
    /// Draws the note field as plain text. A `TextField` is hosted by UIKit, which `ImageRenderer` cannot draw (it
    /// paints a yellow "unavailable" block, the same for every text), so snapshots turn this on, for the same reason
    /// as `TextAreaFace` does for `TextArea`. Off in the app.
    @Entry var reflectNoteIsDrawnStatically = false
}

/// Draws what the note field shows with plain text: the placeholder when the note is empty, else the note. Font,
/// padding and line limits come from `ReflectNoteMetrics`, like the real field, and a test compares the two heights.
private struct ReflectNoteStaticField: View {
    let text: String

    var body: some View {
        ZStack(alignment: .topLeading) {
            // Reserves the minimum number of lines.
            Text(verbatim: String(repeating: "\n", count: ReflectNoteMetrics.lineLimits.lowerBound - 1))
                .font(ReflectNoteMetrics.font).hidden()
            Group {
                if text.isEmpty {
                    Text("Write a note for yourself", bundle: .module).foregroundStyle(ReflectNoteMetrics.placeholder)
                } else {
                    Text(verbatim: text).foregroundStyle(UsoolColor.Text.body)
                }
            }
            .font(ReflectNoteMetrics.font)
            .lineLimit(ReflectNoteMetrics.lineLimits.upperBound)
        }
        .reflectNoteBox()
    }
}

#Preview("Prompt only") {
    ReflectCard(prompt: "Prompt text")
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("With note field") {
    ReflectCard(prompt: "Prompt text", note: .constant("Note text"))
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Empty note field") {
    ReflectCard(prompt: "Prompt text", note: .constant(""))
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Locked") {
    ReflectCard(prompt: "Prompt text", note: .constant("Secret note text"), isLocked: true, onUnlock: {})
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Locked, AX3") {
    ScrollView {
        ReflectCard(prompt: "Prompt text", note: .constant("Secret note text"), isLocked: true, onUnlock: {})
            .padding(20)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility3)
}
