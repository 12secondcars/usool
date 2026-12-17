import Foundation
import Testing
@testable import UsoolPlatform

/// G2-54: every kept field has a declared shape; a value that does not match is dropped. None of these is real.
@Suite("G2-54 SP-5 the scrubber keeps a field only in its declared shape")
struct CrashScrubberShapeTests {
    struct ShapeCase {
        let shape: CrashTextShape
        let good: [String]
        let bad: [String]

        init(_ shape: CrashTextShape, _ good: [String], _ bad: [String]) {
            self.shape = shape
            self.good = good
            self.bad = bad
        }
    }

    /// Clock times with seconds that carry a fraction. Dropped in every field, with no clock exemption.
    static let clockTimes = [
        "12:34:43.65321",
        "00:00:43.65321 00:00:79.38318",
        "12:34:43.65,12:34:79.38",
        "99:99:43.65321",
    ]

    /// Decimal digits and decimal marks from other scripts.
    static let foreignDecimals = [
        "\u{9EA}\u{9E9}.\u{9EC}\u{9EB}\u{9E9}\u{9E8}\u{9E7}",
        "\u{96A}\u{969}.\u{96C}\u{96B}\u{969}\u{968}\u{967}",
        "\u{FF14}\u{FF13}.\u{FF16}\u{FF15}\u{FF13}\u{FF12}\u{FF11}",
        "43\u{FF0E}65321",
        "43\u{FF0C}65321",
        "43\u{FF0E}65,-79\u{FF0E}38",
    ]

    /// Puts `text` in every kept string field of an event and returns what the scrubber leaves.
    private func scrubbing(everyStringField text: String) -> CrashEvent {
        var event = CrashEvent()
        event.eventID = text
        event.level = text
        event.platform = text
        event.release = text
        event.dist = text
        event.environment = text
        event.sdk = CrashEvent.SDKInfo(name: text, version: text)
        let frame = CrashEvent.Frame(
            function: text, module: text, package: text, filename: text, instructionAddress: text
        )
        event.exceptions = [
            CrashEvent.Exception(type: text, value: nil, mechanismType: text, frames: [frame]),
        ]
        event.threads = [CrashEvent.Thread(id: 1, frames: [CrashEvent.Frame(instructionAddress: text)])]
        event.debugImages = [
            CrashEvent.DebugImage(type: text, uuid: text, imageAddress: text, imageSize: 1, codeFile: text),
        ]
        var contexts = CrashEvent.Contexts()
        for (context, shapes) in CrashScrubber.contextShapes {
            contexts[context] = Dictionary(uniqueKeysWithValues: shapes.keys.map { ($0, .string(text)) })
        }
        event.contexts = contexts
        return event
    }

    @Test("A clock time with fractional seconds is dropped in every field")
    func clockTimesAreDropped() {
        for text in Self.clockTimes {
            let scrubbed = CrashScrubber.scrub(scrubbing(everyStringField: text), build: .test)
            let dump = String(reflecting: scrubbed)
            #expect(!dump.contains(text), "\(text) survived")
            #expect(scrubbed.contexts.isEmpty, "\(text) kept a context value")
        }
    }

    @Test("The backstop sees these clock times as locations on its own")
    func backstopSeesClockTimes() {
        for text in Self.clockTimes {
            #expect(CrashScrubber.holdsCoordinates(text), "\(text)")
        }
    }

    @Test("Decimal digits and marks from other scripts are dropped, in every field and by the backstop")
    func foreignDecimalsAreDropped() {
        for text in Self.foreignDecimals {
            #expect(CrashScrubber.holdsCoordinates(text), "backstop missed \(text)")
            let scrubbed = CrashScrubber.scrub(scrubbing(everyStringField: text), build: .test)
            #expect(!String(reflecting: scrubbed).contains(text), "\(text) survived")
        }
    }

