import Foundation
import Testing
@testable import UsoolPlatform

/// G2-58: the two checks behind the shapes are each tested on their own. Removing the coordinate backstop, or
/// turning the context registry into "keep any context string", must turn a test red.
@Suite("G2-58 SP-5 the backstop and the context registry each hold on their own")
struct CrashScrubberBackstopTests {
    /// Values the declared shape accepts and the backstop must still drop.
    private static let shapeAccepted: [(shape: CrashTextShape, text: String)] = [
        (.version, "43.653"),
        (.version, "43.65.79.38"),
        (.path, "/System/Library/x/43.65321"),
        (.identifier(maxLength: 100, allowDigits: true), "a43.653"),
    ]

    @Test("The shapes do accept these values, so only the backstop can drop them")
    func theShapesAccept() {
        for (shape, text) in Self.shapeAccepted {
            #expect(shape.accept(text) == text, "\(shape) refused \(text), so it no longer tests the backstop")
            #expect(CrashScrubber.holdsCoordinates(text), "the backstop misses \(text)")
        }
    }

    @Test("A string field that the shape accepts but that holds a coordinate is dropped")
    func backstopBehindTheShapeInKeep() throws {
        for text in ["43.653", "43.65.79.38"] {
            var event = CrashEvent()
            event.contexts = ["app": ["app_version": .string(text)]]
            #expect(CrashScrubber.scrub(event, build: .test).contexts["app"]?["app_version"] == nil, "kept \(text)")
        }
        var path = CrashEvent()
        path.exceptions = [
            CrashEvent.Exception(type: "a43.653", value: nil, mechanismType: nil, frames: [
                CrashEvent.Frame(instructionAddress: "0x1800"),
            ]),
        ]
        path.debugImages = [
            CrashEvent.DebugImage(
                type: "macho", imageAddress: "0x1000", imageSize: 0x1000, codeFile: "/System/Library/x/43.65321"
            ),
        ]
        let scrubbed = CrashScrubber.scrub(path, build: .test)
        #expect(scrubbed.exceptions.first?.type == "Unknown", "an exception type with a coordinate-like number")
        #expect(scrubbed.debugImages.first?.codeFile == nil, "a path with a coordinate-like number")
        #expect(scrubbed.debugImages.count == 1, "the image itself stays: the address and size are what is needed")
    }

    @Test("An os.version the shape refuses is dropped whatever the reason")
    func osVersionCases() {
        for text in ["43.653", "43.65.79.38"] {
            var event = CrashEvent()
            event.contexts = ["os": ["version": .string(text)]]
            #expect(CrashScrubber.scrub(event, build: .test).contexts["os"]?["version"] == nil, "kept \(text)")
        }
    }

    /// A string close to the real value of each registered text key, in the shape's neighbourhood.
    private static let nearMisses: [String: String] = [
        "os.name": "iOS ", "os.version": "25.6", "os.build": "22B85",
        "device.model": "iPhone17", "device.model_id": "d93ap", "device.arch": "arm64 ",
        "device.thermal_state": "Nominal",
        "app.app_version": "1.0.0.0.0", "app.app_build": "42a", "app.build_type": "testflight",
        "app.app_start_time": "2026-11-30T00:50:00-05:00",
    ]

    /// Every key of the registry whose shape is text, as `context.key`.
    private static var textKeys: [String] {
        CrashScrubber.contextShapes.flatMap { context, shapes in
            shapes.compactMap { key, shape in
                if case .text = shape { "\(context).\(key)" } else { nil }
            }
        }
    }

    @Test("A planted note and a near miss in every registered context key are each dropped")
    func registryDropsNotesAndNearMisses() {
        #expect(Set(Self.textKeys) == Set(Self.nearMisses.keys), "every text key has a declared near miss")
        for name in Self.textKeys {
            let parts = name.split(separator: ".", maxSplits: 1).map(String.init)
            for text in [Planted.note, Planted.coordinates, Self.nearMisses[name] ?? ""] {
                var event = CrashEvent()
                event.contexts = [parts[0]: [parts[1]: .string(text)]]
                #expect(CrashScrubber.scrub(event, build: .test).contexts[parts[0]]?[parts[1]] == nil,
                        "\(name) kept \(text)")
            }
        }
    }

    @Test("A planted note in a key that is a number or a flag, or in an unregistered key, is dropped")
    func registryDropsEveryOtherKey() {
        var event = CrashEvent()
        var contexts = CrashEvent.Contexts()
        for (context, shapes) in CrashScrubber.contextShapes {
            var values: [String: CrashEvent.ContextValue] = [:]
            for key in shapes.keys { values[key] = .string(Planted.note) }
            values["unregistered_key"] = .string(Planted.note)
            contexts[context] = values
        }
        contexts["unregistered_context"] = ["note": .string(Planted.note)]
        event.contexts = contexts
        let scrubbed = CrashScrubber.scrub(event, build: .test)
        #expect(scrubbed.contexts.isEmpty, "\(scrubbed.contexts)")
        #expect(!String(reflecting: scrubbed).contains("PLANTED"))
    }
}
