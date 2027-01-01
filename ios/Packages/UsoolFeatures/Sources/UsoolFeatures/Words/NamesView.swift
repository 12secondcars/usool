import SwiftUI
import UsoolDesign
import UsoolUI

/// The 99 Names (G3-15, PRD 6.14, prototype/Names.dc.html and NamesMore.dc.html) as one list: back to Words with the
/// lesson's stage, the title and intro, "Go to a Name" (NEW), every `NameCard` in a `BorderedList`, "Back to Words"
/// and the source line. The list is eager: with the lazy stack the accessibility audit could not see the rows scale
/// with Dynamic Type (31 Dec 2026), and Apple's advice is to go lazy only where profiling shows a gain (the QA §8
/// scroll test decides; PRD §9 #23).
struct NamesView: View {
    private let model: NamesModel
    private let content: NamesContent
    private let onBack: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(model: NamesModel, content: NamesContent, onBack: @escaping () -> Void) {
        self.model = model
        self.content = content
        self.onBack = onBack
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: UsoolSpace.scale[7]) {
                    BackHeader(backLabel: "\(content.back)", kicker: content.kicker(stage: model.stage), onBack: onBack)
                    VStack(alignment: .leading, spacing: UsoolSpace.scale[3]) {
                        // The frame's Arabic heading over the title is not in the pack yet, so it is left out (H-52).
                        UsoolText(verbatim: model.title, style: .titleL)
                            .accessibilityAddTraits(.isHeader)
                            .accessibilityHeading(.h1)
                        UsoolText(
                            verbatim: content.intro, style: .body, color: UsoolColor.Text.secondary,
                            lineHeight: .declared
                        )
                    }
                    JumpMenu(title: content.jump, items: content.jumpItems(model.names)) { number in
                        jump(to: number, proxy: proxy)
                    }
                    BorderedList(inset: UsoolSpace.scale[7], stack: .eager) {
                        ForEach(model.names, id: \.number) { name in
                            NameCard(
                                number: name.number, transliteration: name.translit, arabic: name.arabic,
                                english: name.english, meaning: name.meaning
                            )
                            .id(name.number)
                        }
                    }
                    UsoolButton("\(content.back)", width: .fill, action: onBack)
                    UsoolText(verbatim: content.source, style: .micro, color: UsoolColor.Text.muted)
                }
                .padding(.horizontal, UsoolSpace.scale[10])
                .padding(.top, UsoolSpace.scale[4])
                .padding(.bottom, UsoolSpace.scale[12])
            }
            .background(UsoolColor.Surface.canvas.ignoresSafeArea())
            .toolbarVisibility(.hidden, for: .navigationBar)
            .navigationBarBackButtonHidden()
            .accessibilityIdentifier("route.names")
        }
    }

    private func jump(to number: Int, proxy: ScrollViewProxy) {
        if reduceMotion {
            proxy.scrollTo(number, anchor: .top)
        } else {
            withAnimation(.easeInOut(duration: UsoolMotion.base)) { proxy.scrollTo(number, anchor: .top) }
        }
    }
}
