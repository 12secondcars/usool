import SwiftUI
import Testing
import UIKit
import UsoolDesign
@testable import UsoolUI

/// G3-09: one step of guide mode at reading distance.
@MainActor
@Suite("GuideStepPage")
struct GuideStepPageTests {
    private let body = "What to do in this step, written long enough that it wraps over many lines at the largest size."

    private var page: GuideStepPage {
        GuideStepPage(number: 6, title: "A step title", count: "3 times", level: .essential, text: body)
    }

    @Test func variantsAtDefaultAndAX3() {
        let gallery = VStack(spacing: 32) {
            page
            GuideStepPage(number: 2, title: "A short step title", count: "Once", level: .recommended, text: body)
            GuideStepPage(number: 3, title: "A short step title", text: body)
        }
        assertSnapshot(of: gallery.padding(20), name: "guidesteppage_variants")
    }

    @Test func longContentWrapsWithoutClippingAtAX5() {
        assertSnapshot(of: page.padding(20), name: "guidesteppage_long", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE])
    }

    @Test("A11Y-3 the page reads as one element: the step number, tag, title, count and instruction")
    func oneElementWithEveryPart() throws {
        let nodes = accessibilityNodes(of: page.padding(20))
        let node = try #require(nodes.first { $0.label?.contains("A step title") == true })
        let label = try #require(node.label)
        for part in ["Step 6", "Essential", "3 times", body] {
            #expect(label.contains(part), "missing \(part) in \(label)")
        }
    }
}
