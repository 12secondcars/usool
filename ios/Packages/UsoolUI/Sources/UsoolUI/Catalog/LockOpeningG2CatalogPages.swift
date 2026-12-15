#if DEBUG
import SwiftUI
import UsoolDesign

private typealias Samples = PreviewSamples

/// One gate per state. What it wraps is plainly synthetic text, never a real note.
struct NotesLockGateCatalogPage: View {
    private func gate(_ state: NotesLockState) -> some View {
        NotesLockGate(
            state: state, lockedTitle: Samples.resource(Samples.notesLocked),
            unlockTitle: Samples.resource(Samples.notesUnlock), onUnlock: {},
            content: { Card(.tintGold) { UsoolText(verbatim: Samples.syntheticPrivateNote, style: .bodyS) } }
        )
    }

    var body: some View {
        gate(.locked)
        gate(.unlocking)
        gate(.unlocked)
        gate(.hidden)
    }
}

/// The Opening's layout at its natural height (the live view is a full-screen scroll view, which cannot sit inside
/// the catalog's own): first launch, with the Welcome link, and a returning launch without it.
struct SplashDedicationCatalogPage: View {
    private func splash(firstTime: Bool, fraction: Double) -> some View {
        SplashDedicationLayout(
            bismillah: Samples.openingBismillah, wordmark: Samples.openingWordmark,
            dedication: Samples.openingDedication, sadaqahJariyah: Samples.openingSadaqahJariyah,
            loadingLabel: Samples.openingLoadingLabel,
            begin: SplashAction(title: Samples.openingBegin, perform: {}),
            firstTime: firstTime ? SplashAction(title: Samples.openingFirstTime, perform: {}) : nil,
            barFraction: fraction
        )
    }

    var body: some View {
        splash(firstTime: true, fraction: SplashDedication.stillFill)
        splash(firstTime: false, fraction: 0.7)
    }
}
#endif
