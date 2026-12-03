import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("SectionHeading")
struct SectionHeadingTests {
    private var gallery: some View {
        VStack(alignment: .leading, spacing: 20) {
            SectionHeading("Why all three matter")
            SectionHeading("A smaller heading", level: .subsection)
            SectionHeading("What makes it valid", kicker: "The essentials")
        }
        .padding(22)
    }

    @Test func levelsAndKickerAtDefaultAndAX3() {
        assertSnapshot(of: gallery, name: "sectionheading_variants")
    }

    @Test func longHeadingWrapsWithoutClippingAtAX5() {
        let heading = SectionHeading("A heading long enough to wrap at the largest size", kicker: "The essentials")
        assertSnapshot(
            of: heading.padding(22), name: "sectionheading_long", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test func carriesTheHeaderTrait() {
        #expect(SectionHeading.traits.contains(.isHeader))
    }

    @Test func exposesTheHeadingLevelForTheRotor() {
        #expect(SectionHeading.Level.section.accessibilityLevel == .h2)
        #expect(SectionHeading.Level.subsection.accessibilityLevel == .h3)
    }

    @Test func aSubSectionIsSmallerThanASection() {
        #expect(SectionHeading.Level.subsection.textStyle.size < SectionHeading.Level.section.textStyle.size)
    }
}