    @Test("An app start time must be a whole ISO time and is cut to whole seconds")
    func appStartTime() {
        func scrubbedTime(_ text: String) -> CrashEvent.ContextValue? {
            var event = CrashEvent()
            event.contexts = ["app": ["app_start_time": .string(text)]]
            return CrashScrubber.scrub(event, build: .test).contexts["app"]?["app_start_time"]
        }
        #expect(scrubbedTime("2026-11-30T00:50:00.123Z") == .string("2026-11-30T00:50:00Z"))
        #expect(scrubbedTime("2026-11-30T00:50:00Z") == .string("2026-11-30T00:50:00Z"))
        for bad in Self.clockTimes + [
            "2026-11-30T00:50:00.1234567Z", "2026-11-30T00:50:00.123", "x 2026-11-30T00:50:00Z",
            "2026-11-30T00:50:00Z x", "2026-13-30T00:50:00Z", "2026-11-30T24:50:00Z", "2026-11-30 00:50:00Z",
            "2026-11-30T00:50:00.123Z\n43.65", "\u{661}\u{662}26-11-30T00:50:00Z",
        ] {
            #expect(scrubbedTime(bad) == nil, "kept \(bad)")
        }
    }

    @Test("A non-integral number in a context is dropped; an integral one stays whole")
    func numbersAreIntegers() throws {
        var event = CrashEvent()
        event.contexts = [
            "device": [
                "free_memory": .double(43.65321), "memory_size": .double(-79.38318),
                "usable_memory": .double(5_000_000_000), "simulator": .double(1),
            ],
        ]
        let device = try #require(CrashScrubber.scrub(event, build: .test).contexts["device"])
        #expect(device["free_memory"] == nil)
        #expect(device["memory_size"] == nil)
        #expect(device["usable_memory"] == .int(5_000_000_000))
        #expect(device["simulator"] == nil, "a number where a flag belongs")
        var outOfRange = CrashEvent()
        outOfRange.contexts = ["device": ["free_memory": .int(-1), "memory_size": .int(Int.max)]]
        #expect(CrashScrubber.scrub(outOfRange, build: .test).contexts["device"] == nil)
        var wrongKind = CrashEvent()
        wrongKind.contexts = ["device": ["free_memory": .string("1000"), "arch": .int(7)]]
        #expect(CrashScrubber.scrub(wrongKind, build: .test).contexts["device"] == nil)
    }

    @Test("Symbol strings are not sent: the server symbolicates from the debug image and the address")
    func symbolsAreNotKept() throws {
        var event = CrashEvent()
        event.exceptions = [
            CrashEvent.Exception(
                type: "E", value: nil, mechanismType: nil,
                frames: [
                    CrashEvent.Frame(
                        function: "PlantedFunction", module: "PlantedModule", package: "PlantedPackage",
                        filename: "PlantedFile.swift", lineNumber: 7, instructionAddress: "0x102a3c4f0"
                    ),
                    CrashEvent.Frame(function: "OnlyASymbol"),
                    CrashEvent.Frame(instructionAddress: "0x1; planted"),
                ]
            ),
        ]
        let frames = try #require(CrashScrubber.scrub(event, build: .test).exceptions.first?.frames)
        #expect(frames == [CrashEvent.Frame(instructionAddress: "0x102a3c4f0")])
    }

