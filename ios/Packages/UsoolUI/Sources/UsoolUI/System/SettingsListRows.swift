import SwiftUI
import UsoolDesign

struct SettingsRowView: View {
    let row: SettingsRow
    @Environment(\.isEnabled) private var environmentEnabled
    @Environment(\.settingsStaticSwitch) private var staticSwitch

    var body: some View {
        switch row.kind {
        case .toggle(let isOn, let onChange):
            if staticSwitch {
                SettingsStaticToggleRow(title: row.title, isOn: isOn, isEnabled: row.isEnabled)
            } else {
                Toggle(isOn: SettingsRow.toggleBinding(isOn: isOn, onChange: onChange)) {
                    SettingsRowTitle(title: row.title, isEnabled: row.isEnabled)
                        .padding(.vertical, SettingsMetrics.rowPaddingY)
                        .frame(minHeight: SettingsMetrics.minimumHeight, alignment: .leading)
                }
                .toggleStyle(.switch)
                .tint(UsoolColor.Green.s700)
                .padding(.horizontal, SettingsMetrics.rowPaddingX)
                .disabled(!row.isEnabled)
            }
        case .value:
            SettingsRowContent(row: row)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(row.title)
                .accessibilityValue(row.valueText ?? "")
                .accessibilityAddTraits(.isStaticText)
        case .picker, .navigation, .destructive:
            Button(role: row.kind.isDestructive ? .destructive : nil) {
                row.perform(environmentEnabled: environmentEnabled)
            } label: {
                SettingsRowContent(row: row)
            }
            .buttonStyle(PressableSurfaceStyle(shape: AnyShape(Rectangle())))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(row.title)
            .accessibilityValue(row.valueText ?? "")
            .accessibilityAddTraits(.isButton)
            // After the element is made, so VoiceOver hears "dimmed" on it.
            .disabled(!row.isEnabled)
        }
    }
}

extension SettingsRow {
    /// The value drawn and spoken beside the title, for the kinds that have one.
    var valueText: String? {
        switch kind {
        case .picker(let value, _): value
        case .navigation(let value, _): value
        case .value(let value): value
        case .toggle, .destructive: nil
        }
    }
}

extension SettingsRow.Kind {
    var isDestructive: Bool {
        if case .destructive = self { true } else { false }
    }
}

struct SettingsRowTitle: View {
    let title: String
    let isEnabled: Bool
    var isBold = false

    var body: some View {
        UsoolText(
            verbatim: title, style: .body, weight: isBold ? .bold : .semibold,
            color: isEnabled ? UsoolColor.Text.primary : UsoolColor.Text.muted
        )
    }
}

/// A title, then its value and chevron: side by side until the text is large, then stacked, for every row alike.
struct SettingsRowContent: View {
    let row: SettingsRow
    @Environment(\.dynamicTypeSize) private var typeSize

    private var stacked: Bool { typeSize >= SettingsMetrics.stacksFrom }

    private var chevron: some View {
        Image(systemName: row.kind.chevronName ?? "")
            .font(UsoolFont.font(.bodyXS, weight: .bold))
            .foregroundStyle(UsoolColor.Text.muted)
    }

    @ViewBuilder private var value: some View {
        if let text = row.valueText {
            UsoolText(
                verbatim: text, style: .bodyS, color: UsoolColor.Text.muted, alignment: stacked ? .leading : .trailing
            )
        }
    }

    private var title: some View {
        SettingsRowTitle(title: row.title, isEnabled: row.isEnabled, isBold: row.kind.isDestructive)
    }

    var body: some View {
        Group {
            if stacked {
                HStack(spacing: UsoolSpace.scale[6]) {
                    VStack(alignment: .leading, spacing: UsoolSpace.scale[2]) {
                        title
                        value
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    if row.kind.chevronName != nil { chevron }
                }
            } else {
                HStack(spacing: UsoolSpace.scale[6]) {
                    title.frame(maxWidth: .infinity, alignment: .leading)
                    value
                    if row.kind.chevronName != nil { chevron }
                }
            }
        }
        .padding(.horizontal, SettingsMetrics.rowPaddingX)
        .padding(.vertical, SettingsMetrics.rowPaddingY)
        .frame(maxWidth: .infinity, minHeight: SettingsMetrics.minimumHeight, alignment: .leading)
    }
}

extension SettingsRow.Kind {
    /// The trailing symbol: a chevron for a row that opens something, up and down arrows for a picker.
    var chevronName: String? {
        switch self {
        case .navigation: "chevron.right"
        case .picker: "chevron.up.chevron.down"
        case .toggle, .destructive, .value: nil
        }
    }
}

/// The switch row as the snapshots draw it: the title and a plain capsule in the switch's size, because
/// `ImageRenderer` cannot draw the UIKit switch. Metrics are shared with the real row.
private struct SettingsStaticToggleRow: View {
    let title: String
    let isOn: Bool
    let isEnabled: Bool

    var body: some View {
        HStack(spacing: UsoolSpace.scale[6]) {
            SettingsRowTitle(title: title, isEnabled: isEnabled)
                .padding(.vertical, SettingsMetrics.rowPaddingY)
                .frame(minHeight: SettingsMetrics.minimumHeight, alignment: .leading)
                .frame(maxWidth: .infinity, alignment: .leading)
            Capsule()
                .fill(isOn ? UsoolColor.Green.s700 : UsoolColor.track)
                .overlay(Capsule().strokeBorder(UsoolColor.Border.default, lineWidth: isOn ? 0 : 1))
                .overlay(alignment: isOn ? .trailing : .leading) {
                    Circle().fill(UsoolColor.Brand.white).padding(UsoolSpace.scale[1])
                }
                .frame(width: SettingsMetrics.switchWidth, height: SettingsMetrics.switchHeight)
        }
        .padding(.horizontal, SettingsMetrics.rowPaddingX)
    }
}

/// A button row in a fixed pressed state (previews and snapshots), inside the card.
struct SettingsRowFace: View {
    let row: SettingsRow
    let isPressed: Bool

    var body: some View {
        PressableSurfaceChrome(shape: AnyShape(Rectangle()), isPressed: isPressed) {
            SettingsRowContent(row: row)
        }
        .settingsCard()
    }
}
