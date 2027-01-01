import SwiftUI
import UIKit
import UsoolDesign
import UsoolPlatform
import UsoolUI

/// Location's sheet: "Use my location", then the city search. Picking a city saves it and closes the sheet.
struct LocationSheet: View {
    let content: SettingsContent
    @Bindable var places: PlaceSearchModel
    let useMyLocation: () -> Void
    let choose: (PlaceResult) -> Void
    let close: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: UsoolSpace.scale[8]) {
                HStack(spacing: UsoolSpace.scale[6]) {
                    IconButton(
                        systemName: "chevron.left", accessibilityLabel: "\(content.back)", style: .back,
                        action: close
                    )
                    UsoolText(verbatim: content.row("location"), style: .titleL)
                        .accessibilityAddTraits(.isHeader)
                }
                UsoolButton("\(content.useMyLocation)", variant: .secondary, width: .fill, action: useMyLocation)
                PlacePicker(
                    query: $places.query, state: places.state,
                    copy: PlacePicker.Copy(
                        fieldLabel: "\(content.search)", noResults: "\(content.noResults)",
                        errorMessage: "\(content.searchError)", retryTitle: "\(content.retry)"
                    ),
                    onSelect: { suggestion in
                        Task { if let place = await places.resolve(suggestion) { choose(place) } }
                    },
                    onRetry: places.retry
                )
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, UsoolSpace.scale[10])
            .padding(.vertical, UsoolSpace.scale[8])
        }
        .background(UsoolColor.Surface.canvas)
        .presentationDetents([.large])
        .accessibilityIdentifier("settings.placeSheet")
    }
}

/// About's two pages: the dedication ("Why Usool exists", the Opening's words) and how content is checked.
struct SettingsPageView: View {
    let page: SettingsView.Page
    let content: SettingsContent
    let back: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: UsoolSpace.scale[8]) {
                BackHeader(backLabel: "\(content.back)", title: title, onBack: back)
                UsoolText(verbatim: text, style: .body, color: UsoolColor.Text.secondary, lineHeight: .declared)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, UsoolSpace.scale[10])
            .padding(.vertical, UsoolSpace.scale[8])
        }
        .background(UsoolColor.Surface.canvas)
        .toolbarVisibility(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden()
        .accessibilityIdentifier("settings.page.\(page.rawValue)")
    }

    private var title: String {
        switch page {
        case .why: content.row("why")
        case .content: content.row("content")
        }
    }

    private var text: String {
        switch page {
        case .why: content.why
        case .content: content.contentChecked
        }
    }
}

/// The system share sheet, for the export's file (PRD §6.17: JSON via the share sheet).
struct ActivitySheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
