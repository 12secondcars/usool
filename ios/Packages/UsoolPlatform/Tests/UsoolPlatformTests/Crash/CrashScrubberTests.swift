import Foundation
import Testing
@testable import UsoolPlatform

/// Text and numbers the scrubber must never let through. None of them is real.
enum Planted {
    static let note = "PLANTED-NOTE I wept after the night prayer and felt ashamed"
    static let intention = "PLANTED-INTENTION to forgive my father"
    static let coordinates = "43.65321, -79.38318"
    static let coordinateWords = "lat=43.65321&lon=-79.38318"
    static let email = "planted.person@example.invalid"
    static let hostname = "PLANTED-Josh-iPhone"

    static let markers = ["PLANTED", "43.65321", "-79.38318", "planted.person", "wept", "forgive"]
}

/// An event with note text and a coordinate pair planted in every place the ADR names, and some good fields.
func makePlantedEvent() -> CrashEvent {
    var event = CrashEvent()
    event.eventID = "9f3c1d2e4b5a46789abcdef012345678"
    event.timestamp = Date(timeIntervalSince1970: 1_796_000_000)
    event.level = "fatal"
    event.platform = "cocoa"
    event.release = "app.usool.ios@1.0.0+42"
    event.dist = "42"
    event.environment = "production"
    event.sdk = CrashEvent.SDKInfo(name: "sentry.cocoa", version: "9.37.0")
    event.message = Planted.note
    event.transaction = Planted.intention
    event.serverName = Planted.hostname
    event.fingerprint = [Planted.note]
    plantStacks(in: &event)
    plantContexts(in: &event)
    plantFreeFields(in: &event)
    return event
}

private func plantStacks(in event: inout CrashEvent) {
    event.exceptions = [
        CrashEvent.Exception(
            type: "NSRangeException",
            value: "index out of range for \(Planted.note) at \(Planted.coordinates)",
            mechanismType: "mach",
            mechanismHandled: false,
            mechanismSynthetic: true,
            frames: [
                CrashEvent.Frame(
                    function: "Usool.NotesStore.save()", module: "Usool", package: "Usool",
                    filename: "NotesStore.swift", lineNumber: 41, instructionAddress: "0x0000000102a3c4f0",
                    inApp: true,
                    variables: ["text": Planted.note, "lat": Planted.coordinates],
                    contextLine: "let note = \"\(Planted.note)\"",
                    contextBefore: [Planted.intention], contextAfter: [Planted.coordinateWords]
                ),
            ]
        ),
    ]
    event.threads = [
        CrashEvent.Thread(id: 1, isCrashed: true, name: Planted.hostname, frames: [
            CrashEvent.Frame(function: "main", module: "Usool", instructionAddress: "0x0000000102a00000"),
        ]),
    ]
    event.debugImages = [
        CrashEvent.DebugImage(
            type: "macho", uuid: "7D0B6C1A-3C1D-3D5F-9C3B-0A1B2C3D4E5F", imageAddress: "0x0000000102a00000",
            imageSize: 524_288, codeFile: "/private/var/containers/Bundle/Application/X/Usool.app/Usool"
        ),
    ]
}

private func plantContexts(in event: inout CrashEvent) {
    event.contexts = [
        "os": [
            "name": .string("iOS"), "version": .string("26.1"), "build": .string("23B85"),
            "kernel_version": .string("Darwin 25.0.0"), "rooted": .bool(false), "note": .string(Planted.note),
        ],
        "device": [
            "model": .string("iPhone17,1"), "model_id": .string("D93AP"), "arch": .string("arm64"),
            "simulator": .bool(false), "memory_size": .int(8_000_000_000), "free_memory": .int(1_000_000_000),
            "usable_memory": .int(5_000_000_000), "thermal_state": .string("nominal"),
            "low_power_mode": .bool(false), "name": .string(Planted.hostname), "locale": .string("en_CA"),
            "battery_level": .double(81.5), "timezone": .string("America/Toronto"),
            "storage_size": .int(256_000_000_000), "model_note": .string(Planted.coordinates),
        ],
        "app": [
            "app_version": .string("1.0.0"), "app_build": .string("42"), "build_type": .string("test"),
            "app_start_time": .string("2026-11-30T00:50:00Z"), "in_foreground": .bool(true),
            "device_app_hash": .string("e4d909c290d0fb1ca068ffaddf22cbd0"),
            "app_identifier": .string("org.usool.app"), "view_names": .string(Planted.note),
        ],
        "culture": ["locale": .string("en-CA"), "timezone": .string("America/Toronto")],
        "custom": ["reflection": .string(Planted.note), "where": .string(Planted.coordinates)],
    ]
}

