import SwiftUI
import Testing
import UIKit
import UsoolDesign

/// One picture, read by the readers now and by the copy of the readers as they were.
struct RenderedPair {
    let label: String
    let fast: RenderedPixels
    let old: ReferencePixels

    init(label: String, width: Int, height: Int, bytes: [UInt8]) {
        self.label = label
        fast = RenderedPixels(width: width, height: height, bytes: bytes)
        old = ReferencePixels(width: width, height: height, bytes: bytes)
    }

    var points: CGSize {
        let scale = SnapshotSettings.scale
        return CGSize(width: CGFloat(fast.width) / scale, height: CGFloat(fast.height) / scale)
    }
}

@MainActor
@Suite("Rendered pixel readers match the readers they replaced")
struct RenderedPixelsEquivalenceTests {
    private func pictures() throws -> [RenderedPair] {
        let synthetic = bandedPicture(width: 97, height: 83, palette: tokens.map { PixelProbe.RGB($0.1) })
        var made = [RenderedPair(label: "banded", width: 97, height: 83, bytes: synthetic)]
        for name in baselineNames {
            let image = try baselineBytes(name)
            made.append(RenderedPair(label: name, width: image.width, height: image.height, bytes: image.bytes))
        }
        return made
    }

    @Test func colourReadingsAndTheMatchTestAgree() throws {
        for picture in try pictures() {
            let (fast, old, size) = (picture.fast, picture.old, picture.points)
            let spots = [
                CGPoint(x: 0, y: 0), CGPoint(x: 0.4, y: 0.4), CGPoint(x: size.width / 2, y: size.height / 2),
                CGPoint(x: size.width - 0.1, y: size.height - 0.1), CGPoint(x: -3, y: 5),
                CGPoint(x: size.width + 9, y: size.height + 9),
            ]
            for spot in spots {
                let (left, top) = (spot.x, spot.y)
                #expect(fast.color(left: left, top: top) == old.color(left: left, top: top), "\(picture.label) \(spot)")
                for (name, token) in tokens {
                    #expect(
                        fast.has(token, left: left, top: top) == old.has(token, left: left, top: top),
                        "\(picture.label) \(name) at \(spot)"
                    )
                    #expect(
                        RenderedPixels.matches(fast.color(left: left, top: top), token)
                            == ReferencePixels.matches(old.color(left: left, top: top), token)
                    )
                }
            }
        }
    }

    @Test func runsAndLengthsAgree() throws {
        for picture in try pictures() {
            let (fast, old, size) = (picture.fast, picture.old, picture.points)
            let ranges: [ClosedRange<CGFloat>?] = [nil, 0...(size.height / 2), (size.height / 3)...size.height]
            for (name, token) in tokens {
                for column in [0.3, 1, size.width / 3, size.width / 2, size.width - 0.5] {
                    for rows in ranges {
                        let note = "\(picture.label) \(name) at \(column)"
                        #expect(
                            fast.runs(of: token, column: column, rows: rows)
                                == old.runs(of: token, column: column, rows: rows),
                            "runs, \(note)"
                        )
                        #expect(
                            fast.length(of: token, column: column, rows: rows)
                                == old.length(of: token, column: column, rows: rows),
                            "length, \(note)"
                        )
                    }
                }
            }
        }
    }

    @Test func boundsAgree() throws {
        for picture in try pictures() {
            let (fast, old, size) = (picture.fast, picture.old, picture.points)
            let regions: [CGRect?] = [
                nil, CGRect(x: 2, y: 3, width: size.width / 2, height: size.height / 2),
                CGRect(x: -5, y: -5, width: size.width + 20, height: size.height + 20),
                CGRect(x: size.width, y: size.height, width: 5, height: 5), CGRect(x: 10, y: 10, width: -4, height: 4),
            ]
            let ranges: [ClosedRange<CGFloat>?] = [nil, 0...(size.height / 2)]
            for (name, token) in tokens {
                for region in regions {
                    #expect(
                        fast.bounds(of: token, in: region) == old.bounds(of: token, in: region),
                        "\(picture.label) \(name) \(String(describing: region))"
                    )
                }
                for rows in ranges {
                    #expect(
                        fast.bounds(rows: rows) { RenderedPixels.matches($0, token) }
                            == old.bounds(rows: rows) { ReferencePixels.matches($0, token) },
                        "\(picture.label) closure bounds \(name)"
                    )
                }
                for run in [0.5, 2, 6, 30, 400] as [CGFloat] {
                    #expect(
                        fast.solidBounds(of: token, minimumRun: run) == old.solidBounds(of: token, minimumRun: run),
                        "\(picture.label) solid \(name) run \(run)"
                    )
                }
            }
        }
    }

    @Test func aPictureWithNoMatchGivesNil() {
        let blank = [UInt8](repeating: 0, count: 8 * 8 * 4)
        let fast = RenderedPixels(width: 8, height: 8, bytes: blank)
        #expect(fast.bounds(of: UsoolColor.Green.s700) == nil)
        #expect(fast.solidBounds(of: UsoolColor.Green.s700, minimumRun: 1) == nil)
        #expect(fast.runs(of: UsoolColor.Green.s700, column: 1) == 0)
        #expect(fast.length(of: UsoolColor.Green.s700, column: 1) == 0)
    }
}
