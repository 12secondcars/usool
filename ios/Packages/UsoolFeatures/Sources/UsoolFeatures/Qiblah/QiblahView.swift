import SwiftUI
import UIKit
import UsoolDesign
import UsoolDomain
import UsoolPlatform
import UsoolUI

/// The Qiblah compass (PRD 6.11, prototype/Qibla.dc.html): back, "Find the qiblah", the dial, the stats, "Turn on
/// compass" and "Use my location", the note line, the manual dial and the tips for an accurate reading. With no place
/// it asks for one, as the Prayer tab does.
struct QiblahView: View {
    struct Permission {
        let title: String
        let message: String
        let allow: String
        let decline: String

        init(copy: AppCopy) {
            title = copy("permissions.location.title")
            message = copy("permissions.location.body")
            allow = copy("permissions.location.allow")
            decline = copy("permissions.location.city")
        }
    }

    struct Actions {
        let back: () -> Void
        let setLocation: () -> Void
    }

    let content: QiblahContent
    let permission: Permission
    /// Nil when no place is set.
    @State var model: QiblahModel?
    let actions: Actions
    @State private var compassTask: Task<Void, Never>?
    @Environment(\.openURL) private var openURL

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: UsoolSpace.scale[9]) {
                BackHeader(
                    backLabel: "\(content.back)", kicker: content.kicker, title: content.title, onBack: actions.back
                )
                if let model {
                    compass(model)
                } else {
                    noPlace
                }
            }
            .padding(.horizontal, UsoolSpace.scale[10])
            .padding(.top, UsoolSpace.scale[4])
            .padding(.bottom, UsoolSpace.scale[12])
        }
        .background(UsoolColor.Surface.canvas.ignoresSafeArea())
        .toolbarVisibility(.hidden, for: .navigationBar)
        .accessibilityIdentifier("route.qiblah")
        .sheet(isPresented: asksForLocation) { locationPrompt }
        .onDisappear {
            compassTask?.cancel()
            model?.stopCompass()
        }
    }

    /// The location explanation; swiping it away is the same as "Choose a city instead".
    private var asksForLocation: Binding<Bool> {
        Binding(get: { model?.asksForLocation ?? false }, set: { if !$0 { model?.declineLocation() } })
    }

    private var noPlace: some View {
        EmptyState(
            systemImage: "location", title: "\(content.noLocation.title)", message: "\(content.noLocation.message)",
            action: StateAction(title: "\(content.noLocation.primaryTitle)", perform: actions.setLocation),
            secondaryAction: StateAction(title: "\(content.noLocation.secondaryTitle)", perform: actions.setLocation)
        )
    }

    @ViewBuilder
    private func compass(_ model: QiblahModel) -> some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[3]) {
            UsoolText(verbatim: content.heading, style: .titleL)
                .accessibilityAddTraits(.isHeader)
            UsoolText(
                verbatim: content.instruction, style: .body, color: UsoolColor.Text.secondary, lineHeight: .declared
            )
        }
        QiblahDial(
            status: model.status, roseDegrees: model.roseDegrees, bearingDegrees: model.bearing,
            turnDegrees: model.turnDegrees, statusText: "\(content.status(model.instruction, status: model.status))"
        )
        .frame(maxWidth: .infinity)
        QiblahStats(
            bearingDegrees: model.bearing,
            direction: CompassPoint(rawValue: model.compassPoint.rawValue) ?? .north,
            distanceKm: model.distanceKm, placeName: content.placeName(model.place),
            placeNote: "\(content.placeNote(model.place))"
        )
        if model.showsStart {
            UsoolButton("\(content.start)", width: .fill) {
                compassTask?.cancel()
                compassTask = Task { await model.startCompass() }
            }
        }
        UsoolButton("\(content.locate(located: model.isLocated))", variant: .secondary, width: .fill) {
            Task { await model.useMyLocation() }
        }
        if let note = model.note {
            if note == .magnetic {
                Callout(content.note(note, place: model.place)) {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
                .accessibilityHint(Text(verbatim: content.openSettings))
            } else {
                Callout(content.note(note, place: model.place))
                    .accessibilityIdentifier("qiblah.note")
            }
        }
        if model.showsDial {
            ManualDial(degrees: model.heading) { model.turnDial(to: $0) }
        }
        ChecklistCard(title: content.tipsTitle, items: content.tips, note: content.tipsNote, noteIsTinted: true)
    }

    private var locationPrompt: some View {
        PermissionPrompt(
            kind: .location, title: "\(permission.title)", message: "\(permission.message)",
            continueAction: StateAction(title: "\(permission.allow)") { Task { await model?.allowLocation() } },
            notNowAction: StateAction(title: "\(permission.decline)") { model?.declineLocation() }
        )
        .presentationDetents([.large])
    }
}
