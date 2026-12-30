import Foundation
import Testing
@testable import UsoolPlatform

@Suite("G2-24 CrashReporter protocol, mock and no-key behaviour")
@MainActor
struct CrashReporterTests {
    @Test("No DSN: the factory returns the no-op reporter and never builds a live one")
    func noDSNGivesNoOp() {
        for dsn in [nil, "", "   ", "\n"] as [String?] {
            var liveBuilt = false
            let reporter = CrashReporters.make(dsn: dsn) { _ in
                liveBuilt = true
                return RecordingCrashReporter()
            }
            #expect(reporter is NoOpCrashReporter, "\(String(describing: dsn))")
            #expect(!liveBuilt)
        }
    }

    @Test("With a DSN the factory asks for the live reporter, handing it the DSN")
    func dsnGivesLive() {
        var received: String?
        let live = RecordingCrashReporter()
        let reporter = CrashReporters.make(dsn: " https://key@o0.ingest.example.invalid/1 ") { dsn in
            received = dsn.value
            return live
        }
        #expect(reporter === live)
        #expect(received == "https://key@o0.ingest.example.invalid/1")
    }

    @Test("A DSN never prints itself")
    func dsnIsNotPrinted() throws {
        let dsn = try #require(CrashDSN("https://key@o0.ingest.example.invalid/1"))
        #expect(!String(describing: dsn).contains("key@"))
        #expect(!String(reflecting: dsn).contains("key@"))
    }

    @Test("The no-op reporter does nothing and cannot fail")
    func noOpDoesNothing() {
        let reporter = NoOpCrashReporter()
        reporter.start()
        reporter.record(.contentBlocksSkipped(count: 1))
        reporter.stop()
        reporter.forgetInstallation()
    }

    @Test("The recording reporter: start once, record only while started, stop, forget")
    func recording() {
        let reporter = RecordingCrashReporter()
        reporter.record(.contentBlocksSkipped(count: 1))
        #expect(reporter.diagnostics.isEmpty, "not started")
        reporter.start()
        reporter.start()
        #expect(reporter.startCount == 1)
        reporter.record(.contentBlocksSkipped(count: 2))
        reporter.record(.storeOpenedReadOnly(step: .backUp, domain: .posix, code: 5))
        #expect(reporter.diagnostics == [
            .contentBlocksSkipped(count: 2), .storeOpenedReadOnly(step: .backUp, domain: .posix, code: 5),
        ])
        reporter.stop()
        reporter.record(.contentBlocksSkipped(count: 9))
        #expect(reporter.diagnostics.count == 2, "stopped")
        #expect(reporter.stopCount == 1)
        reporter.forgetInstallation()
        #expect(reporter.forgetCount == 1)
    }

    @Test("A content count below zero is not recorded")
    func negativeCount() {
        let reporter = RecordingCrashReporter()
        reporter.start()
        reporter.record(.contentBlocksSkipped(count: -1))
        #expect(reporter.diagnostics.isEmpty)
    }
}
