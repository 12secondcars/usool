import Foundation
import UsoolAPI

/// One "Report an issue with this lesson" (ARCHITECTURE §5.6): exactly the five fields `POST /report-content`
/// takes. Nothing in it identifies the person who sent it.
struct ContentReport: Equatable, Sendable {
    let lessonId: String
    let blockId: String
    let contentVersion: String
    let appVersion: String
    let message: String
}

/// Where a content report goes. A report needs a connection (PRD, Offline); nothing is kept to send later.
protocol ContentReportSender: Sendable {
    func send(_ report: ContentReport) async throws
}

/// The API's `POST /report-content`.
struct APIContentReports: ContentReportSender {
    let client: UsoolAPIClient

    func send(_ report: ContentReport) async throws {
        _ = try await client.reportContent(
            lessonId: report.lessonId, blockId: report.blockId, contentVersion: report.contentVersion,
            appVersion: report.appVersion, message: report.message
        )
    }
}

/// No server named in this build (H-44 (b)), or a throwaway store: every report fails, and the sheet says so.
struct UnavailableContentReports: ContentReportSender {
    func send(_ report: ContentReport) async throws {
        throw URLError(.cannotFindHost)
    }
}
