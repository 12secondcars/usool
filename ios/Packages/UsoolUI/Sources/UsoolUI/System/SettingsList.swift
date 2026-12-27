import SwiftUI
import UsoolDesign

/// One row of the Settings list. Every title, value and closure comes from the caller; the row stores nothing and
/// never touches settings storage (the screen reads and writes `@AppStorage` or the repository and passes values in).
public struct SettingsRow: Identifiable {
    public enum Kind {
        /// A switch. The system `Toggle`, tinted green. The caller owns the value: `onChange` reports the new one.
        case toggle(isOn: Bool, onChange: @MainActor (Bool) -> Void)
        /// A choice with a long or data-driven list of options (calculation method, currency, ʿAsr time). It shows the
        /// current value and calls `action`, which opens the screen's own picker (a sheet or a pushed list), so the
        /// options and their selection stay with the screen, which owns that data.
        case picker(value: String, action: () -> Void)
        /// Opens another screen or starts an action. Shows a chevron and, if there is one, the current value.
        case navigation(value: String?, action: () -> Void)
        /// A row that cannot be undone ("Reset progress"). It says so in its words and is a button with the
        /// destructive role; it is not drawn in red (03 §1 keeps red-orange for a wrong quiz answer).
        case destructive(action: () -> Void)
        /// Text only: a name and its value ("Version"). Not a button.
        case value(String)
    }

    public let id: String
    public let title: String
    public let kind: Kind
    public let isEnabled: Bool

    public init(id: String, title: String, kind: Kind, isEnabled: Bool = true) {
        self.id = id
        self.title = title
        self.kind = kind
        self.isEnabled = isEnabled
    }

    /// What a button row does when it is pressed. Live only when the row and its environment (an ancestor's
    /// `.disabled(true)`) both allow it. A switch and a value row have nothing to run here.
    func perform(environmentEnabled: Bool) {
        guard isEnabled, environmentEnabled else { return }
        switch kind {
        case .picker(_, let action), .navigation(_, let action), .destructive(let action): action()
        case .toggle, .value: break
        }
    }

    /// The switch's binding: reads the caller's value and reports a change; it keeps nothing. `Binding`'s setter is
    /// `@Sendable`, so `onChange` is main-actor isolated (which makes it `Sendable`); SwiftUI sets a `Toggle` on the
    /// main actor, which `assumeIsolated` checks.
    static func toggleBinding(isOn: Bool, onChange: @escaping @MainActor (Bool) -> Void) -> Binding<Bool> {
        Binding(get: { isOn }, set: { newValue in MainActor.assumeIsolated { onChange(newValue) } })
    }
}

/// A group of rows with an optional header above and footer below.
public struct SettingsSection: Identifiable {
    public let id: String
    public let header: String?
    public let footer: String?
    public let rows: [SettingsRow]

    public init(id: String, header: String? = nil, footer: String? = nil, rows: [SettingsRow]) {
        self.id = id
        self.header = header
        self.footer = footer
        self.rows = rows
    }
}

/// What the real switch row and its static stand-in share, so they cannot drift apart (a test compares the heights).
enum SettingsMetrics {
    static var minimumHeight: CGFloat { 44 }
    static var rowPaddingX: CGFloat { UsoolSpace.scale[8] }
    static var rowPaddingY: CGFloat { UsoolSpace.scale[5] }
    static var switchWidth: CGFloat { 51 }
    static var switchHeight: CGFloat { 31 }
    static var cardRadius: CGFloat { UsoolRadius.xl }
    /// From this text size a value goes under its title instead of beside it, in every row of the list alike.
    static var stacksFrom: DynamicTypeSize { .xxxLarge }
}

extension EnvironmentValues {
    /// `ImageRenderer` cannot draw the UIKit switch behind `Toggle`, so snapshots draw a static stand-in.
    @Entry var settingsStaticSwitch = false
}

/// Grouped settings rows: a section header, a white card of rows with the default border, a footer. Row kinds:
/// switch, picker, navigation, destructive and plain value. Each row is one accessibility element and at least 44 pt
/// tall; each button row is the only target on its line, so no two targets are closer than 8 pt. The list is the
/// same layout for every row: a value sits beside its title until the text is large, then under it.
public struct SettingsList: View {
    private let sections: [SettingsSection]

