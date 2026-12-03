import Foundation
import Testing
@testable import UsoolData

struct ProfileRecordPrivacyTests {
    @Test("DB-1 a profile record never prints its intention or coordinates")
    func descriptionIsRedacted() {
        let record = ProfileRecord(
            school: "hanafi", intention: "SECRET-INTENTION", locationMode: "device",
            placeName: "Toronto", latitude: 43.653226, longitude: -79.383184, createdAt: Date()
        )
        var dumped = ""
        dump(record, to: &dumped)
        let outputs = [String(describing: record), "\(record)", String(reflecting: record), dumped]
        for output in outputs {
            #expect(!output.contains("SECRET-INTENTION"))
            #expect(!output.contains("43.65") && !output.contains("79.38"))
        }
        #expect(record.description.contains("hanafi"))
    }
}
