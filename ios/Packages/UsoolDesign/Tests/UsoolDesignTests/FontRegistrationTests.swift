import CryptoKit
import Foundation
import Testing
import UIKit
@testable import UsoolDesign

/// SOURCES.md stays beside the app's Resources (the G0 gate reads it there); tests read it from the source tree.
private let sourcesURL = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    .deletingLastPathComponent().deletingLastPathComponent()
    .appendingPathComponent("Usool/Resources/Fonts/SOURCES.md")

private func expectedHashes() throws -> [String: String] {
    let text = try String(contentsOf: sourcesURL, encoding: .utf8)
    var result: [String: String] = [:]
    for line in text.split(separator: "\n") where line.hasPrefix("| `") {
        let cells = line.split(separator: "|", omittingEmptySubsequences: true)
            .map { $0.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: "`", with: "") }
        if cells.count >= 3, cells[2].count == 64 { result[cells[0]] = cells[2] }
    }
    return result
}

@Suite("Font registration")
struct FontRegistrationTests {
    @Test func sourcesListsSixFiles() throws {
        #expect(try expectedHashes().count == 6)
    }

    @Test func bundledFilesMatchTheSha256InSourcesMd() throws {
        let expected = try expectedHashes()
        for (name, sha) in expected {
            let url = try #require(
                UsoolFonts.bundle.url(forResource: name, withExtension: nil, subdirectory: "Fonts"),
                "\(name) is not bundled"
            )
            let digest = SHA256.hash(data: try Data(contentsOf: url)).map { String(format: "%02x", $0) }.joined()
            #expect(digest == sha, "\(name) differs from SOURCES.md")
        }
    }

    @Test func registrationIsIdempotent() {
        UsoolFonts.register()
        UsoolFonts.register()
        #expect(UIFont(name: "Amiri-Regular", size: 20) != nil)
    }

    @Test(arguments: UsoolFonts.SansWeight.allCases)
    func plusJakartaSansResolvesEveryWeightUsed(weight: UsoolFonts.SansWeight) {
        UsoolFonts.register()
        let name = UsoolFonts.sansName(weight)
        #expect(name.hasPrefix(UsoolFontName.sans))
        #expect(UIFont(name: name, size: 16) != nil, "\(name) did not resolve")
    }

    @Test(arguments: UsoolFonts.SansWeight.allCases)
    func plusJakartaSansItalicResolvesEveryWeightUsed(weight: UsoolFonts.SansWeight) {
        UsoolFonts.register()
        let name = UsoolFonts.sansName(weight, italic: true)
        #expect(UIFont(name: name, size: 16) != nil, "\(name) did not resolve")
    }

    @Test(arguments: [false, true])
    func amiriResolvesBothWeights(bold: Bool) {
        UsoolFonts.register()
        let name = UsoolFonts.arabicName(bold: bold)
        #expect(name.hasPrefix(UsoolFontName.arabic))
        #expect(UIFont(name: name, size: 24) != nil, "\(name) did not resolve")
    }

    @Test func resolvedFontsAreTheBundledFamilies() throws {
        UsoolFonts.register()
        let sans = try #require(UIFont(name: UsoolFonts.sansName(.extrabold), size: 16))
        let arabic = try #require(UIFont(name: UsoolFonts.arabicName(bold: false), size: 16))
        #expect(sans.familyName == "Plus Jakarta Sans")
        #expect(arabic.familyName == "Amiri")
    }
}
