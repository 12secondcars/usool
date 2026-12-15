import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("ReflectCard")
struct ReflectCardTests {
    private let prompt = PreviewSamples.position

    @Test func promptOnlyAtDefaultAndAX3() {
        assertSnapshot(of: ReflectCard(prompt: prompt).padding(20), name: "reflectcard_prompt")
    }

    // One card per snapshot, as on a lesson (there is one reflect card per lesson). Two cards with note fields in one
    // stack are not a layout the app has, and iOS lays two vertical-axis `TextField`s in a `VStack` out one device pixel
    // short at AX3 even with no Usool view around them (G2-47), which the frame-coverage check rightly reports.
    @Test func withNoteFieldEmpty() {
        assertSnapshot(of: ReflectCard(prompt: prompt, note: .constant("")).padding(20), name: "reflectcard_empty")
    }

    @Test func withNoteFieldFilled() {
        assertSnapshot(
            of: ReflectCard(prompt: prompt, note: .constant("Note text")).padding(20), name: "reflectcard_filled"
        )
    }

    @Test func lockedAtDefaultAndAX3() {
        let view = ReflectCard(prompt: prompt, note: .constant("Secret note text"), isLocked: true, onUnlock: {})
        assertSnapshot(of: view.padding(20), name: "reflectcard_locked")
    }

    @Test func lockedAtAX5OnTheSmallPhone() {
        let view = ReflectCard(prompt: prompt, note: .constant("Secret note text"), isLocked: true, onUnlock: {})
        assertSnapshot(of: view.padding(20), name: "reflectcard_locked", sizes: [.ax5], devices: [.iPhoneSE])
    }

    @Test("G1-41 the locked state never carries the note text")
    func lockedNeverRendersTheNote() {
        let card = ReflectCard(prompt: prompt, note: .constant("Secret note text"), isLocked: true, onUnlock: {})
        #expect(card.state == .locked)
        #expect(card.spokenText.contains("Secret note text") == false)
    }

    @Test func unlockedShowsTheEditor() {
        let card = ReflectCard(prompt: prompt, note: .constant("Note text"))
        #expect(card.state == .editing)
        #expect(ReflectCard(prompt: prompt).state == .promptOnly)
    }

    @Test func unlockButtonRunsItsClosure() {
        var unlocked = false
        let card = ReflectCard(prompt: prompt, note: .constant(""), isLocked: true, onUnlock: { unlocked = true })
        card.unlock()
        #expect(unlocked)
    }
}
