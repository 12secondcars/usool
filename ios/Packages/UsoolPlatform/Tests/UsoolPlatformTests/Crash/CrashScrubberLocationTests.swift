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
        let scrubbed = try #require(CrashScrubber.scrub(event).exceptions.first)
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
            event.contexts = ["os": ["kernel_version": .string(text), "name": .string("iOS")]]
            event.release = text
            let scrubbed = CrashScrubber.scrub(event)
            #expect(scrubbed.contexts["os"]?["kernel_version"] == nil, "kept: \(text)")
            #expect(scrubbed.release == nil, "kept: \(text)")
        }
    }

    @Test("Real version strings and times are still kept")
    func legitimateNumbersStay() {
        let kernel = "Darwin Kernel Version 25.6.0: Tue Nov 25 21:27:41 PST 2026; "
            + "root:xnu-12377.41.6~2/RELEASE_ARM64_T8132"
        let kept = [
            kernel, "9.37.0", "2026-11-30T00:50:00Z", "2026-11-30T00:50:00.123Z", "2026-11-30T00:50:00.000Z",
            "1.0.0+42", "org.usool.app@1.0.0+42", "26.1", "23B85",
        ]
        for text in kept {
            var event = CrashEvent()
            event.contexts = [
                "os": ["kernel_version": .string(text)],
                "app": ["app_start_time": .string(text)],
            ]
            event.sdk = CrashEvent.SDKInfo(name: "sentry.cocoa", version: text)
            let scrubbed = CrashScrubber.scrub(event)
            #expect(scrubbed.contexts["os"]?["kernel_version"] == .string(text), "dropped: \(text)")
            #expect(scrubbed.contexts["app"]?["app_start_time"] == .string(text), "dropped: \(text)")
            #expect(scrubbed.sdk?.version == text, "dropped: \(text)")
        }
    }

    @Test("Release, dist and environment must look like identifiers; free text there is dropped")
    func releaseShape() {
        var event = CrashEvent()
        event.release = Planted.note
        event.dist = "42 \(Planted.note)"
        event.environment = "prod uction"
        let scrubbed = CrashScrubber.scrub(event)
        #expect(scrubbed.release == nil)
        #expect(scrubbed.dist == nil)
        #expect(scrubbed.environment == nil)
        var good = CrashEvent()
        good.release = "org.usool.app@1.0.0+42"
        good.dist = "42"
        good.environment = "production"
        #expect(CrashScrubber.scrub(good).release == "org.usool.app@1.0.0+42")
        #expect(CrashScrubber.scrub(good).environment == "production")
    }

    @Test("Install paths are cut to start at the .app bundle; system paths stay; others lose their directories")
    func paths() throws {
        let install = "/private/var/containers/Bundle/Application/6F1D2C3B-0000-4000-8000-ABCDEF012345/Usool.app/Usool"
        let framework = "/private/var/containers/Bundle/Application/6F1D2C3B-0000-4000-8000-ABCDEF012345"
            + "/Usool.app/Frameworks/Sentry.framework/Sentry"
        let simulator = "/Users/planted/Library/Developer/CoreSimulator/Devices/ABC/data/Containers/Bundle"
            + "/Application/DEF/Usool.app/Usool"
        let uikit = "/System/Library/Frameworks/UIKitCore.framework/UIKitCore"
        let table: [(String, String)] = [
            (install, "Usool.app/Usool"),
            (framework, "Usool.app/Frameworks/Sentry.framework/Sentry"),
            (simulator, "Usool.app/Usool"),
            ("/usr/lib/libobjc.A.dylib", "/usr/lib/libobjc.A.dylib"),
            (uikit, uikit),
            ("/Users/planted-name/Dev/Usool/NotesStore.swift", "NotesStore.swift"),
            ("/System/../Users/planted-name/x.dylib", "x.dylib"),
            ("Usool.app/Usool", "Usool.app/Usool"),
            ("UIKitCore", "UIKitCore"),
        ]
        for (input, expected) in table {
            var event = CrashEvent()
            event.debugImages = [CrashEvent.DebugImage(type: "macho", codeFile: input)]
            event.exceptions = [
                CrashEvent.Exception(
                    type: "E", value: nil, mechanismType: nil,
                    frames: [CrashEvent.Frame(function: "f", package: input, filename: input)]
                ),
            ]
            let scrubbed = CrashScrubber.scrub(event)
            #expect(scrubbed.debugImages.first?.codeFile == expected, "\(input)")
            #expect(scrubbed.exceptions.first?.frames.first?.package == expected, "\(input)")
            #expect(scrubbed.exceptions.first?.frames.first?.filename == expected, "\(input)")
            #expect(!String(reflecting: scrubbed).contains("planted"), "\(input)")
            #expect(!String(reflecting: scrubbed).contains("6F1D2C3B"), "\(input)")
        }
    }
}
