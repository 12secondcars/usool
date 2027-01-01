import SwiftUI
import Testing
import UsoolContent
@testable import UsoolFeatures

/// G1-45: a lesson opens in under 300 ms. "Open" here is everything the renderer does before the reader sees the
/// lesson: build the context, map the blocks, and lay the whole lesson out and draw it (stricter than the lazy
/// screen, which draws only what is on screen). The worst case in the pack is timed, after one warm-up lesson so
/// font registration is not counted. The device and configuration are named in the failure message.
@MainActor
@Suite("G1-45 lesson open time")
struct LessonOpenPerformanceTests {
    static let budget: Duration = .milliseconds(300)

    @Test("G1-45 every article and guide lesson opens in under 300 ms")
    func opensUnderBudget() throws {
        let store = try PackFixture.store()
        let lessons = store.lessons.filter { PackFixture.articleLikeTemplates.contains($0.template) }
        try #require(!lessons.isEmpty)
        if let warmUp = lessons.first {
            _ = SnapshotRenderer.laidOutSize(
                of: LessonRenderer(
                    lesson: warmUp, context: LessonContext(store: store, lesson: warmUp), settings: .init()
                )
            )
        }
        let clock = ContinuousClock()
        var slowest: (id: String, time: Duration) = ("", .zero)
        for lesson in lessons {
            let time = clock.measure {
                let context = LessonContext(store: store, lesson: lesson)
                _ = SnapshotRenderer.laidOutSize(
                    of: LessonRenderer(lesson: lesson, context: context, settings: .init())
                )
            }
            if time > slowest.time { slowest = (lesson.id, time) }
        }
        let device = ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] ?? "unknown device"
        #if DEBUG
        let configuration = "Debug"
        #else
        let configuration = "Release"
        #endif
        Issue.record(
            Comment(rawValue: "measured slowest \(slowest.id): \(slowest.time) on \(device), \(configuration)"),
            severity: .warning
        )
        #expect(slowest.time < Self.budget, "lesson \(slowest.id) took \(slowest.time) on \(device), \(configuration)")
    }
}
