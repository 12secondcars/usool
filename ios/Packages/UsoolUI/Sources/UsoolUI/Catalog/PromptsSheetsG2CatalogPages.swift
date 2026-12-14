#if DEBUG
import SwiftUI
import UsoolDesign

private typealias Samples = PreviewSamples

struct ToastCatalogPage: View {
    private var undo: StateAction {
        StateAction(title: Samples.resource(Samples.toastUndoAction), perform: {})
    }

    var body: some View {
        Toast(
            variant: .success, message: Samples.resource(Samples.toastSuccessMessage), action: undo, onDismiss: {}
        )
        Toast(variant: .success, message: Samples.resource(Samples.toastSuccessMessage), onDismiss: {})
        Toast(variant: .info, message: Samples.resource(Samples.toastInfoMessage), onDismiss: {})
        Toast(
            variant: .success, message: Samples.resource(Samples.toastSuccessMessage),
            action: StateAction(title: Samples.resource(Samples.toastUndoAction), isEnabled: false, perform: {}),
            onDismiss: {}
        )
    }
}

struct ConfirmSheetCatalogPage: View {
    @State private var isPresented = false

    private var sheet: ConfirmSheet {
        ConfirmSheet(
            title: Samples.resource(Samples.confirmResetTitle),
            message: Samples.resource(Samples.confirmResetMessage),
            destructiveTitle: Samples.resource(Samples.confirmResetDestructive),
            cancelTitle: Samples.resource(Samples.confirmCancel), onConfirm: {}, onCancel: {}
        )
    }

    var body: some View {
        UsoolButton(LocalizedStringKey(Samples.confirmResetTitle), variant: .secondary) { isPresented = true }
            .confirmSheet(isPresented: $isPresented, sheet)
        ConfirmSheetFace(
            title: Samples.resource(Samples.confirmResetTitle),
            message: Samples.resource(Samples.confirmResetMessage),
            destructiveTitle: Samples.resource(Samples.confirmResetDestructive),
            cancelTitle: Samples.resource(Samples.confirmCancel)
        )
    }
}

struct PermissionPromptCatalogPage: View {
    private func prompt(
        _ kind: PermissionPrompt.Kind, title: String, message: String, allow: String, later: String,
        isEnabled: Bool = true
    ) -> PermissionPrompt {
        PermissionPrompt(
            kind: kind, title: Samples.resource(title), message: Samples.resource(message),
            continueAction: StateAction(title: Samples.resource(allow), isEnabled: isEnabled, perform: {}),
            notNowAction: StateAction(title: Samples.resource(later), isEnabled: isEnabled, perform: {})
        )
    }

    var body: some View {
        prompt(
            .location, title: Samples.permissionsLocationTitle, message: Samples.permissionsLocationBody,
            allow: Samples.permissionsLocationAllow, later: Samples.permissionsLocationCity
        )
        prompt(
            .notifications, title: Samples.permissionsNotificationsTitle,
            message: Samples.permissionsNotificationsBody, allow: Samples.permissionsNotificationsAllow,
            later: Samples.permissionsNotificationsLater
        )
        prompt(
            .faceID, title: Samples.permissionsNotesLocked, message: Samples.permissionsFaceIDFooter,
            allow: Samples.permissionsFaceIDLabel, later: Samples.permissionsNotificationsLater
        )
        prompt(
            .location, title: Samples.permissionsLocationTitle, message: Samples.permissionsLocationBody,
            allow: Samples.permissionsLocationAllow, later: Samples.permissionsLocationCity, isEnabled: false
        )
    }
}

struct ReportIssueSheetCatalogPage: View {
    @State private var empty = ""
    @State private var filled = "The second line looks different from the Arabic."

    private var copy: ReportIssueSheet.Copy {
        ReportIssueSheet.Copy(
            title: Samples.resource(Samples.reportTitle), message: Samples.resource(Samples.reportBody),
            fieldLabel: Samples.resource(Samples.reportPlaceholder),
            privacyNote: Samples.resource(Samples.reportPrivacy), sendTitle: Samples.resource(Samples.reportSend),
            cancelTitle: Samples.resource(Samples.reportCancel)
        )
    }

    var body: some View {
        ReportIssueSheet(
            lessonTitle: Samples.syntheticLessonTitle, copy: copy, text: $empty, onSend: { _ in }, onCancel: {}
        )
        ReportIssueSheet(
            lessonTitle: Samples.syntheticLessonTitle, copy: copy, text: $filled, onSend: { _ in }, onCancel: {}
        )
    }
}

struct PlacePickerCatalogPage: View {
    @State private var query = "Cit"

    private var copy: PlacePicker.Copy {
        PlacePicker.Copy(
            fieldLabel: Samples.resource(Samples.placeFieldLabel),
            noResults: Samples.resource(Samples.placeNoResults), errorMessage: Samples.resource(Samples.placeError),
            retryTitle: Samples.resource(Samples.placeRetry)
        )
    }

    private var suggestions: [PlaceSuggestion] {
        (1...3).map {
            PlaceSuggestion(
                id: "opaque-\($0)", title: "\(Samples.syntheticCityTitle) \($0)",
                subtitle: Samples.syntheticCitySubtitle
            )
        }
    }

    private func picker(_ state: PlacePicker.State, isEnabled: Bool = true) -> PlacePicker {
        PlacePicker(
            query: $query, state: state, copy: copy, isEnabled: isEnabled, onSelect: { _ in }, onRetry: {}
        )
    }

    var body: some View {
        picker(.idle)
        picker(.searching)
        picker(.results(suggestions))
        picker(.noResults)
        picker(.failed)
        picker(.results(suggestions), isEnabled: false)
    }
}
#endif
