import Foundation
import Testing
@testable import UsoolPlatform

/// G2-58: a debug image is kept only when a kept frame's instruction address lies inside it. The list of loaded
/// images would otherwise show which system bundles are loaded, such as the VoiceOver bundle (use of an assistive
/// technology is sensitive).
@Suite("G2-58 SP-5 only the debug images a kept frame points into are kept")
struct CrashScrubberImageTests {
    private static let app = CrashEvent.DebugImage(
        type: "macho", uuid: "7D0B6C1A-3C1D-3D5F-9C3B-0A1B2C3D4E5F", imageAddress: "0x0000000102a00000",
        imageSize: 0x80000, codeFile: "/private/var/containers/Bundle/Application/X/Usool.app/Usool"
    )
    private static let voiceOver = CrashEvent.DebugImage(
        type: "macho", uuid: "11111111-2222-3333-4444-555555555555", imageAddress: "0x00000001f0000000",
        imageSize: 0x100000, codeFile: "/System/Library/AccessibilityBundles/VoiceOverTouch.axbundle/VoiceOverTouch"
    )

    private func scrubbed(
        exceptionFrame: String?, threadFrame: String? = nil, images: [CrashEvent.DebugImage]
    ) -> [CrashEvent.DebugImage] {
        var event = CrashEvent()
        event.exceptions = [
            CrashEvent.Exception(
                type: "E", value: nil, mechanismType: nil,
                frames: exceptionFrame.map { [CrashEvent.Frame(instructionAddress: $0)] } ?? []
            ),
        ]
        event.threads = threadFrame.map {
            [CrashEvent.Thread(id: 1, frames: [CrashEvent.Frame(instructionAddress: $0)])]
        } ?? []
        event.debugImages = images
        return CrashScrubber.scrub(event, build: .test).debugImages
    }

    @Test("An image no frame points into is dropped, VoiceOver's bundle included; the referenced one is kept")
    func unreferencedImagesAreDropped() {
        let kept = scrubbed(exceptionFrame: "0x0000000102a3c4f0", images: [Self.voiceOver, Self.app])
        #expect(kept.count == 1)
        #expect(kept.first?.codeFile == "Usool.app/Usool")
        #expect(!String(reflecting: kept).contains("VoiceOver"))
        #expect(!String(reflecting: kept).contains("AccessibilityBundles"))
    }

    @Test("A frame in a thread keeps its image too")
    func threadFramesCount() {
        let kept = scrubbed(exceptionFrame: nil, threadFrame: "0x00000001f0000010", images: [Self.voiceOver, Self.app])
        #expect(kept.map(\.uuid) == [Self.voiceOver.uuid])
    }

    @Test("The range is the image address up to, and not including, address plus size")
    func rangeEdges() {
        let cases: [(String, Bool)] = [
            ("0x0000000102a00000", true),
            ("0x0000000102a7ffff", true),
            ("0x0000000102a80000", false),
            ("0x00000001029fffff", false),
        ]
        for (address, expectedKept) in cases {
            let kept = scrubbed(exceptionFrame: address, images: [Self.app])
            #expect(kept.isEmpty == !expectedKept, "\(address)")
        }
    }

    @Test("No frames, or only frames the scrubber drops, keep no image")
    func noFramesNoImages() {
        #expect(scrubbed(exceptionFrame: nil, images: [Self.app, Self.voiceOver]).isEmpty)
        #expect(scrubbed(exceptionFrame: "0x1; planted", images: [Self.app]).isEmpty)
    }

    @Test("An image without a usable address or size cannot be referenced and is dropped")
    func imagesWithoutARange() {
        var noAddress = Self.app
        noAddress.imageAddress = nil
        var noSize = Self.app
        noSize.imageSize = nil
        var zeroSize = Self.app
        zeroSize.imageSize = 0
        var badAddress = Self.app
        badAddress.imageAddress = "0xZZ"
        for image in [noAddress, noSize, zeroSize, badAddress] {
            #expect(scrubbed(exceptionFrame: "0x0000000102a3c4f0", images: [image]).isEmpty)
        }
    }

    @Test("An address at the top of the address space does not overflow")
    func highAddresses() {
        var high = Self.app
        high.imageAddress = "0xfffffffffff00000"
        high.imageSize = 1 << 36
        #expect(scrubbed(exceptionFrame: "0xfffffffffff00010", images: [high]).count == 1)
        #expect(scrubbed(exceptionFrame: "0x0000000000000010", images: [high]).isEmpty)
    }

    @Test("An address of exactly UInt64.max inside an image ending at the top of the address space is kept")
    func topOfAddressSpace() {
        var top = Self.app
        top.imageAddress = "0xfffffffffff00000"
        top.imageSize = 0x100000
        #expect(scrubbed(exceptionFrame: "0xffffffffffffffff", images: [top]).count == 1)
    }
}
