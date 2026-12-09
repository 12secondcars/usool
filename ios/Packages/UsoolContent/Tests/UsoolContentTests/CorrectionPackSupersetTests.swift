import Foundation
import Testing
@testable import UsoolContent

/// CT-12: a correction pack corrects, so it must hold every id the bundled pack holds (ARCHITECTURE §5.4).
struct CorrectionPackSupersetTests {
    let appVersion = "1.0.0"

    private func load(_ candidate: ContentPackFiles, options: ContentDecodingOptions = ContentDecodingOptions()) throws
        -> ContentLoadResult {
        try ContentLoader.load(
            bundled: PackFactory.bundled(), candidate: candidate, appVersion: appVersion, options: options
        )
    }

    private func bundledStore() throws -> ContentStore {
        try ContentLoader.load(bundled: PackFactory.bundled(), appVersion: appVersion).store
    }

    @Test("CT-12 a candidate missing a stage the bundled pack has is refused, naming the stage id")
    func missingStage() throws {
        let id = try #require(try bundledStore().stages.last?.id)
        let candidate = try PackFactory.candidate(pack: {
            $0["stages"] = $0.objects("stages").filter { $0["id"] as? String != id }
        })
        let result = try load(candidate)
        #expect(result.source == .bundled)
        #expect(result.candidateRejection == .missingId(kind: "stage", id: id))
    }

    @Test("CT-12 a candidate missing a word the bundled pack has is refused, naming the word id")
    func missingWord() throws {
        let id = try #require(try bundledStore().words.first?.id)
        let candidate = try PackFactory.candidate(pack: {
            $0["words"] = $0.objects("words").filter { $0["id"] as? String != id }
        })
        let result = try load(candidate)
        #expect(result.source == .bundled)
        #expect(result.candidateRejection == .missingId(kind: "word", id: id))
    }

    @Test("CT-12 a candidate missing a Name the bundled pack has is refused, naming the number")
    func missingName() throws {
        let number = try #require(try bundledStore().names.first?.number)
        let candidate = try PackFactory.candidate(pack: {
            $0["names"] = $0.objects("names").filter { $0["n"] as? Int != number }
        })
        let result = try load(candidate)
        #expect(result.source == .bundled)
        #expect(result.candidateRejection == .missingId(kind: "name", id: "\(number)"))
    }

    @Test("CT-12 a candidate missing a check-in the bundled pack has is refused, naming the check-in id")
    func missingCheckIn() throws {
        let id = try #require(try bundledStore().pack.checkIns.first?.id)
        let candidate = try PackFactory.candidate(pack: {
            $0["checkIns"] = $0.objects("checkIns").filter { $0["id"] as? String != id }
        })
        let result = try load(candidate)
        #expect(result.source == .bundled)
        #expect(result.candidateRejection == .missingId(kind: "check-in", id: id))
    }

    @Test("CT-12 a candidate missing a lesson is refused with the lesson id and no lesson text")
    func missingLessonNamesTheId() throws {
        let id = try #require(try bundledStore().lessons.last?.id)
        let candidate = try PackFactory.candidate(
            pack: { $0["lessons"] = $0.objects("lessons").filter { $0["id"] as? String != id } },
            manifest: { $0["lessonCount"] = ($0["lessonCount"] as? Int ?? 0) - 1 }
        )
        let result = try load(candidate)
        #expect(result.source == .bundled)
        #expect(result.candidateRejection == .missingId(kind: "lesson", id: id))
        #expect(result.candidateRejection?.description.contains(id) == true)
    }

    @Test("CT-12 a candidate that adds a lesson and keeps every bundled id is accepted")
    func addingALessonIsAccepted() throws {
        let candidate = try PackFactory.candidate(
            pack: { pack in
                var lessons = pack.objects("lessons")
                var extra = lessons[0]
                extra["id"] = "1.5"
                extra["order"] = 5
                lessons.append(extra)
                pack["lessons"] = lessons
                var stages = pack.objects("stages")
                stages[0]["lessonIds"] = (stages[0]["lessonIds"] as? [String] ?? []) + ["1.5"]
                pack["stages"] = stages
            },
            manifest: { $0["lessonCount"] = ($0["lessonCount"] as? Int ?? 0) + 1 }
        )
        let result = try load(candidate)
        #expect(result.candidateRejection == nil, "\(String(describing: result.candidateRejection))")
        #expect(result.source == .downloaded)
        #expect(result.store.lesson(id: "1.5") != nil)
    }

    @Test("CT-12 a candidate that changes a lesson's blocks and keeps every bundled id is accepted")
    func changingBlocksIsAccepted() throws {
        let candidate = try PackFactory.candidate(pack: { pack in
            var lessons = pack.objects("lessons")
            lessons[0]["blocks"] = Array(lessons[0].objects("blocks").dropLast())
            pack["lessons"] = lessons
        })
        let result = try load(candidate)
        #expect(result.candidateRejection == nil, "\(String(describing: result.candidateRejection))")
        #expect(result.source == .downloaded)
    }

    @Test("CT-12 a candidate with an unknown block type is refused under the skip policy too")
    func unknownBlockRefusedWhateverTheOptions() throws {
        let candidate = try PackFactory.candidate(pack: { pack in
            var lessons = pack.objects("lessons")
            var blocks = lessons[0].objects("blocks")
            blocks[0]["type"] = "blockFromANewerApp"
            lessons[0]["blocks"] = blocks
            pack["lessons"] = lessons
        })
        let skip = ContentDecodingOptions(unknownBlocks: .skip(report: { _ in }))
        let result = try load(candidate, options: skip)
        #expect(result.source == .bundled)
        guard case .packUnreadable? = result.candidateRejection else {
            Issue.record("expected packUnreadable, got \(String(describing: result.candidateRejection))")
            return
        }
    }
}
