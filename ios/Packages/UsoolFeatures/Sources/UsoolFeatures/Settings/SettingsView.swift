import SwiftUI
import UsoolData
import UsoolDesign
import UsoolDomain
import UsoolPlatform
import UsoolUI

/// Settings (G3-18 and G3-19, PRD §6.17; no frame): back and "Settings" on one line, then the sections of docs/09
/// §7.9 as `SettingsList` cards. Every change applies at once. A choice of several (method, ʿAsr time, school,
/// starting point, currency) opens the system's dialog; Location opens the city search; Reset asks first.
/// Rows without words or a destination yet are left out (H-56): the text size note, Share Usool (no store link yet)
/// and Licences.
struct SettingsView: View {
    struct Actions {
        let back: () -> Void
        let replayTour: () -> Void
        /// Writes the export and returns its file, or nil if it could not be written.
        let exportData: () async -> URL?
        let reset: () async -> Void
    }

    /// What Settings reads from the phone.
    struct Device {
        let biometrics: any Biometrics
        let version: String
        /// The device region's currency, which the zakah lesson follows until one is chosen.
        var regionCurrency: String? = Locale.current.currency?.identifier
    }

    /// A choice of several, shown in the system's dialog.
    enum Choice: String, Identifiable {
        case method, asr, school, start, currency
        var id: String { rawValue }
    }

    /// A page inside Settings.
    enum Page: String, Identifiable, Hashable {
        case why, content
        var id: String { rawValue }
    }

    enum Sheet: String, Identifiable {
        case place, permission, notifications
        var id: String { rawValue }
    }

    @State private var model: SettingsModel
    @State private var places: PlaceSearchModel
    @State private var choice: Choice?
    @State private var sheet: Sheet?
    @State private var page: Page?
    @State private var confirmsReset = false
    @State private var exported: ExportedFile?
    let content: SettingsContent
    let device: Device
    let actions: Actions
    private let section: SettingsSection?

