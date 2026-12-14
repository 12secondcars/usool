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
#endif
