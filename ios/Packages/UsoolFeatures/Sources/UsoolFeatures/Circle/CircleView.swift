import SwiftUI
import UsoolDesign
import UsoolUI

/// Circle (G3-17, PRD §6.16, prototype/Circle.dc.html): back and "Your circle" on one line, the intro, the mentor
/// card, then Near you. With a partner set by a partner link (G3-21), the mentor card asks that partner through its
/// contact link; with none, it offers "See masjids near you", which scrolls to Near you. There is no "Ask a teacher"
/// section (H-15) and no "Tell us" link until there is an address to write to (H-54).
struct CircleView: View {
    struct Actions {
        let back: () -> Void
        let chooseCity: () -> Void
    }

    /// Owned here, so a redraw of the stack above keeps the loaded Near you instead of starting a new model.
    @State private var model: CircleModel
    private let content: CircleContent
    private let actions: Actions
    @Environment(\.openURL) private var openURL
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// A Maps search for "mosque" (09 §7.7): Maps uses its own idea of where the phone is, so nothing of ours is sent.
    static let fridaySearch = URL(string: "https://maps.apple.com/?q=mosque")

    private static let nearYouID = "circle.nearYou"

    init(model: CircleModel, content: CircleContent, actions: Actions) {
        _model = State(initialValue: model)
        self.content = content
        self.actions = actions
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: UsoolSpace.scale[8]) {
                    header
                    UsoolText(
                        verbatim: content.intro, style: .bodyS, color: UsoolColor.Text.secondary, lineHeight: .declared
                    )
                    MentorCard(
                        title: "\(content.mentorTitle)", message: "\(content.mentorBody)",
                        action: mentorAction(proxy)
                    )
                    nearYou
                        .id(Self.nearYouID)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, UsoolSpace.scale[10])
                .padding(.vertical, UsoolSpace.scale[8])
            }
            .background(UsoolColor.Surface.canvas)
        }
        .task { await model.load() }
        .toolbarVisibility(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden()
        .accessibilityIdentifier("route.circle")
    }

    private func mentorAction(_ proxy: ScrollViewProxy) -> StateAction {
        if let mentor = model.mentor {
            return StateAction(title: "\(content.mentorAsk(mentor.name))") { openURL(mentor.contact) }
        }
        return StateAction(title: "\(content.mentorFind)") { show(Self.nearYouID, with: proxy) }
    }

    private var header: some View {
        HStack(spacing: UsoolSpace.scale[6]) {
            IconButton(
                systemName: "chevron.left", accessibilityLabel: "\(content.back)", style: .back, action: actions.back
            )
            UsoolText(verbatim: content.title, style: .titleL)
                .accessibilityAddTraits(.isHeader)
        }
    }

    @ViewBuilder
    private var nearYou: some View {
        switch model.nearYou {
        case .loading:
            ProgressView()
                .frame(maxWidth: .infinity, minHeight: 88)
        case .noLocation:
            list([], empty: EmptyState(
                systemImage: "location", title: "\(content.noLocationTitle)", message: "\(content.noLocationBody)",
                action: StateAction(title: "\(content.noLocationAction)", perform: actions.chooseCity)
            ))
        case .noPartners:
            list([], empty: EmptyState(
                systemImage: "building.columns", title: "\(content.noPartnersTitle)",
                message: "\(content.noPartnersBody)",
                action: StateAction(title: "\(content.noPartnersFriday)") {
                    if let url = Self.fridaySearch { openURL(url) }
                }
            ))
        case let .rows(rows):
            list(rows, empty: EmptyState(
                systemImage: "building.columns", title: "\(content.noPartnersTitle)",
                message: "\(content.noPartnersBody)"
            ))
        }
    }

    private func list(_ rows: [CircleModel.Row], empty: EmptyState) -> NearYouList {
        NearYouList(
            heading: "\(content.nearYouTitle)",
            rows: rows.map {
                NearYouList.Row(
                    id: $0.id, kind: $0.kind, title: "\(content.title(of: $0.kind))", name: $0.name, time: $0.time
                )
            },
            emptyState: empty
        )
    }

    private func show(_ id: String, with proxy: ScrollViewProxy) {
        if reduceMotion {
            proxy.scrollTo(id, anchor: .top)
        } else {
            withAnimation(.easeOut(duration: 0.3)) { proxy.scrollTo(id, anchor: .top) }
        }
    }
}
