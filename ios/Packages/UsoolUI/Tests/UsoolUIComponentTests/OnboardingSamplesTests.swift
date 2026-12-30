import Foundation
import Testing
@testable import UsoolUI

/// The words in previews, snapshots and the catalog pages for the onboarding components are approved text. They are
/// generated (Scripts/generate_onboarding_preview_samples.py) from their sources, never typed. These tests compare
/// every sample with its source, scalar for scalar, and fail when a source moves and the file was not regenerated.
@Suite("OnboardingSamples")
struct OnboardingSamplesTests {
    private typealias Samples = OnboardingSamples

    private func scalars(_ text: String) -> [UInt32] { text.unicodeScalars.map(\.value) }

    private func same(_ sample: String, _ source: String, _ what: String) {
        #expect(
            scalars(sample) == scalars(source),
            "\(what): sample \(sample.debugDescription) is not \(source.debugDescription)"
        )
    }

    private static func repositoryRoot(_ filePath: String = #filePath) -> URL {
        // .../ios/Packages/UsoolUI/Tests/UsoolUIComponentTests/<file> -> repository root
        var url = URL(fileURLWithPath: filePath)
        for _ in 0..<6 { url.deleteLastPathComponent() }
        return url
    }

    // Welcome: the app String Catalog

    @Test func theWelcomeCopyIsByteIdenticalToTheAppCatalog() throws {
        let catalog = try CatalogReader.strings(at: CatalogReader.app)
        let pairs: [(String, String)] = [
            (Samples.welcomeTitle, "welcome.title"), (Samples.welcomeBody, "welcome.body"),
            (Samples.welcomeStartQuestion, "welcome.startQuestion"),
            (Samples.welcomeSchoolQuestion, "welcome.schoolQuestion"), (Samples.welcomeWhatsThis, "welcome.whatsThis"),
            (Samples.welcomeIntention, "welcome.intention"),
            (Samples.welcomeIntentionPlaceholder, "welcome.intentionPlaceholder"),
            (Samples.welcomeIntentionPrivacy, "welcome.intentionPrivacy"), (Samples.welcomeCta, "welcome.cta"),
            (Samples.welcomeStepLabelTemplate, "welcome.stepLabel"),
        ]
        for (sample, key) in pairs {
            same(sample, try #require(CatalogReader.value(for: key, in: catalog)), key)
        }
        // The honorific after "the Prophet" is the single character U+FDFA.
        #expect(Samples.welcomeIntention.unicodeScalars.contains { $0.value == 0xFDFA })
    }

    @Test func theStepLabelIsTheApprovedSentenceWithTheNumberFilledIn() throws {
        let template = try CatalogReader.english("welcome.stepLabel", in: CatalogReader.strings(at: CatalogReader.app))
        for step in 1...3 {
            let filled = template.replacingOccurrences(of: "{n}", with: String(step))
            same(Samples.welcomeStepLabel(step), filled, "step \(step)")
        }
        #expect(Samples.welcomeStepLabel(2) == "Step 2 of 3")
    }

    // Welcome: docs/09 section 7.2

    @Test func theStartingPointsAndSchoolNotesAreThoseOfTheContentSpec() throws {
        let spec = try String(
            contentsOf: Self.repositoryRoot().appendingPathComponent("docs/09-content-spec.md"), encoding: .utf8
        )
        let afterHeading = try #require(spec.components(separatedBy: "### 7.2 Welcome").last)
        let section = try #require(afterHeading.components(separatedBy: "### 7.3 Tour").first)
        let lines = section.components(separatedBy: "\n")
        func line(_ key: String) throws -> String {
            let prefix = "  - `\(key)`: "
            return try #require(lines.first { $0.hasPrefix(prefix) }).dropFirst(prefix.count).description
        }
        for (key, option) in zip(["new", "months", "refresh"], Samples.startOptions) {
            same("\(option.label) · \(option.sub)", try line(key), key)
        }
        same(Samples.schoolNoteUnsure, try line("unsure"), "unsure")
        same(Samples.schoolNoteMaliki, try line("maliki"), "maliki")
        #expect(Samples.startOptions.count == 3)
    }

    // Welcome: UsoolUI's catalog (the school names)

    @Test func theSchoolChipsAreKeysOfTheUIPackageCatalog() throws {
        let catalog = try CatalogReader.strings(at: CatalogReader.usoolUI)
        #expect(Samples.schoolChips.count == 5)
        for name in Samples.schoolChips {
            same(name, try #require(CatalogReader.value(for: name, in: catalog)), name)
        }
    }

    // MARK: Tour start lessons: whole titles from the lessons' front matter, in the order of each profile

    /// A scalar of the content's simple YAML: plain, or single-quoted with '' for an apostrophe.
    static func unquote(_ raw: String) -> String {
        let value = raw.trimmingCharacters(in: .whitespaces)
        guard value.hasPrefix("'"), value.hasSuffix("'"), value.count >= 2 else { return value }
        return String(value.dropFirst().dropLast()).replacingOccurrences(of: "''", with: "'")
    }

    /// The value of `key` on a YAML line such as `  - key: value` or `  key: value`; nil for any other line.
    static func value(of key: String, in line: String) -> String? {
        var trimmed = line.trimmingCharacters(in: .whitespaces)
        if trimmed.hasPrefix("- ") { trimmed = String(trimmed.dropFirst(2)) }
        let prefix = key + ": "
        return trimmed.hasPrefix(prefix) ? unquote(String(trimmed.dropFirst(prefix.count))) : nil
    }

    private func lessonTitle(_ id: String) throws -> String {
        let url = Self.repositoryRoot().appendingPathComponent("content/lessons/\(id).md")
        let lines = try String(contentsOf: url, encoding: .utf8).components(separatedBy: "\n")
        let titles = lines.prefix(40).compactMap { line in
            line.hasPrefix("title: ") ? Self.unquote(String(line.dropFirst("title: ".count))) : nil
        }
        return try #require(titles.first)
    }

    /// Per profile id, the lesson ids of `starts`, in order.
    private func startRoutes() throws -> [(id: String, lessons: [String])] {
        let url = Self.repositoryRoot().appendingPathComponent("content/tour.yaml")
        let lines = try String(contentsOf: url, encoding: .utf8).components(separatedBy: "\n")
        var result: [(id: String, lessons: [String])] = []
        var inProfiles = false
        for line in lines {
            if line == "profiles:" {
                inProfiles = true
                continue
            }
            if line == "stops:" { break }
            guard inProfiles else { continue }
            if line.hasPrefix("- id: ") {
                result.append((Self.unquote(String(line.dropFirst(6))), []))
            } else if let route = Self.value(of: "route", in: line), route.hasPrefix("lesson:") {
                result[result.count - 1].lessons.append(String(route.dropFirst("lesson:".count)))
            }
        }
        return result
    }

    @Test func theFirstThreeLessonsAreWholeTitlesFromTheLessonFilesInEachProfilesOrder() throws {
        let routes = try startRoutes()
        #expect(routes.map(\.id) == ["new", "months", "refresh"])
        #expect(Samples.tourProfiles.map(\.id) == routes.map(\.id))
        for (profile, route) in zip(Samples.tourProfiles, routes) {
            #expect(profile.startTitles.count == 3 && route.lessons.count == 3, "\(profile.id)")
            for (sample, lesson) in zip(profile.startTitles, route.lessons) {
                same(sample, try lessonTitle(lesson), "profile \(profile.id), lesson \(lesson)")
            }
        }
    }

    @Test func theStartHeadingsAreThoseOfTheContentPack() throws {
        let url = Self.repositoryRoot().appendingPathComponent("content/tour.yaml")
        let lines = try String(contentsOf: url, encoding: .utf8).components(separatedBy: "\n")
        let labels = lines.compactMap { Self.value(of: "startLabel", in: $0) }
        #expect(labels.count == 3)
        for (profile, label) in zip(Samples.tourProfiles, labels) {
            same(profile.startLabel, label, profile.id)
        }
    }

    // MARK: Tour stops: content/tour.yaml, with the profile's own fields filled in and `{lessonCount}` kept

    private struct YAMLStop {
        var key = "", tab = "", kicker = "", title = "", body = ""
        var tips: [String] = []

        mutating func set(_ key: String, _ value: String) {
            switch key {
            case "tab": tab = value
            case "kicker": kicker = value
            case "title": title = value
            default: body = value
            }
        }
    }

    private func tourFile() throws -> [String] {
        let url = Self.repositoryRoot().appendingPathComponent("content/tour.yaml")
        return try String(contentsOf: url, encoding: .utf8).components(separatedBy: "\n")
    }

    private func isProfileField(_ line: String) -> Bool {
        line.hasPrefix("  ") && !line.hasPrefix("  -") && !line.hasPrefix("   ")
    }

    private func profileFields(_ lines: [String]) -> [[String: String]] {
        var profiles: [[String: String]] = []
        var inProfiles = false
        for line in lines {
            if line == "profiles:" { inProfiles = true; continue }
            if line == "stops:" { break }
            guard inProfiles else { continue }
            if line.hasPrefix("- id: ") {
                profiles.append(["id": Self.unquote(String(line.dropFirst(6)))])
            } else if isProfileField(line), let colon = line.firstIndex(of: ":") {
                let key = line[..<colon].trimmingCharacters(in: .whitespaces)
                let value = String(line[line.index(after: colon)...])
                if !value.trimmingCharacters(in: .whitespaces).isEmpty {
                    profiles[profiles.count - 1][key] = Self.unquote(value)
                }
            }
        }
        return profiles
    }

    /// A `tab`, `kicker`, `title` or `body` line of a stop, at the two-space indent; nil for any other line.
    private func stopField(_ line: String) -> (key: String, value: String)? {
        for key in ["tab", "kicker", "title", "body"] where line.hasPrefix("  \(key): ") {
            return Self.value(of: key, in: line).map { (key, $0) }
        }
        return nil
    }

    private func yamlStops(_ lines: [String]) -> [YAMLStop] {
        var stops: [YAMLStop] = []
        var inStops = false
        var inTips = false
        for line in lines {
            if line == "stops:" { inStops = true; continue }
            guard inStops else { continue }
            if line.hasPrefix("- key: ") {
                stops.append(YAMLStop(key: Self.unquote(String(line.dropFirst(7)))))
                inTips = false
            } else if line == "  tips:" {
                inTips = true
            } else if inTips, line.hasPrefix("  - ") {
                stops[stops.count - 1].tips.append(Self.unquote(String(line.dropFirst(4))))
            } else if !stops.isEmpty, let field = stopField(line) {
                inTips = false
                stops[stops.count - 1].set(field.key, field.value)
            }
        }
        return stops
    }

    private func fill(_ text: String, _ profile: [String: String]) -> String {
        var result = text
        for (key, value) in profile { result = result.replacingOccurrences(of: "{profile.\(key)}", with: value) }
        return result
    }

    @Test func theTourStopsAreThoseOfTheContentPackForEachProfile() throws {
        let lines = try tourFile()
        let profiles = profileFields(lines)
        let stops = yamlStops(lines)
        #expect(profiles.count == 3 && stops.count == 8)
        for (sample, profile) in zip(Samples.tourProfiles, profiles) {
            #expect(sample.stops.count == stops.count, "\(sample.id)")
            for (drawn, source) in zip(sample.stops, stops) {
                let what = "\(sample.id) \(source.key)"
                same(drawn.key, source.key, what)
                same(drawn.tab, source.tab, what)
                same(drawn.kicker, fill(source.kicker, profile), what + " kicker")
                same(drawn.title, source.title, what + " title")
                same(drawn.body, fill(source.body, profile), what + " body")
                #expect(drawn.tips.count == source.tips.count, "\(what)")
                for (tip, sourceTip) in zip(drawn.tips, source.tips) {
                    same(tip, fill(sourceTip, profile), what + " tip")
                }
            }
        }
    }

    @Test func thePathStopKeepsItsLessonCountPlaceholderAndNoSampleHoldsFiftyTwo() {
        for profile in Samples.tourProfiles {
            #expect(profile.stops[2].body.contains("{lessonCount}"))
            for stop in profile.stops {
                #expect(!([stop.kicker, stop.title, stop.body] + stop.tips).joined().contains("52"))
            }
        }
    }

    @Test func theLessonCountIsTheNumberOfLessonFiles() throws {
        let folder = Self.repositoryRoot().appendingPathComponent("content/lessons")
        let files = try FileManager.default.contentsOfDirectory(atPath: folder.path).filter { $0.hasSuffix(".md") }
        #expect(Samples.lessonCount == files.count)
    }

    // No sample carries the literal marker or an em dash.

    @Test func noSampleHoldsTheTODOMarkerOrAnEmDash() {
        let everything = [
            Samples.welcomeTitle, Samples.welcomeBody, Samples.welcomeIntention, Samples.schoolNoteUnsure,
            Samples.schoolNoteMaliki, Samples.placeholderBack, Samples.placeholderContinue, Samples.placeholderNext,
            Samples.placeholderStartTour, Samples.placeholderFinish, Samples.placeholderSkip,
            Samples.placeholderTourHeader,
        ]
        for text in everything {
            #expect(!text.contains("TODO(content)"), "\(text)")
            #expect(!text.contains("\u{2014}"), "\(text)")
        }
    }

    // The placeholders say what they are: they are not approved lines borrowed into another role.
    @Test func eachPlaceholderIsSyntheticAndIsNotAnApprovedLine() throws {
        let app = try Data(
            contentsOf: Self.repositoryRoot().appendingPathComponent("ios/Usool/Resources/Localizable.xcstrings")
        )
        let appText = try #require(String(data: app, encoding: .utf8))
        for text in [
            Samples.placeholderBack, Samples.placeholderContinue, Samples.placeholderNext, Samples.placeholderStartTour,
            Samples.placeholderFinish, Samples.placeholderSkip, Samples.placeholderTourHeader,
        ] {
            #expect(text.lowercased().contains("sample"), "\(text)")
            #expect(!appText.contains("\"\(text)\""), "\(text) is an approved line")
        }
    }
}