private func plantFreeFields(in event: inout CrashEvent) {
    event.tags = ["screen": Planted.note, "lat": Planted.coordinates, "step": Planted.intention, "level": "error"]
    event.extra = ["intention": Planted.intention, "area": Planted.coordinateWords]
    event.breadcrumbs = [
        CrashEvent.Breadcrumb(category: "ui.tap", message: Planted.note, data: ["text": Planted.intention]),
        CrashEvent.Breadcrumb(category: "navigation", message: "Reflect", data: [:]),
    ]
    event.user = CrashEvent.User(
        id: "installation-id", email: Planted.email, username: Planted.hostname, ipAddress: "203.0.113.9"
    )
    event.request = CrashEvent.Request(
        url: "https://api.example.invalid/prayer-times?lat=43.65321&lon=-79.38318", method: "GET",
        queryString: Planted.coordinateWords, cookies: Planted.note, headers: ["X-Note": Planted.note],
        data: Planted.note
    )
    event.modules = ["Usool": "1.0.0", "Planted": Planted.note]
}

@Suite("G2-24 SP-5 the crash scrubber is an allowlist")
struct CrashScrubberTests {
    @Test("SP-5: planted note text and coordinates do not survive anywhere in the event")
    func plantedTextIsGone() {
        let scrubbed = CrashScrubber.scrub(makePlantedEvent(), build: .test)
        let dump = String(reflecting: scrubbed)
        for marker in Planted.markers {
            #expect(!dump.contains(marker), "\(marker) survived the scrubber")
        }
    }

    @Test("SP-5: each named place is emptied: message, exception value, extra, tags, breadcrumbs, user, request")
    func eachPlace() {
        let scrubbed = CrashScrubber.scrub(makePlantedEvent(), build: .test)
        #expect(scrubbed.message == nil)
        #expect(scrubbed.exceptions.allSatisfy { $0.value == nil })
        #expect(scrubbed.extra.isEmpty)
        #expect(scrubbed.breadcrumbs.isEmpty)
        #expect(scrubbed.user == nil)
        #expect(scrubbed.request == nil)
        #expect(scrubbed.modules.isEmpty)
        #expect(scrubbed.transaction == nil)
        #expect(scrubbed.serverName == nil)
        #expect(scrubbed.fingerprint.isEmpty)
        #expect(scrubbed.tags.isEmpty, "free tags are dropped; only a diagnostic's own tags are kept")
        #expect(scrubbed.contexts["custom"] == nil)
        #expect(scrubbed.contexts["culture"] == nil)
    }

    @Test("SP-5: user is dropped, and the device app hash with it")
    func userAndDeviceAppHash() {
        let scrubbed = CrashScrubber.scrub(makePlantedEvent(), build: .test)
        #expect(scrubbed.user == nil)
        #expect(scrubbed.contexts["app"]?["device_app_hash"] == nil)
        #expect(!String(reflecting: scrubbed).contains("e4d909c290d0fb1ca068ffaddf22cbd0"))
    }

