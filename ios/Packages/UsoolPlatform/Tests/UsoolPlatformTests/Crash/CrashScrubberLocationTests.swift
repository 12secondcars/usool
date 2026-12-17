import Foundation
import Testing
@testable import UsoolPlatform

@Suite("G2-51 SP-5 the scrubber and locations: coordinates, names and install paths")
struct CrashScrubberLocationTests {
    @Test("A coordinate pair or a single precise number in the exception type or mechanism type is not kept")
    func exceptionAndMechanismCoordinates() throws {
        var event = CrashEvent()
        event.exceptions = [
            CrashEvent.Exception(
                type: "43.65321:-79.38318", value: nil, mechanismType: "lat43.65321-lon-79.38318", frames: []
            ),
        ]
        let scrubbed = try #require(CrashScrubber.scrub(event, build: .test).exceptions.first)
        #expect(scrubbed.type == "Unknown")
        #expect(scrubbed.mechanismType == nil)
    }

    @Test("Coordinates in other shapes are dropped: 2 dp pair, comma decimals, a single precise number")
    func coordinateShapes() {
        let leaking = [
            "1.0 43.65,-79.38",
            "43,65321 ; -79,38318",
            "43.65321",
            "-79,38318",
            "lat 43.65 lon -79.38",
            "\u{664}\u{663}.\u{666}\u{665}\u{663}\u{662}\u{661}",
            "\u{6F4}\u{6F3}.\u{6F6}\u{6F5}\u{6F3}\u{6F2}\u{6F1}",
            "\u{664}\u{663}.\u{666}\u{665}, -\u{667}\u{669}.\u{663}\u{668}",
            "43\u{66B}65321",
        ]
        for text in leaking {
            var event = CrashEvent()
            event.contexts = ["os": ["version": .string(text), "name": .string("iOS")]]
            event.release = text
            let scrubbed = CrashScrubber.scrub(event, build: .test)
            #expect(scrubbed.contexts["os"]?["version"] == nil, "kept: \(text)")
            #expect(scrubbed.release == nil, "kept: \(text)")
        }
    }

    @Test("Real versions and times are still kept; an app start time is cut to whole seconds")
    func legitimateNumbersStay() {
        for text in ["9.37.0", "1.0.0", "26.1", "26"] {
            var event = CrashEvent()
            event.contexts = ["app": ["app_version": .string(text)]]
            let kept = CrashScrubber.scrub(event, build: .test).contexts["app"]?["app_version"]
            #expect(kept == .string(text), "\(text)")
        }
        for text in ["26", "26.1", "26.1.1", "29.9", "39.0.1"] {
            var event = CrashEvent()
            event.contexts = ["os": ["version": .string(text)]]
            #expect(CrashScrubber.scrub(event, build: .test).contexts["os"]?["version"] == .string(text), "\(text)")
        }
        var sdk = CrashEvent()
        sdk.sdk = CrashEvent.SDKInfo(name: "sentry.cocoa", version: CrashScrubber.sdkVersion)
        #expect(CrashScrubber.scrub(sdk, build: .test).sdk?.version == "9.37.0")
        let times = [
            ("2026-11-30T00:50:00Z", "2026-11-30T00:50:00Z"),
            ("2026-11-30T00:50:00.123Z", "2026-11-30T00:50:00Z"),
            ("2026-11-30T00:50:00.000000Z", "2026-11-30T00:50:00Z"),
        ]
        for (input, expected) in times {
            var event = CrashEvent()
            event.contexts = ["app": ["app_start_time": .string(input)]]
            let kept = CrashScrubber.scrub(event, build: .test).contexts["app"]?["app_start_time"]
            #expect(kept == .string(expected), "\(input)")
        }
        // Sentry 9.37.0 always writes UTC with Z; an offset would reveal the time zone, so it is dropped.
        for offset in [
            "2026-11-29T19:50:00.5-05:00", "2026-11-29T19:50:00+0530", "2026-11-29T19:50:00+05:30",
            "2026-11-29T19:50:00-0500", "2026-11-29T19:50:00+00:00",
        ] {
            var event = CrashEvent()
            event.contexts = ["app": ["app_start_time": .string(offset)]]
            #expect(CrashScrubber.scrub(event, build: .test).contexts["app"]?["app_start_time"] == nil, "\(offset)")
        }
    }

