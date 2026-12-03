import Foundation
import Testing
@testable import UsoolContent

/// Red tests from the second doubt review (G1-36, the correction-pack rule). Each one is a defect for the owner to
/// fix; never skip or loosen it. Every candidate here verifies against its own manifest, as one built by mistake or
/// replaced in Storage would: there is no signature, so the loader's own checks are all that stand in the way.
struct Doubt2ContentLoaderTests {
    let appVersion = "1.0.0"

    /// `ContentLoader` says a downloaded pack "is used only if it verifies completely". A pack that is consistent
    /// with its manifest but no longer holds a lesson the bundled pack has (here the last lesson of stage 7, with
    /// the stage's list and the previous lesson's "Next" made to match) is accepted: the lesson vanishes from the
    /// path, with any progress, note or check-in the user has for it.
    @Test("CT-12 doubt2: a candidate that drops a lesson the bundled pack has is refused; the bundled pack is used")
    func candidateDroppingALessonIsRefused() throws {
        let bundled = try ContentLoader.load(bundled: PackFactory.bundled(), appVersion: appVersion).store
        let dropped = try #require(bundled.stages.last?.lessonIds.last)
        let candidate = try PackFactory.candidate(
            pack: { pack in
                var lessons = pack.objects("lessons").filter { $0["id"] as? String != dropped }
                for index in lessons.indices {
                    if let next = lessons[index]["next"] as? [String: Any], next["lessonId"] as? String == dropped {
                        lessons[index]["next"] = ["label": next["label"] ?? ""]
                    }
                }
                pack["lessons"] = lessons
                pack["stages"] = pack.objects("stages").map { stage in
                    var stage = stage
                    stage["lessonIds"] = (stage["lessonIds"] as? [String] ?? []).filter { $0 != dropped }
                    return stage
                }
                pack["checkIns"] = pack.objects("checkIns").filter { $0["lessonId"] as? String != dropped }
            },
            manifest: { $0["lessonCount"] = ($0["lessonCount"] as? Int ?? 0) - 1 }
        )

        let result = try ContentLoader.load(
            bundled: PackFactory.bundled(), candidate: candidate, appVersion: appVersion
        )

        #expect(result.source == .bundled, "the downloaded pack without lesson \(dropped) was used")
        #expect(result.store.lesson(id: dropped) != nil)
        #expect(result.candidateRejection != nil)
    }

    /// Release builds decode with `ContentDecodingOptions.standard`, which skips unknown block types (right for the
    /// bundled pack, which has nothing to fall back to). `load` hands the same options to the candidate, so a
    /// correction pack carrying a block type this app does not know (a manifest whose `minAppVersion` is too low)
    /// is accepted and its lesson is shown with that block missing, here a Quran block.
    @Test("CT-12 doubt2: under the release policy, a candidate with an unknown block type is refused, not shown cut")
    func candidateWithAnUnknownBlockIsRefusedInRelease() throws {
        var renamed: String?
        let candidate = try PackFactory.candidate(pack: { pack in
            var lessons = pack.objects("lessons")
            guard let lesson = lessons.firstIndex(where: { lesson in
                lesson.objects("blocks").contains { $0["type"] as? String == "quran" }
            }) else { return }
            var blocks = lessons[lesson].objects("blocks")
            if let block = blocks.firstIndex(where: { $0["type"] as? String == "quran" }) {
                blocks[block]["type"] = "quranFromANewerApp"
                renamed = lessons[lesson]["id"] as? String
            }
            lessons[lesson]["blocks"] = blocks
            pack["lessons"] = lessons
        })
        let lessonId = try #require(renamed, "the bundled pack has a Quran block to rename")
        let release = ContentDecodingOptions(unknownBlocks: .skip(report: { _ in }))

        let result = try ContentLoader.load(
            bundled: PackFactory.bundled(), candidate: candidate, appVersion: appVersion, options: release
        )

        let blocks = result.store.lesson(id: lessonId)?.blocks.count ?? 0
        #expect(result.source == .bundled, "the downloaded pack was used; lesson \(lessonId) shows \(blocks) blocks")
        #expect(result.candidateRejection != nil)
    }
}
