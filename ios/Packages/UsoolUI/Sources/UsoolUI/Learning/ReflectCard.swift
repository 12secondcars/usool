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
            TextField(
                text: text, axis: .vertical,
                label: { Text("Write a note for yourself", bundle: .module) }
            )
            .font(UsoolFont.font(.bodyS))
            .foregroundStyle(UsoolColor.Text.body)
            .lineLimit(3...8)
            .focused($isFocused)
            .padding(UsoolSpace.scale[6])
            .frame(minHeight: 44, alignment: .topLeading)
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