    @Test("Release, dist and environment must look like identifiers; free text there is dropped")
    func releaseShape() {
        var event = CrashEvent()
        event.release = Planted.note
        event.dist = "42 \(Planted.note)"
        event.environment = "prod uction"
        let scrubbed = CrashScrubber.scrub(event, build: .test)
        #expect(scrubbed.release == nil)
        #expect(scrubbed.dist == nil)
        #expect(scrubbed.environment == nil)
        var good = CrashEvent()
        good.release = "app.usool.ios@1.0.0+42"
        good.dist = "42"
        good.environment = "production"
        #expect(CrashScrubber.scrub(good, build: .test).release == "app.usool.ios@1.0.0+42")
        #expect(CrashScrubber.scrub(good, build: .test).environment == "production")
    }

    @Test("Install paths are cut to start at the .app bundle; system paths stay; every other path is dropped")
    func paths() throws {
        let install = "/private/var/containers/Bundle/Application/6F1D2C3B-0000-4000-8000-ABCDEF012345/Usool.app/Usool"
        let framework = "/private/var/containers/Bundle/Application/6F1D2C3B-0000-4000-8000-ABCDEF012345"
            + "/Usool.app/Frameworks/Sentry.framework/Sentry"
        let simulator = "/Users/planted/Library/Developer/CoreSimulator/Devices/ABC/data/Containers/Bundle"
            + "/Application/DEF/Usool.app/Usool"
        let uikit = "/System/Library/Frameworks/UIKitCore.framework/UIKitCore"
        let dotted = "/private/var/containers/Bundle/Application/6F1D2C3B-0000-4000-8000-ABCDEF012345/Usool.app"
            + "/../../../../mobile/Containers/Data/Application/AAAA-BBBB/Documents/planted.txt"
        let volumes = "/System/Volumes/Data/private/var/mobile/Containers/Data/Application/"
            + "6F1D2C3B-0000-4000-8000-ABCDEF012345/x"
        // Sentry's docs call code_file a hint for locating the image; symbolication uses the debug id.
        let table: [(String, String?)] = [
            (install, "Usool.app/Usool"),
            (framework, "Usool.app/Frameworks/Sentry.framework/Sentry"),
            (simulator, "Usool.app/Usool"),
            ("/usr/lib/libobjc.A.dylib", "/usr/lib/libobjc.A.dylib"),
            (uikit, uikit),
            ("/Users/planted-name/Dev/Usool/NotesStore.swift", nil),
            ("/System/../Users/planted-name/x.dylib", nil),
            (dotted, nil),
            (volumes, nil),
            ("/System/Library/../../Users/planted-name/y.dylib", nil),
            ("/usr/lib/./libobjc.A.dylib", nil),
            ("/usr/libexec/helper", nil),
            ("/Users/planted-name/Josh.app/Josh", nil),
            ("Usool.app/Usool", "Usool.app/Usool"),
            ("UIKitCore", nil),
            ("/private/var/containers/Bundle/Application/X/Planted Name.app/Planted", nil),
            ("/System/Library/Frameworks/Planted Name.framework/x", nil),
        ]
        for (input, expected) in table {
            var event = CrashEvent()
            event.debugImages = [
                CrashEvent.DebugImage(type: "macho", imageAddress: "0x1000", imageSize: 0x1000, codeFile: input),
            ]
            event.exceptions = [
                CrashEvent.Exception(
                    type: "E", value: nil, mechanismType: nil,
                    frames: [
                        CrashEvent.Frame(function: "f", package: input, filename: input),
                        CrashEvent.Frame(instructionAddress: "0x1800"),
                    ]
                ),
            ]
            let scrubbed = CrashScrubber.scrub(event, build: .test)
            #expect(scrubbed.debugImages.first?.codeFile == expected, "\(input)")
            #expect(scrubbed.exceptions.first?.frames == [CrashEvent.Frame(instructionAddress: "0x1800")])
            for directory in ["planted-name", "AAAA-BBBB", "6F1D2C3B", "Containers", "mobile", "Documents"] {
                #expect(!String(reflecting: scrubbed).contains(directory), "\(input) kept \(directory)")
            }
        }
    }

