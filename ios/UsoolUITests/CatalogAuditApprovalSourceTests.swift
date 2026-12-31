import Foundation
import XCTest

/// The Arabic in an audit approval is not typed by hand: it must equal, scalar for scalar, the reviewed string in
/// the app's String Catalog. Pure test, no device; it reads the catalog from the repository through `#filePath`.
final class CatalogAuditApprovalSourceTests: XCTestCase {
    private func catalogValue(_ key: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let url = root.appendingPathComponent("Usool/Resources/Localizable.xcstrings")
        let json = try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any]
        let strings = try XCTUnwrap(json?["strings"] as? [String: Any])
        let entry = try XCTUnwrap(strings[key] as? [String: Any], "\(key) is not in the String Catalog")
        let localizations = try XCTUnwrap(entry["localizations"] as? [String: Any])
        let english = try XCTUnwrap(localizations["en"] as? [String: Any])
        let unit = try XCTUnwrap(english["stringUnit"] as? [String: Any])
        return try XCTUnwrap(unit["value"] as? String)
    }

    private func scalars(_ text: String) -> [UInt32] { text.unicodeScalars.map(\.value) }

    func testTheOpeningPhraseApprovalIsTheReviewedString() throws {
        let approved = try catalogValue("opening.sadaqahJariyah")
        let labels = CatalogAuditApprovals.knownFalsePositives.keys
            .filter { $0.page == "SplashDedication" }.map(\.label)
        XCTAssertEqual(labels.count, 1)
        XCTAssertEqual(scalars(labels.first ?? ""), scalars(approved))
    }

    /// The `takbir` the audit matches by label is the one the component catalog draws: `PreviewSamples.takbir` in
    /// UsoolUI. Read from that source file's literal, not typed, so the two cannot drift apart.
    func testTheTakbirApprovalIsThePreviewSamplesTakbir() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Packages")
        let url = root.appendingPathComponent("UsoolUI/Sources/UsoolUI/Previews/PreviewSamples.swift")
        let source = try String(contentsOf: url, encoding: .utf8)
        let line = try XCTUnwrap(
            source.split(separator: "\n").first { $0.contains("static let takbir =") },
            "PreviewSamples.takbir is not in \(url.path)")
        let parts = line.split(separator: "\"", omittingEmptySubsequences: false)
        XCTAssertEqual(parts.count, 3, "expected one string literal on the line: \(line)")
        let literal = String(parts.count == 3 ? parts[1] : "")
        XCTAssertFalse(literal.isEmpty)
        XCTAssertEqual(scalars(CatalogAuditApprovals.takbir), scalars(literal))
    }
}
