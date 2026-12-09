import Foundation

/// A read-only, in-memory index of one verified content pack. A value type holding only immutable data, so it
/// is `Sendable` and safe to read from any actor. Build one with `ContentLoader`.
public struct ContentStore: Sendable {
    public let pack: ContentPack
    public let manifest: Manifest

    private let lessonsById: [String: Lesson]
    private let stagesById: [String: Stage]
    private let wordsById: [String: Word]
    private let namesByNumber: [Int: DivineName]
    private let checkInsById: [String: CheckIn]
    private let checkInsByLessonId: [String: CheckIn]

    init(pack: ContentPack, manifest: Manifest) throws(ContentVerificationFailure) {
        self.pack = pack
        self.manifest = manifest
        lessonsById = try Self.index(pack.lessons, kind: "lesson") { $0.id }
        stagesById = try Self.index(pack.stages, kind: "stage") { $0.id }
        wordsById = try Self.index(pack.words, kind: "word") { $0.id }
        namesByNumber = try Self.index(pack.names, kind: "name") { $0.number }
        checkInsById = try Self.index(pack.checkIns, kind: "check-in") { $0.id }
        checkInsByLessonId = try Self.index(pack.checkIns, kind: "check-in lesson") { $0.lessonId }
    }

    private static func index<T, K: Hashable>(
        _ items: [T], kind: String, key: (T) -> K
    ) throws(ContentVerificationFailure) -> [K: T] {
        var result: [K: T] = [:]
        result.reserveCapacity(items.count)
        for item in items where result.updateValue(item, forKey: key(item)) != nil {
            throw .duplicateId(kind: kind, id: "\(key(item))")
        }
        return result
    }

    // MARK: Lookups

    /// The pack's version.
    public var version: String { pack.version }
    /// Every lesson, in pack order.
    public var lessons: [Lesson] { pack.lessons }
    public var stages: [Stage] { pack.stages }
    public var words: [Word] { pack.words }
    public var names: [DivineName] { pack.names }
    public var tour: TourFile { pack.tour }

    public func lesson(id: String) -> Lesson? { lessonsById[id] }
    public func stage(id: String) -> Stage? { stagesById[id] }
    /// The stage a lesson sits in.
    public func stage(forLesson lesson: Lesson) -> Stage? { stagesById[lesson.stageId] }
    /// A stage's lessons in path order. Ids the stage lists but the pack does not hold yet are skipped.
    public func lessons(inStage stageId: String) -> [Lesson] {
        stagesById[stageId]?.lessonIds.compactMap { lessonsById[$0] } ?? []
    }
    public func word(id: String) -> Word? { wordsById[id] }
    /// The words a lesson lists (`wordIds`), in order; ids not in the pack are skipped.
    public func words(forLesson lesson: Lesson) -> [Word] { (lesson.wordIds ?? []).compactMap { wordsById[$0] } }
    /// A Name by its number, 1 to 99.
    public func name(number: Int) -> DivineName? { namesByNumber[number] }
    public func checkIn(id: String) -> CheckIn? { checkInsById[id] }
    public func checkIn(forLesson lessonId: String) -> CheckIn? { checkInsByLessonId[lessonId] }
}
