import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("UsoolText")
struct UsoolTextTests {
    /// Every one of the 13 styles, one line each, labelled by its own name.
    private var gallery: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(UsoolFont.Style.allCases, id: \.self) { style in
                UsoolText(verbatim: "\(style) sample text", style: style, color: UsoolColor.Text.primary)
            }
        }
        .padding(20)
    }

    @Test func allThirteenStylesAtDefaultAndAX3() {
        assertSnapshot(of: gallery, name: "usooltext_styles")
    }

    @Test func allStylesOnTheSmallPhone() {
        assertSnapshot(of: gallery, name: "usooltext_styles", sizes: [.standard], devices: [.iPhoneSE])
    }

    @Test func wrappingBodyCopyAtAX5() {
        let long = "Plain, warm, second person. Text wraps instead of truncating, even at the largest size."
        assertSnapshot(
            of: UsoolText(verbatim: long, style: .bodyL).padding(20),
            name: "usooltext_wrapping",
            sizes: [.ax5]
        )
    }

    @Test func kickerIsUppercaseAndTracked() {
        assertSnapshot(
            of: UsoolText(verbatim: "Next prayer", style: .kicker, color: UsoolColor.Gold.s700).padding(20),
            name: "usooltext_kicker"
        )
        #expect(UsoolFont.Style.kicker.isUppercase)
    }

    @Test func italicAndWeightOverridesRender() {
        let view = VStack(alignment: .leading, spacing: 8) {
            UsoolText(verbatim: "Transliteration in italic", style: .body, weight: .semibold, italic: true)
            UsoolText(verbatim: "Option label in bold", style: .body, weight: .bold)
        }
        .padding(20)
        assertSnapshot(of: view, name: "usooltext_weights", sizes: [.standard])
    }

    @Test func everyStyleScalesWithDynamicType() throws {
        for style in UsoolFont.Style.allCases {
            let view = UsoolText(verbatim: "Sample", style: style).padding(8)
            let standard = try #require(SnapshotRenderer.render(view, textSize: .standard).flatMap(SnapshotPixels.init))
            let large = try #require(SnapshotRenderer.render(view, textSize: .ax3).flatMap(SnapshotPixels.init))
            #expect(large.height > standard.height, "\(style) did not grow at AX3")
        }
    }

    @Test func lineHeightAndTrackingComeFromTheTokens() {
        let text = UsoolText(verbatim: "x", style: .bodyL)
        #expect(text.baseLineHeight == UsoolFont.lineHeightPoints(.bodyL))
        #expect(text.baseTracking == UsoolFont.tracking(.bodyL))
    }
}