    init(
        model: SettingsModel, places: PlaceSearchModel, content: SettingsContent, section: SettingsSection?,
        device: Device, actions: Actions
    ) {
        _model = State(initialValue: model)
        _places = State(initialValue: places)
        self.content = content
        self.section = section
        self.device = device
        self.actions = actions
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: UsoolSpace.scale[11]) {
                    header
                    ForEach(sections) { part in
                        SettingsList(sections: [part]).id(part.id)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, UsoolSpace.scale[10])
                .padding(.vertical, UsoolSpace.scale[8])
            }
            .background(UsoolColor.Surface.canvas)
            .onAppear { open(section, with: proxy) }
        }
        .toolbarVisibility(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden()
        .confirmationDialog(
            dialogTitle, isPresented: choosing, titleVisibility: .visible, presenting: choice
        ) { choice in
            dialogButtons(for: choice)
        }
        .confirmSheet(isPresented: $confirmsReset, resetSheet)
        .sheet(item: $sheet) { shown in
            switch shown {
            case .place: placeSheet
            case .permission: permissionPrompt
            case .notifications: notificationsPrompt
            }
        }
        .sheet(item: $exported) { ActivitySheet(items: [$0.url]) }
        .navigationDestination(item: $page) { SettingsPageView(page: $0, content: content) { page = nil } }
        .accessibilityIdentifier("route.settings")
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

    /// Opened for a section: Prayer times with no place yet goes straight to the city search (Today's and the
    /// Qiblah's "Choose a city"); any other section is scrolled to.
    private func open(_ section: SettingsSection?, with proxy: ScrollViewProxy) {
        guard let section else { return }
        if section == .prayerTimes, !model.hasPlace {
            sheet = .place
        } else {
            proxy.scrollTo(section.rawValue, anchor: .top)
        }
    }

    // MARK: Actions the rows call

    func choose(_ next: Choice) { choice = next }
    func chooseLocation() { sheet = .place }
    func show(_ next: Page) { page = next }
    func askToReset() { confirmsReset = true }

    func exportData() {
        Task { exported = await actions.exportData().map(ExportedFile.init) }
    }

    func setReminder(_ isOn: Bool, for prayer: LoggedPrayer) {
        Task {
            await model.setReminder(isOn, for: prayer)
            if model.asksForNotifications != nil { sheet = .notifications }
        }
    }

    func setNotesLock(_ isOn: Bool) {
        Task { await model.setNotesLock(isOn, biometrics: device.biometrics, reason: content.faceIDReason) }
    }

    var settings: SettingsModel { model }

    // MARK: Choices

    private var choosing: Binding<Bool> {
        Binding(get: { choice != nil }, set: { if !$0 { choice = nil } })
    }

    private var dialogTitle: Text {
        let key: String = switch choice {
        case .method: "method"
        case .asr: "asr"
        case .school: "school"
        case .start: "start"
        case .currency: "currency"
        case nil: ""
        }
        return Text(verbatim: content.row(key))
    }

    @ViewBuilder
    private func dialogButtons(for choice: Choice) -> some View {
        switch choice {
        case .method:
            ForEach(PrayerCalculationMethod.settingsOrder, id: \.self) { method in
                Button(content.methods[method] ?? "") { Task { await model.setMethod(method) } }
            }
        case .asr:
            ForEach(AsrTime.allCases, id: \.self) { time in
                Button(content.asrTimes[time] ?? "") { model.setAsrTime(time) }
            }
        case .school:
            ForEach(SchoolOfLaw.allCases, id: \.self) { school in
                Button(content.schools[school] ?? "") { Task { await model.setSchool(school) } }
            }
        case .start:
            ForEach(PathProgress.StartPoint.allCases, id: \.self) { start in
                Button(content.startPoints[start] ?? "") { Task { await model.setStartPoint(start) } }
            }
        case .currency:
            ForEach(Currencies.offered(region: device.regionCurrency), id: \.self) { code in
                Button(Currencies.name(code)) { model.setCurrency(code) }
            }
        }
    }

    // MARK: Sheets

    private var resetSheet: ConfirmSheet {
        ConfirmSheet(
            title: "\(content.resetTitle)", message: "\(content.resetMessage)",
            destructiveTitle: "\(content.resetButton)", cancelTitle: "\(content.resetCancel)",
            onConfirm: { Task { await actions.reset() } }, onCancel: {}
        )
    }

    private var placeSheet: some View {
        LocationSheet(
            content: content, places: places,
            useMyLocation: {
                sheet = nil
                model.useMyLocation()
                if model.asksForLocation { sheet = .permission }
            },
            choose: { place in
                sheet = nil
                Task { await model.choosePlace(place) }
            },
            close: { sheet = nil }
        )
    }

    private var permissionPrompt: some View {
        PermissionPrompt(
            kind: .location, title: "\(content.permissionTitle)", message: "\(content.permissionBody)",
            continueAction: StateAction(title: "\(content.useMyLocation)") {
                sheet = nil
                Task { await model.allowLocation() }
            },
            notNowAction: StateAction(title: "\(content.chooseCity)") {
                model.declineLocation()
                sheet = .place
            }
        )
        .presentationDetents([.large])
    }

    /// The reminders prompt (docs/10 §2.2), before the system asks.
    private var notificationsPrompt: some View {
        PermissionPrompt(
            kind: .notifications, title: "\(content.remindersTitle)", message: "\(content.remindersBody)",
            continueAction: StateAction(title: "\(content.remindersAllow)") {
                sheet = nil
                Task { await model.allowNotifications() }
            },
            notNowAction: StateAction(title: "\(content.remindersLater)") {
                sheet = nil
                model.declineNotifications()
            }
        )
        .presentationDetents([.large])
        .interactiveDismissDisabled()
    }
}

/// The export's file, for the share sheet.
struct ExportedFile: Identifiable {
    let url: URL
    var id: URL { url }
}

extension PrayerCalculationMethod {
    /// PRD §6.17's order: ISNA (the default) first.
    static let settingsOrder: [PrayerCalculationMethod] = [.isna, .muslimWorldLeague, .ummAlQura, .egyptian, .karachi]
}
