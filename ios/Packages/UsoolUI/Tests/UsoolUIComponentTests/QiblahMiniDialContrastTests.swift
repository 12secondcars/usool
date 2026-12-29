import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

/// G2-77, finding 3. The audit reports low contrast on the mini dial's 'N'. The letter is 12 pt `Text.muted` (#5E5E5E),
/// 5.7:1 on the green tint, and it is drawn after the needle. This measures the rendered pixels behind the letter at
/// bearings where the needle's tip does and does not reach it (at 0 degrees the tip ends at the letter's foot), and
/// asserts that every colour the letter is read against gives 4.5:1 or more. The catalog audit's own measure is over
/// the whole dial and the card around it, not the letter's box, so its failure is not a measure of this contrast.
@MainActor
@Suite("QiblahMiniDial N contrast")
struct QiblahMiniDialContrastTests {
    private typealias Geometry = QiblahMiniDialGeometry
    private let origin: CGFloat = 20

    /// The colours drawn behind the 'N' (every pixel in its box that is clearly not the letter's own colour).
    private func backgrounds(bearing: Double) throws -> [PixelProbe.RGB] {
        let dial = QiblahMiniDial(bearingDegrees: bearing)
            .frame(width: Geometry.size, height: Geometry.size)
            .padding(origin)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        let probe = try #require(PixelProbe(dial))
        let letter = PixelProbe.RGB(UsoolColor.Text.muted)
        let box = CGRect(x: origin + Geometry.size / 2 - 5, y: origin, width: 10, height: 14)
        var found: [PixelProbe.RGB] = []
        for row in Int(box.minY * probe.scale)..<Int(box.maxY * probe.scale) {
            for column in Int(box.minX * probe.scale)..<Int(box.maxX * probe.scale) {
                let colour = probe.color(column: column, row: row)
                if colour.distance(to: letter) > 150 { found.append(colour) }
            }
        }
        return found
    }

    @Test func theTokensAloneAreLegibleOnTheTint() {
        let ratio = PixelProbe.RGB(UsoolColor.Text.muted).contrast(with: PixelProbe.RGB(UsoolColor.Surface.greenTint))
        #expect(ratio >= 4.5, "muted on tint \(ratio)")
    }

    @Test(arguments: [0.0, 8, 352, 20, 340, 54.6, 180, 300])
    func theLetterHasAtLeast4Point5AgainstEverythingBehindIt(bearing: Double) throws {
        let letter = PixelProbe.RGB(UsoolColor.Text.muted)
        let found = try backgrounds(bearing: bearing)
        #expect(!found.isEmpty)
        let worst = found.map { $0.contrast(with: letter) }.min() ?? 0
        #expect(worst >= 4.5, "bearing \(bearing): worst contrast behind the N is \(worst)")
    }
}