    @Test("Each shape accepts its good values and refuses its near misses")
    func shapeTable() {
        let notHex32: [String] = ["9F3C1D2E4B5A46789ABCDEF012345678", "9f3c", "g" + String(repeating: "0", count: 31)]
        let notUUID: [String] = ["7D0B6C1A3C1D3D5F9C3B0A1B2C3D4E5F", "7D0B6C1A-3C1D-3D5F-9C3B-0A1B2C3D4E5G"]
        let notAddress: [String] = ["0X1", "0x", "0x10000000000000000", "0xABC", "102a3c4f0", "0x1 "]
        let notVersion: [String] = ["", "1.", ".1", "1..2", "1.2.3.4.5", "1234.1", "1.0-beta", "\u{661}.\u{660}"]
        let table: [ShapeCase] = [
            ShapeCase(.lowerHex(length: 32), ["9f3c1d2e4b5a46789abcdef012345678"], notHex32),
            ShapeCase(.uuid, ["7D0B6C1A-3C1D-3D5F-9C3B-0A1B2C3D4E5F"], notUUID),
            ShapeCase(.hexAddress, ["0x0", "0x0000000102a3c4f0"], notAddress),
            ShapeCase(.version, ["1", "1.0", "9.37.0", "12.34.56.78"], notVersion),
            ShapeCase(
                .release(bundleID: "app.usool.ios"), ["app.usool.ios@1.0.0+42", "app.usool.ios@1.0.0"],
                [
                    "app.usool.ios@1.0.0+", "org.usool.app@1.0.0", "app.usool.ios@x", "app.usool.ios@1.0.0+12345678901",
                    "app.usool.ios@1.0.0+42 x", "app.usool.ios", "xapp.usool.ios@1.0.0", "app.usool.ios@1.0.0\n43.65",
                ]
            ),
            ShapeCase(.osBuild, ["23B85", "23A5287g"], ["23b85", "B85", "23B", "23B85 x"]),
            ShapeCase(.deviceModel, ["iPhone17,1", "iPad13,16"], ["iPhone17", "iPhone,1", "Planted1,1", "iPhone17,1 "]),
            ShapeCase(.boardID, ["D93AP", "N104AP"], ["d93ap", "D93", "D93AP-x"]),
            ShapeCase(
                .digits(maxLength: 10), ["0", "42", "1234567890"], ["", "12345678901", "4 2", "-1", "\u{664}\u{662}"]
            ),
            ShapeCase(.oneOf(["fatal", "error"]), ["fatal"], ["Fatal", "fatal ", "fatal\n"]),
        ]
        for entry in table {
            for text in entry.good { #expect(entry.shape.accept(text) == text, "\(entry.shape) refused \(text)") }
            for text in entry.bad { #expect(entry.shape.accept(text) == nil, "\(entry.shape) kept \(text)") }
        }
        let names = CrashTextShape.identifier(maxLength: 100, allowDigits: true)
        for text in ["NSRangeException", "Swift.DecodingError", "EXC_BAD_ACCESS", "$s4Usool3FooV"] {
            #expect(names.accept(text) == text, Comment(rawValue: text))
        }
        let badNames: [String] = [
            "", "has space", "1Leading", "a-b", "a:b", "a\u{301}", String(repeating: "a", count: 101), "Err12345",
        ]
        for text in badNames {
            #expect(names.accept(text) == nil, Comment(rawValue: text))
        }
        #expect(CrashTextShape.identifier(maxLength: 40, allowDigits: false).accept("mach") == "mach")
        #expect(CrashTextShape.identifier(maxLength: 40, allowDigits: false).accept("mach2") == nil)
    }

    @Test("Every context key the scrubber keeps has a shape, and kernel_version is not one of them")
    func registry() {
        #expect(Set(CrashScrubber.contextShapes.keys) == ["os", "device", "app"])
        #expect(CrashScrubber.contextShapes["os"]?["kernel_version"] == nil)
        #expect(Set(CrashScrubber.contextShapes["os"].map { Array($0.keys) } ?? []) == ["name", "version", "build"])
    }

    @Test("Real device values keep their shapes")
    func realDeviceValues() throws {
        var event = CrashEvent()
        event.contexts = [
            "os": ["name": .string("iOS"), "version": .string("26.1"), "build": .string("23B85")],
            "device": [
                "model": .string("iPhone17,1"), "model_id": .string("D93AP"), "arch": .string("arm64e"),
                "thermal_state": .string("nominal"), "memory_size": .int(8_000_000_000),
            ],
            "app": [
                "app_version": .string("1.0.0"), "app_build": .string("42"), "build_type": .string("test"),
                "in_foreground": .bool(true),
            ],
        ]
        #expect(CrashScrubber.scrub(event, build: .test).contexts == event.contexts)
    }

    /// The values Sentry 9.37.0 writes (SentryScopeContextEnricher.swift:190-215, read 16 Dec 2026).
    /// "testflight" is never produced: a TestFlight build reports "test".
    @Test("build_type keeps the seven values Sentry 9.37.0 writes and nothing else")
    func buildTypes() {
        func scrubbedType(_ text: String) -> CrashEvent.ContextValue? {
            var event = CrashEvent()
            event.contexts = ["app": ["build_type": .string(text)]]
            return CrashScrubber.scrub(event, build: .test).contexts["app"]?["build_type"]
        }
        for good in ["simulator", "debug", "enterprise", "adhoc", "test", "app store", "unknown"] {
            #expect(scrubbedType(good) == .string(good), "dropped \(good)")
        }
        for bad in ["testflight", "TestFlight", "release", "app store ", "App Store", ""] {
            #expect(scrubbedType(bad) == nil, "kept \(bad)")
        }
    }
}
