import SwiftUI
import UsoolContent
import UsoolDesign
import UsoolUI

/// The Heart tab (G3-16, PRD 6.15, prototype/Heart.dc.html): the pack's kicker, title and intro; the four states of the
/// heart as a check-in of `HeartStateCard`s; the vices, the virtues and noble character, each a `SectionHeading` with
/// its kicker over a `BorderedList`; and the link to stage 4's lessons.
struct HeartView: View {
    @State private var model: HeartModel
    private let showArabic: Bool
    private let onLink: (LessonLink) -> Void

    init(model: HeartModel, showArabic: Bool, onLink: @escaping (LessonLink) -> Void) {
        _model = State(initialValue: model)
        self.showArabic = showArabic
        self.onLink = onLink
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: UsoolSpace.scale[8]) {
                header
                VStack(alignment: .leading, spacing: UsoolSpace.scale[6]) {
                    SectionHeading(model.page.statesTitle, kicker: model.page.statesKicker)
                    paragraph(model.page.statesIntro)
                }
                .padding(.top, UsoolSpace.scale[4])
                ForEach(model.states) { state in
                    HeartStateCard(
                        when: state.content.when, response: state.content.title, explanation: state.content.text,
                        arabic: state.content.arabic, transliteration: state.content.translit,
                        english: state.content.english, isSelected: model.selected == state.kind,
                        showArabic: showArabic
                    ) {
                        Task { await model.choose(state.kind) }
                    }
                }
                section(model.page.vices)
                section(model.page.virtues)
                section(model.page.character)
                UsoolButton("\(model.page.link.label)", width: .fill) {
                    onLink(LessonLink(model.page.link.destination))
                }
            }
            .padding(.horizontal, UsoolSpace.scale[10])
            .padding(.top, UsoolSpace.scale[4])
            .padding(.bottom, UsoolSpace.scale[12])
        }
        .background(UsoolColor.Surface.canvas.ignoresSafeArea())
        .toolbarVisibility(.hidden, for: .navigationBar)
        .accessibilityIdentifier("tab.heart")
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[2]) {
            UsoolText(verbatim: model.page.kicker, style: .kicker, color: UsoolColor.Gold.s700)
            UsoolText(verbatim: model.page.title, style: .titleL)
                .accessibilityAddTraits(.isHeader)
                .accessibilityHeading(.h1)
            UsoolText(verbatim: model.page.intro, style: .body, color: UsoolColor.Text.secondary, lineHeight: .declared)
        }
    }

    private func paragraph(_ text: String) -> some View {
        UsoolText(verbatim: text, style: .body, color: UsoolColor.Text.body, lineHeight: .declared)
    }

    /// A kicker and title, the section's intro, then its entries in one bordered list: vices with their remedies,
    /// virtues and character without.
    private func section(_ section: HeartSection) -> some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[6]) {
            SectionHeading(section.title, kicker: section.kicker)
            paragraph(section.intro)
            BorderedList(inset: UsoolSpace.scale[8]) {
                ForEach(section.items, id: \.name) { item in
                    if let remedy = item.remedy {
                        ViceCard(name: item.name, gloss: item.gloss, description: item.text, remedy: remedy)
                    } else {
                        VirtueCard(name: item.name, gloss: item.gloss, description: item.text)
                    }
                }
            }
        }
        .padding(.top, UsoolSpace.scale[4])
    }
}
