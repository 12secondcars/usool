import Foundation
import Testing
@testable import UsoolPlatform

@Suite("G1-15 scripted heading streams drive tests deterministically")
@MainActor
struct HeadingProviderTests {
    static func sample(_ trueHeading: Double, magnetic: Double = 0, accuracy: Double = 5) -> HeadingSample {
        HeadingSample(trueHeading: trueHeading, magneticHeading: magnetic, headingAccuracy: accuracy)
    }

    func collect(_ provider: some HeadingProviding) async -> [HeadingReading] {
        var readings: [HeadingReading] = []
        for await reading in provider.readings() {
            readings.append(reading)
        }
        return readings
    }

    @Test("QB-15 a scripted 350° → 10° stream reaches the screen as short-way, smoothed readings")
    func shortWayStream() async {
        let provider = ScriptedHeadingProvider(samples: [350, 10, 10, 10].map { Self.sample($0) })
        let readings = await collect(provider)
        #expect(readings.map(\.dialRotation) == [350, 355, 358.75, 361.5625])
        #expect(readings.map(\.heading) == [350, 355, 358.75, 1.5625])
        #expect(readings.allSatisfy { $0.reference == .trueNorth })
    }

    @Test("The same script gives the same readings every time")
    func deterministic() async {
        let script = [12.0, 15, 300, 299, 301].map { Self.sample($0) }
        let first = await collect(ScriptedHeadingProvider(samples: script))
        let second = await collect(ScriptedHeadingProvider(samples: script))
        #expect(first == second)
        #expect(first.count == 5)
    }

    @Test("Invalid samples are dropped; without a true heading the magnetic one is used")
    func selectionInStream() async {
        let provider = ScriptedHeadingProvider(samples: [
            Self.sample(-1, magnetic: 64.9),
            Self.sample(54.6, accuracy: -1),
            Self.sample(-1, magnetic: -1),
            Self.sample(-1, magnetic: 64.9),
        ])
        let readings = await collect(provider)
        #expect(readings.count == 2)
        #expect(readings.allSatisfy { $0.reference == .magneticNorth && $0.heading == 64.9 })
    }

    @Test("The pipeline is selection, then smoothing")
    func pipeline() {
        var pipeline = HeadingPipeline()
        #expect(pipeline.receive(Self.sample(-1, magnetic: -1)) == nil)
        let first = pipeline.receive(Self.sample(350))
        #expect(first == HeadingReading(heading: 350, dialRotation: 350, reference: .trueNorth))
        let second = pipeline.receive(Self.sample(-1, magnetic: 10))
        #expect(second == HeadingReading(heading: 355, dialRotation: 355, reference: .magneticNorth))
    }

    @Test("Orientation changes are passed on, so the live service can set headingOrientation")
    func orientations() {
        let provider = ScriptedHeadingProvider(samples: [])
        provider.setInterfaceOrientation(.landscapeLeft)
        provider.setInterfaceOrientation(.portrait)
        #expect(provider.orientations == [.landscapeLeft, .portrait])
    }

    @Test("A device without a compass says so")
    func unavailable() async {
        let provider = ScriptedHeadingProvider(samples: [Self.sample(10)], isHeadingAvailable: false)
        #expect(provider.isHeadingAvailable == false)
        #expect(await collect(provider).isEmpty)
    }
}
