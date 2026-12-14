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
#endif