    @Test("The release Sentry writes from this build's own xcconfig values is kept")
    func releaseFromTheXcconfig() throws {
        let config = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Config/Base.xcconfig")
        let lines = try String(contentsOf: config, encoding: .utf8).split(separator: "\n")
        let values = lines.reduce(into: [String: String]()) {
            let pair = $1.split(separator: "=", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
            if pair.count == 2 { $0[pair[0]] = pair[1] }
        }
        let bundleID = try #require(values["USOOL_BUNDLE_ID"])
        let version = try #require(values["MARKETING_VERSION"])
        let build = try #require(values["CURRENT_PROJECT_VERSION"])
        var event = CrashEvent()
        event.release = "\(bundleID)@\(version)+\(build)"
        #expect(CrashScrubber.scrub(event, build: CrashBuildIdentity(bundleID: bundleID)).release == event.release)
        #expect(CrashScrubber.scrub(event, build: .test).release == event.release, "the test id is the xcconfig's")
    }

    @Test("A release from another bundle id is dropped; an older version of this bundle id is kept")
    func releaseOfAnotherApp() {
        for release in ["org.usool.app@1.0.0+42", "com.example.other@0.1.0+1", "app.usool.ios.extra@0.1.0+1"] {
            var event = CrashEvent()
            event.release = release
            #expect(CrashScrubber.scrub(event, build: .test).release == nil, "kept \(release)")
        }
        var older = CrashEvent()
        older.release = "app.usool.ios@0.0.9+3"
        #expect(CrashScrubber.scrub(older, build: .test).release == "app.usool.ios@0.0.9+3")
    }

    @Test("os.version is iOS 26 or later with at most two more parts; anything else is dropped")
    func osVersionShape() {
        for bad in [
            "25.6", "9.37.0", "1.0.0", "40", "26.100", "26.1.1.1", "26.", "026", "43.653", "43.65.79.38", "26.1 ",
            "26-1", "\u{662}\u{666}.\u{661}",
        ] {
            var event = CrashEvent()
            event.contexts = ["os": ["version": .string(bad)]]
            #expect(CrashScrubber.scrub(event, build: .test).contexts["os"]?["version"] == nil, "kept \(bad)")
        }
    }

    @Test("os.build is 23 to 29, a letter, up to five digits and an optional lower-case letter")
    func osBuildShape() {
        for good in ["23B85", "23A5287g", "24A335", "29Z99999z"] {
            var event = CrashEvent()
            event.contexts = ["os": ["build": .string(good)]]
            #expect(CrashScrubber.scrub(event, build: .test).contexts["os"]?["build"] == .string(good), "\(good)")
        }
        for bad in ["22B85", "30A1", "2B85", "23B", "23B123456", "23b85", "23B85 x", "23B85\n"] {
            var event = CrashEvent()
            event.contexts = ["os": ["build": .string(bad)]]
            #expect(CrashScrubber.scrub(event, build: .test).contexts["os"]?["build"] == nil, "kept \(bad)")
        }
    }

    @Test("The SDK version is the pinned one and no other")
    func sdkVersionIsPinned() {
        #expect(CrashScrubber.sdkVersion == "9.37.0")
        for other in ["9.37.1", "9.36.0", "10.0.0", "26.1", "9.37", "9.37.0.0", "1.0.0"] {
            var event = CrashEvent()
            event.sdk = CrashEvent.SDKInfo(name: "sentry.cocoa", version: other)
            #expect(CrashScrubber.scrub(event, build: .test).sdk == nil, "kept \(other)")
        }
    }

    @Test("The mechanism type is one of the SDK's own constants; any other word is dropped")
    func mechanismTypeIsClosed() {
        let closed: Set<String> = ["mach", "signal", "nsexception", "cpp_exception", "watchdog_termination"]
        #expect(CrashScrubber.mechanismTypes == closed)
        for good in closed {
            var event = CrashEvent()
            event.exceptions = [CrashEvent.Exception(type: "E", value: nil, mechanismType: good, frames: [])]
            #expect(CrashScrubber.scrub(event, build: .test).exceptions.first?.mechanismType == good, "\(good)")
        }
        let bads: [String] = [
            "Mach", "machx", "PlantedWord", "wept", "mach ", "lat", "user_reported_note", "",
            "NSException", "user", "generic", "AppHang",
        ]
        for bad in bads {
            var event = CrashEvent()
            event.exceptions = [CrashEvent.Exception(type: "E", value: nil, mechanismType: bad, frames: [])]
            #expect(CrashScrubber.scrub(event, build: .test).exceptions.first?.mechanismType == nil, "kept \(bad)")
        }
    }
}
