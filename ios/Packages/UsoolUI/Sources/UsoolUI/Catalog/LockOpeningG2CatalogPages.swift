#if DEBUG
import SwiftUI
import UsoolDesign

private typealias Samples = PreviewSamples

/// One gate per state. What it wraps is plainly synthetic text, never a real note.
struct NotesLockGateCatalogPage: View {
    private func gate(_ state: NotesLockState) -> some View {
        NotesLockGate(
            state: state, lockedTitle: Samples.resource(Samples.notesLocked),
            unlockTitle: Samples.resource(Samples.notesUnlock), onUnlock: {}
        ) {
            Card(.tintGold) { UsoolText(verbatim: Samples.syntheticPrivateNote, style: .bodyS) }
        }
    }

    var body: some View {
        gate(.locked)
        gate(.unlocking)
        gate(.unlocked)
        gate(.hidden)
    }
}
#endif
