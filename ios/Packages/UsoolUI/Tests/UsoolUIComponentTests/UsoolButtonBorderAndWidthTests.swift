import SwiftUI
import Testing
import UIKit
import UsoolDesign
@testable import UsoolUI

/// `UsoolButton`'s public surface (G2-65): its initialiser always draws the secondary variant's border, the border can
/// only be left off through the internal `drawsBorder`, which only `MentorCard` uses (the frame draws its pill on
/// black without a line), and `width:` does what it says for every variant.
@MainActor
@Suite("UsoolButton border and width")
struct UsoolButtonBorderAndWidthTests {
    private typealias Samples = PreviewSamples

    private func styles(_ view: Any) -> [UsoolButtonStyle] { ViewProbe.values(of: UsoolButtonStyle.self, in: view) }

    @Test func theProbeReadsTheStyleABuiltButtonCarries() {
        // Positive control for the two tests below: it finds one style, and tells a border from none.
        let internalOff = UsoolButton(
            text: .key("x"), variant: .secondary, width: .automatic, drawsBorder: false, isEnabled: true, action: {}
        )
        #expect(styles(internalOff).map(\.drawsBorder) == [false])
        let internalOn = UsoolButton(
            text: .key("x"), variant: .secondary, width: .automatic, drawsBorder: true, isEnabled: true, action: {}
        )
        #expect(styles(internalOn).map(\.drawsBorder) == [true])
    }

    @Test func thePublicInitialiserAlwaysDrawsTheBorderWhateverElseIsAsked() {
        for variant in UsoolButton.Variant.allCases {
            for width in [UsoolButton.Width.automatic, .fill, .hug] {
                for isEnabled in [true, false] {
                    let button = UsoolButton("x", variant: variant, width: width, isEnabled: isEnabled, action: {})
                    #expect(
                        styles(button).map(\.drawsBorder) == [true],
                        "\(variant) \(width) enabled \(isEnabled): the public initialiser must draw the border"
                    )
                }
            }
        }
        // And the secondary variant is the one that has a border to draw.
        #expect(UsoolButton.Variant.secondary.border != nil)
        #expect(UsoolButton.Variant.allCases.filter { $0.border != nil } == [.secondary])
    }

    private func borderPixels(_ view: some View) throws -> Int {
        let probe = try #require(PixelProbe(view.padding(8), background: .black))
        return probe.points(near: PixelProbe.RGB(UsoolColor.Border.default), tolerance: 4).count
    }

    @Test func theLiveMentorCardsButtonDrawsNoBorderAndAPublicSecondaryButtonDoes() throws {
        let card = MentorCard(
            title: Samples.resource(Samples.emptyMentorTitle), message: Samples.resource(Samples.emptyMentorBody),
            action: StateAction(title: Samples.resource(Samples.emptyMentorAction), perform: {})
        )
        #expect(styles(card).map(\.drawsBorder) == [false])
        // Pixels: the live card, as a person would see it, has no pixel of the border's colour...
        #expect(try borderPixels(card.frame(width: 300)) == 0)
        // ...and, as the positive control, a public secondary button on black has them.
        let publicButton = UsoolButton("x", variant: .secondary, width: .fill, action: {})
        #expect(try borderPixels(publicButton.frame(width: 300)) > 0)
    }

    // width

    private func takenWidth(_ view: some View, offered width: CGFloat) -> CGFloat {
        UsoolFonts.register()
        let host = UIHostingController(rootView: view)
        return host.sizeThatFits(in: CGSize(width: width, height: CGFloat.greatestFiniteMagnitude)).width
    }

    @Test func widthDoesWhatItSaysForEveryVariant() {
        let offered: CGFloat = 300
        for variant in UsoolButton.Variant.allCases {
            let make = { (width: UsoolButton.Width) in UsoolButton("x", variant: variant, width: width, action: {}) }
            #expect(takenWidth(make(.fill), offered: offered) == offered, "\(variant) .fill fills the row")
            let hugging = takenWidth(make(.hug), offered: offered)
            #expect(hugging < offered, "\(variant) .hug takes \(hugging) pt of \(offered)")
            let automatic = takenWidth(make(.automatic), offered: offered)
            if variant.fillsWidth {
                #expect(automatic == offered, "\(variant) .automatic fills the row, as its own width")
            } else {
                #expect(automatic == hugging, "\(variant) .automatic hugs its title, as its own width")
            }
        }
        // Every variant is checked for both outcomes of the variant's own width.
        #expect(UsoolButton.Variant.allCases.contains { $0.fillsWidth })
        #expect(UsoolButton.Variant.allCases.contains { !$0.fillsWidth })
    }
}
