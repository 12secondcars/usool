import Foundation
import SwiftData

public struct LessonProgressRecord: Sendable, Equatable {
    public let lessonId: String
    public let status: LessonStatus
    public let startedAt: Date?
    public let completedAt: Date?
    public let lastBlockId: String?
    public let contentVersion: String

    init(_ model: LessonProgress) {
        lessonId = model.lessonId
        status = LessonStatus(rawValue: model.status) ?? .notStarted
        startedAt = model.startedAt
        completedAt = model.completedAt
        lastBlockId = model.lastBlockId
        contentVersion = model.contentVersion
    }
}

public actor LessonProgressRepository {
    private let context: ModelContext

    public init(container: ModelContainer) {
        context = ModelContext(container)
    }

    public func all() -> [LessonProgressRecord] {
        ((try? context.fetch(FetchDescriptor<LessonProgress>())) ?? []).map(LessonProgressRecord.init)
    }

    public func progress(for lessonId: String) -> LessonProgressRecord? {
        (try? row(lessonId)).flatMap { $0 }.map(LessonProgressRecord.init)
    }

    public func completedLessonIds() -> Set<String> {
        Set(all().filter { $0.status == .completed }.map(\.lessonId))
    }

    /// Marks a lesson in progress. A completed lesson stays completed.
    public func start(lessonId: String, contentVersion: String, at date: Date) throws {
        if let existing = try row(lessonId) {
            if existing.status == LessonStatus.notStarted.rawValue {
                existing.status = LessonStatus.inProgress.rawValue
                existing.startedAt = date
            }
        } else {
            context.insert(LessonProgress(
                lessonId: lessonId, status: LessonStatus.inProgress.rawValue,
                startedAt: date, contentVersion: contentVersion
            ))
        }
        try context.save()
    }

    public func setLastBlock(_ blockId: String, lessonId: String) throws {
        try row(lessonId)?.lastBlockId = blockId
        try context.save()
    }

    public func complete(lessonId: String, contentVersion: String, at date: Date) throws {
        if let existing = try row(lessonId) {
            existing.status = LessonStatus.completed.rawValue
            existing.completedAt = date
            existing.startedAt = existing.startedAt ?? date
            existing.contentVersion = contentVersion
        } else {
            context.insert(LessonProgress(
                lessonId: lessonId, status: LessonStatus.completed.rawValue,
                startedAt: date, completedAt: date, contentVersion: contentVersion
            ))
        }
        try context.save()
    }

    private func row(_ lessonId: String) throws -> LessonProgress? {
        var descriptor = FetchDescriptor<LessonProgress>(predicate: #Predicate { $0.lessonId == lessonId })
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }
}

public struct CheckinAttemptRecord: Sendable, Equatable {
    public let lessonId: String
    public let attemptNo: Int
    public let score: Int
    public let total: Int
    public let answers: [Int]
    public let createdAt: Date

    init(_ model: CheckinAttempt) {
        lessonId = model.lessonId
        attemptNo = model.attemptNo
        score = model.score
        total = model.total
        answers = model.answers
        createdAt = model.createdAt
    }
}

public actor CheckinRepository {
    private let context: ModelContext

    public init(container: ModelContainer) {
        context = ModelContext(container)
    }

    public func all() -> [CheckinAttemptRecord] {
        let sort = [SortDescriptor(\CheckinAttempt.createdAt), SortDescriptor(\CheckinAttempt.attemptNo)]
        let rows = (try? context.fetch(FetchDescriptor<CheckinAttempt>(sortBy: sort))) ?? []
        return rows.map(CheckinAttemptRecord.init)
    }

    public func attempts(for lessonId: String) -> [CheckinAttemptRecord] {
        all().filter { $0.lessonId == lessonId }.sorted { $0.attemptNo < $1.attemptNo }
    }

    /// Stores an attempt and numbers it after the lesson's earlier ones.
    @discardableResult
    public func record(
        lessonId: String, score: Int, total: Int, answers: [Int], at date: Date
    ) throws -> CheckinAttemptRecord {
        let next = (attempts(for: lessonId).map(\.attemptNo).max() ?? 0) + 1
        let model = CheckinAttempt(
            lessonId: lessonId, attemptNo: next, score: score, total: total, answers: answers, createdAt: date
        )
        context.insert(model)
        try context.save()
        return CheckinAttemptRecord(model)
    }
}

public struct ReflectionNoteRecord: Sendable, Equatable {
    public let lessonId: String
    public let text: String
    public let updatedAt: Date

    init(_ model: ReflectionNote) {
        lessonId = model.lessonId
        text = model.text
        updatedAt = model.updatedAt
    }
}

/// Private reflection notes, one per lesson. They sit in the app's store, which uses
/// `.complete` file protection (`UsoolModelContainer.onDisk`).
public actor ReflectionRepository {
    public static let fileProtection = UsoolModelContainer.storeProtection

    private let context: ModelContext

    public init(container: ModelContainer) {
        context = ModelContext(container)
    }

    public func all() -> [ReflectionNoteRecord] {
        ((try? context.fetch(FetchDescriptor<ReflectionNote>())) ?? []).map(ReflectionNoteRecord.init)
    }

    public func note(for lessonId: String) -> ReflectionNoteRecord? {
        (try? row(lessonId)).flatMap { $0 }.map(ReflectionNoteRecord.init)
    }

    /// Creates or replaces the lesson's note.
    public func save(lessonId: String, text: String, at date: Date) throws {
        if let existing = try row(lessonId) {
            existing.text = text
            existing.updatedAt = date
        } else {
            context.insert(ReflectionNote(lessonId: lessonId, text: text, updatedAt: date))
        }
        try context.save()
    }

    public func delete(lessonId: String) throws {
        if let existing = try row(lessonId) {
            context.delete(existing)
            try context.save()
        }
    }

    private func row(_ lessonId: String) throws -> ReflectionNote? {
        var descriptor = FetchDescriptor<ReflectionNote>(predicate: #Predicate { $0.lessonId == lessonId })
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }
}