    public init(sections: [SettingsSection]) {
        self.sections = sections
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[11]) {
            ForEach(sections) { SettingsSectionView(section: $0) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct SettingsSectionView: View {
    let section: SettingsSection

    var body: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[4]) {
            if let header = section.header {
                UsoolText(verbatim: header, style: .kicker, color: UsoolColor.Gold.s700)
                    .padding(.horizontal, UsoolSpace.scale[4])
                    .accessibilityAddTraits(.isHeader)
            }
            VStack(spacing: 0) {
                ForEach(Array(section.rows.enumerated()), id: \.element.id) { index, row in
                    if index > 0 { UsoolDivider().padding(.leading, SettingsMetrics.rowPaddingX) }
                    SettingsRowView(row: row)
                }
            }
            .settingsCard()
            if let footer = section.footer {
                UsoolText(verbatim: footer, style: .caption, color: UsoolColor.Text.muted, lineHeight: .declared)
                    .padding(.horizontal, UsoolSpace.scale[4])
            }
        }
    }
}

extension View {
    /// The white card the rows sit in: 1 pt default border, 20 pt continuous corners.
    func settingsCard() -> some View {
        let shape = RoundedRectangle(cornerRadius: SettingsMetrics.cardRadius, style: .continuous)
        return frame(maxWidth: .infinity, alignment: .leading)
            .background(shape.fill(UsoolColor.Surface.card))
            .overlay(shape.strokeBorder(UsoolColor.Border.default, lineWidth: 1))
            .clipShape(shape)
    }
}

#if DEBUG
extension SettingsList {
    /// Every row kind, with the approved copy the generator took from docs/09 and the catalogs.
    static var sampleSections: [SettingsSection] {
        typealias Text = SettingsSample
        return [
            SettingsSection(
                id: "prayer", header: Text.sectionPrayerTimes,
                rows: [
                    SettingsRow(
                        id: "asr", title: Text.asrTime, kind: .picker(value: Text.asrTimeValue, action: {})
                    ),
                ]
            ),
            SettingsSection(
                id: "learning", header: Text.sectionLearning,
                rows: [
                    SettingsRow(
                        id: "school", title: Text.schoolOfLaw,
                        kind: .navigation(value: Text.schoolOfLawValue, action: {})
                    ),
                    SettingsRow(id: "arabic", title: Text.showArabic, kind: .toggle(isOn: true, onChange: { _ in })),
                    SettingsRow(id: "tour", title: Text.replayTour, kind: .navigation(value: nil, action: {})),
                ]
            ),
            SettingsSection(
                id: "usage", header: Text.sectionPrivacy, footer: Text.shareUsageFooter,
                rows: [
                    SettingsRow(id: "usage", title: Text.shareUsage, kind: .toggle(isOn: false, onChange: { _ in })),
                ]
            ),
            SettingsSection(
                id: "lock", footer: Text.lockNotesFooter,
                rows: [
                    SettingsRow(id: "lock", title: Text.lockNotes, kind: .toggle(isOn: false, onChange: { _ in })),
                ]
            ),
            SettingsSection(
                id: "data",
                rows: [
                    SettingsRow(id: "export", title: Text.exportData, kind: .navigation(value: nil, action: {})),
                    SettingsRow(id: "reset", title: Text.resetProgress, kind: .destructive(action: {})),
                ]
            ),
            SettingsSection(
                id: "about", header: Text.sectionAbout,
                rows: [
                    SettingsRow(id: "why", title: Text.whyUsool, kind: .navigation(value: nil, action: {})),
                    SettingsRow(id: "share", title: Text.shareUsool, kind: .navigation(value: nil, action: {})),
                    SettingsRow(id: "version", title: Text.versionTitle, kind: .value(Text.versionValue)),
                ]
            ),
        ]
    }

    static func sample(_ ids: Set<String>) -> SettingsList {
        SettingsList(sections: sampleSections.filter { ids.contains($0.id) })
    }
}

#Preview("Every kind") {
    ScrollView { SettingsList(sections: SettingsList.sampleSections).padding(22) }
        .background(UsoolColor.Surface.canvas)
}

#Preview("Switches on and off") {
    SettingsList.sample(["learning", "usage"]).padding(22).background(UsoolColor.Surface.canvas)
}

#Preview("Picker and navigation") {
    SettingsList.sample(["prayer", "learning"]).padding(22).background(UsoolColor.Surface.canvas)
}

#Preview("Destructive") {
    SettingsList.sample(["data"]).padding(22).background(UsoolColor.Surface.canvas)
}

#Preview("Disabled") {
    SettingsList(
        sections: [
            SettingsSection(
                id: "disabled", header: SettingsSample.sectionLearning,
                rows: [
                    SettingsRow(
                        id: "a", title: SettingsSample.showArabic, kind: .toggle(isOn: true, onChange: { _ in }),
                        isEnabled: false
                    ),
                    SettingsRow(
                        id: "b", title: SettingsSample.schoolOfLaw,
                        kind: .navigation(value: SettingsSample.schoolOfLawValue, action: {}), isEnabled: false
                    ),
                ]
            ),
        ]
    )
    .padding(22)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Pressed") {
    VStack(spacing: UsoolSpace.scale[8]) {
        SettingsRowFace(
            row: SettingsRow(
                id: "a", title: SettingsSample.schoolOfLaw,
                kind: .navigation(value: SettingsSample.schoolOfLawValue, action: {})
            ),
            isPressed: true
        )
        SettingsRowFace(
            row: SettingsRow(id: "b", title: SettingsSample.resetProgress, kind: .destructive(action: {})),
            isPressed: true
        )
    }
    .padding(22)
    .background(UsoolColor.Surface.canvas)
}

#Preview("AX3") {
    ScrollView { SettingsList(sections: SettingsList.sampleSections).padding(22) }
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility3)
}

#Preview("AX5") {
    ScrollView { SettingsList(sections: SettingsList.sampleSections).padding(22) }
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility5)
}
#endif
