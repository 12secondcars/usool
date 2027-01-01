import SwiftUI
import UsoolDesign
import UsoolUI

/// Schools compared (G3-14, PRD §6.13, prototype/SchoolsCompare.dc.html and SchoolsCompare2.dc.html): back,
/// "Reference" over "The four schools", the page's title and intro, the school filter, the summary line, each group
/// of differences, the sources note and the link to the other part.
struct SchoolsCompareView: View {
    @State private var model: SchoolsCompareModel
    private let content: SchoolsCompareContent
    private let onBack: () -> Void
    private let onLink: (LessonLink) -> Void

    init(
        model: SchoolsCompareModel, content: SchoolsCompareContent, onBack: @escaping () -> Void,
        onLink: @escaping (LessonLink) -> Void
    ) {
        _model = State(initialValue: model)
        self.content = content
        self.onBack = onBack
        self.onLink = onLink
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: UsoolSpace.scale[9]) {
                BackHeader(
                    backLabel: "\(content.back)", kicker: content.kicker, title: model.page.kicker, onBack: onBack
                )
                VStack(alignment: .leading, spacing: UsoolSpace.scale[3]) {
                    UsoolText(verbatim: model.page.title, style: .titleL)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityHeading(.h1)
                    UsoolText(
                        verbatim: model.page.intro, style: .body, color: UsoolColor.Text.secondary,
                        lineHeight: .declared
                    )
                }
                VStack(alignment: .leading, spacing: UsoolSpace.scale[5]) {
                    SchoolFilter(
                        labels: content.labels, selection: model.filter, accessibilityLabel: content.filterLabel
                    ) { model.filter = $0 }
                    UsoolText(
                        verbatim: content.summary(filter: model.filter, count: model.issueCount), style: .caption,
                        color: UsoolColor.Text.muted
                    )
                    .accessibilityIdentifier("schools.summary")
                }
                ForEach(model.groups) { group in
                    VStack(alignment: .leading, spacing: UsoolSpace.scale[5]) {
                        SectionHeading(group.title)
                        ForEach(group.issues) { issue in
                            SchoolDiffCard(topic: issue.topic, rows: issue.rows, userSchool: nil, showsKicker: false)
                        }
                    }
                }
                SchoolFooter(model.page.footer, placement: .page)
                LessonLinkRow(label: model.page.link.label) { onLink(model.link) }
            }
            .padding(.horizontal, UsoolSpace.scale[10])
            .padding(.top, UsoolSpace.scale[4])
            .padding(.bottom, UsoolSpace.scale[12])
        }
        .background(UsoolColor.Surface.canvas.ignoresSafeArea())
        .toolbarVisibility(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden()
        .accessibilityIdentifier("route.schoolsCompare.\(model.page.part)")
    }
}
