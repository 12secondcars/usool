import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("Tag")
struct TagTests {
    private var gallery: some View {
        VStack(alignment: .leading, spacing: 8) {
            Tag("Essential", variant: .essential)
            Tag("Recommended", variant: .recommended)
            Tag("Hanafi", variant: .school(.hanafi))
            Tag("Maliki", variant: .school(.maliki))
            Tag("Shafiʿi", variant: .school(.shafii))
            Tag("Hanbali", variant: .school(.hanbali))
            Tag("Not sure yet", variant: .school(.unsure))
            Tag("4 units", variant: .neutral)
        }
        .padding(20)
    }

    @Test func everyVariantAtDefaultAndAX3() {
        assertSnapshot(of: gallery, name: "tag_variants")
    }

    @Test func longLabelWrapsAtAX5() {
        assertSnapshot(
            of: Tag("Recommended for new Muslims", variant: .recommended).padding(20),
            name: "tag_wrapping",
            sizes: [.ax5]
        )
    }

    private func hostedSize(of view: some View) -> CGSize {
        UsoolFonts.register()
        let host = UIHostingController(rootView: view.fixedSize())
        return host.sizeThatFits(in: CGSize(width: 1000, height: 1000))
    }

    /// The frames have `padding: 4px 8px` (Home, Tour, Wudu) and `3px 7px` (Path): 8 at the sides, not 10.
    @Test func sidePaddingIsEightOnEachSide() {
        for text in ["Essential", "Recommended", "4 units"] {
            let tag = hostedSize(of: Tag(verbatim: text, variant: .neutral))
            let label = hostedSize(of: UsoolText(verbatim: text, style: .micro, color: UsoolColor.Text.muted))
            #expect(abs(tag.width - (label.width + 16)) <= 1, "\(text): tag \(tag.width), text \(label.width)")
        }
    }

    /// The imam tags in Schools.dc.html (lines 45, 52, 59, 66) are `padding: 5px 10px`: 10 at the sides.
    @Test func theImamSizeHasTenPointsOnEachSide() {
        for text in ["Hanafi", "Shafiʿi", "Not sure yet"] {
            let tag = hostedSize(of: Tag(verbatim: text, variant: .neutral, size: .imam))
            let label = hostedSize(of: UsoolText(verbatim: text, style: .micro, color: UsoolColor.Text.muted))
            #expect(abs(tag.width - (label.width + 20)) <= 1, "\(text): tag \(tag.width), text \(label.width)")
        }
    }

    @Test func theImamSizeIsOnlyWiderAtTheSides() {
        #expect(Tag.Size.imam.horizontalPadding == 10)
        #expect(Tag.Size.standard.horizontalPadding == 8)
        #expect(Tag.Size.imam.verticalPadding == Tag.Size.standard.verticalPadding)
    }

    @Test func variantListCoversEssentialRecommendedFiveSchoolsAndNeutral() {
        #expect(Tag.Variant.all.count == 8)
        #expect(TagSchool.allCases.count == 5)
    }

    @Test func everyVariantMeetsTextContrastOnItsFill() {
        for variant in Tag.Variant.all {
            let ratio = Contrast.ratio(variant.foreground, variant.fill)
            #expect(ratio >= 4.5, "\(variant) is \(ratio)")
        }
    }

    @Test func schoolTagsUseTheFixedSchoolMapping() {
        #expect(Tag.Variant.school(.hanafi).foreground == UsoolColor.School.hanafi.solid)
        #expect(Tag.Variant.school(.hanafi).fill == UsoolColor.School.hanafi.fill)
        #expect(Tag.Variant.school(.hanbali).foreground == UsoolColor.School.hanbali.solid)
        #expect(Tag.Variant.school(.unsure).fill == UsoolColor.School.unsure.fill)
    }

    @Test func essentialIsGreenAndRecommendedIsGold() {
        #expect(Tag.Variant.essential.fill == UsoolColor.Surface.greenTint)
        #expect(Tag.Variant.essential.foreground == UsoolColor.Green.s700)
        #expect(Tag.Variant.recommended.fill == UsoolColor.Surface.goldTint)
        #expect(Tag.Variant.recommended.foreground == UsoolColor.Gold.s700)
    }
}