    @Test("The device name (a hostname that can hold a person's name) and every other unlisted device key go")
    func deviceAllowlist() throws {
        let device = try #require(CrashScrubber.scrub(makePlantedEvent(), build: .test).contexts["device"])
        #expect(Set(device.keys) == [
            "model", "model_id", "arch", "simulator", "memory_size", "free_memory", "usable_memory",
            "thermal_state", "low_power_mode",
        ])
    }

    @Test("Only the listed os and app keys are kept")
    func osAndApp() throws {
        let scrubbed = CrashScrubber.scrub(makePlantedEvent(), build: .test)
        #expect(Set(try #require(scrubbed.contexts["os"]).keys) == ["name", "version", "build"])
        #expect(Set(try #require(scrubbed.contexts["app"]).keys) == [
            "app_version", "app_build", "build_type", "app_start_time", "in_foreground",
        ])
        #expect(Set(scrubbed.contexts.keys) == ["os", "device", "app"])
    }

    @Test("What a developer needs survives: ids, release, exception type, mechanism, stack, threads, images, contexts")
    func goodFieldsStay() throws {
        let original = makePlantedEvent()
        let scrubbed = CrashScrubber.scrub(original, build: .test)
        #expect(scrubbed.eventID == original.eventID)
        #expect(scrubbed.timestamp == original.timestamp)
        #expect(scrubbed.level == "fatal")
        #expect(scrubbed.platform == "cocoa")
        #expect(scrubbed.release == original.release)
        #expect(scrubbed.dist == "42")
        #expect(scrubbed.environment == "production")
        #expect(scrubbed.sdk == original.sdk)
        let exception = try #require(scrubbed.exceptions.first)
        #expect(exception.type == "NSRangeException")
        #expect(exception.mechanismType == "mach")
        #expect(exception.mechanismHandled == false, "the handled flag is one bit and stays")
        #expect(exception.mechanismSynthetic == true, "the synthetic flag is one bit and stays")
        let frame = try #require(exception.frames.first)
        #expect(frame.instructionAddress == "0x0000000102a3c4f0")
        #expect(frame.inApp == true, "the in-app flag is one bit and stays")
        #expect(frame.function == nil && frame.module == nil && frame.package == nil, "symbols come from the server")
        #expect(frame.filename == nil && frame.lineNumber == nil)
        #expect(frame.variables.isEmpty && frame.contextLine == nil)
        #expect(frame.contextBefore.isEmpty && frame.contextAfter.isEmpty)
        let thread = try #require(scrubbed.threads.first)
        #expect(thread.id == 1 && thread.isCrashed)
        #expect(thread.name == nil, "a thread name is text we did not write")
        #expect(thread.frames.count == 1)
        var expected = original.debugImages
        expected[0].codeFile = "Usool.app/Usool"
        #expect(scrubbed.debugImages == expected, "the whole image list, with only the code file cut to the bundle")
        #expect(scrubbed.contexts["device"]?["model"] == .string("iPhone17,1"))
        #expect(scrubbed.contexts["os"]?["version"] == .string("26.1"))
        #expect(scrubbed.contexts["app"]?["in_foreground"] == .bool(true))
    }

    @Test("A kept value that holds a coordinate pair is dropped, whichever field it was in")
    func keptValuesAreChecked() throws {
        var event = CrashEvent()
        event.release = "1.0.0 at 43.65321, -79.38318"
        event.contexts = ["device": ["model": .string("43.65321,-79.38318"), "arch": .string("arm64")]]
        let frames = [CrashEvent.Frame(function: "f(43.65321, -79.38318)", module: "Usool")]
        event.exceptions = [
            CrashEvent.Exception(type: "Bad 43.65321 -79.38318", value: nil, mechanismType: nil, frames: frames),
        ]
        let scrubbed = CrashScrubber.scrub(event, build: .test)
        #expect(scrubbed.release == nil)
        #expect(scrubbed.contexts["device"]?["model"] == nil)
        #expect(scrubbed.contexts["device"]?["arch"] == .string("arm64"))
        let exception = try #require(scrubbed.exceptions.first)
        #expect(exception.type == "Unknown", "an exception type with spaces or digits-and-signs is not a type name")
        #expect(exception.frames.first?.function == nil)
        for marker in ["43.65321", "-79.38318"] { #expect(!String(reflecting: scrubbed).contains(marker)) }
    }

    @Test("An exception type must look like a type name; free text there is replaced")
    func exceptionTypeShape() throws {
        for good in ["NSRangeException", "Swift.DecodingError", "EXC_BAD_ACCESS", "Usool.StoreError"] {
            var event = CrashEvent()
            event.exceptions = [CrashEvent.Exception(type: good, value: nil, mechanismType: nil, frames: [])]
            #expect(CrashScrubber.scrub(event, build: .test).exceptions.first?.type == good)
        }
        var event = CrashEvent()
        event.exceptions = [
            CrashEvent.Exception(type: Planted.note, value: nil, mechanismType: Planted.note, frames: []),
        ]
        let scrubbed = try #require(CrashScrubber.scrub(event, build: .test).exceptions.first)
        #expect(scrubbed.type == "Unknown")
        #expect(scrubbed.mechanismType == nil)
    }

    @Test("The SDK's four fixed exception titles are kept; a title with a number appended is dropped")
    func fixedSDKTitles() {
        for good in ["C++ Exception", "Mach Exception", "Signal Exception", "Unknown Exception"] {
            var event = CrashEvent()
            event.exceptions = [CrashEvent.Exception(type: good, value: nil, mechanismType: nil, frames: [])]
            #expect(CrashScrubber.scrub(event, build: .test).exceptions.first?.type == good, "\(good)")
        }
        var event = CrashEvent()
        event.exceptions = [
            CrashEvent.Exception(type: "C++ Exception 43.65321", value: nil, mechanismType: nil, frames: []),
        ]
        #expect(CrashScrubber.scrub(event, build: .test).exceptions.first?.type == "Unknown")
    }

    @Test("Scrubbing twice changes nothing more")
    func idempotent() {
        let once = CrashScrubber.scrub(makePlantedEvent(), build: .test)
        #expect(CrashScrubber.scrub(once, build: .test) == once)
    }

    @Test("A diagnostic's fixed message and tags are kept; the same tag with other text is not")
    func diagnosticsSurvive() throws {
        for diagnostic in [
            Diagnostic.storeOpenedReadOnly(step: .openAndMigrate, domain: .cocoa, code: 134_110),
            .storeOpenedReadOnly(step: .backUp, domain: .posix, code: -1),
            .contentBlocksSkipped(count: 3),
        ] {
            var event = CrashEvent()
            event.message = diagnostic.message
            event.tags = diagnostic.tags
            let scrubbed = CrashScrubber.scrub(event, build: .test)
            #expect(scrubbed.message == diagnostic.message, "\(diagnostic)")
            #expect(scrubbed.tags == diagnostic.tags, "\(diagnostic)")
        }
        var forged = CrashEvent()
        forged.message = "store_opened_read_only \(Planted.note)"
        forged.tags = ["step": Planted.note, "domain": "cocoa", "code": Planted.coordinates, "count": "3 notes"]
        let scrubbed = CrashScrubber.scrub(forged, build: .test)
        #expect(scrubbed.message == nil)
        #expect(scrubbed.tags == ["domain": "cocoa"])
    }

    @Test("The diagnostics carry only closed enums and integers, and fixed words")
    func diagnosticWire() {
        let store = Diagnostic.storeOpenedReadOnly(step: .restoreEarlierBackup, domain: .other, code: 7)
        #expect(store.message == "store_opened_read_only")
        #expect(store.tags == ["step": "restoreEarlierBackup", "domain": "other", "code": "7"])
        let content = Diagnostic.contentBlocksSkipped(count: 2)
        #expect(content.message == "content_blocks_skipped")
        #expect(content.tags == ["count": "2"])
        #expect(Diagnostic.StoreOpenStep.allCases.count == 6)
        #expect(Diagnostic.ErrorDomain.allCases.map(\.rawValue) == ["cocoa", "posix", "other"])
    }
}

extension CrashBuildIdentity {
    /// The bundle id in `ios/Config/Base.xcconfig` (a placeholder until H-05).
    static let test = CrashBuildIdentity(bundleID: "app.usool.ios")
}
