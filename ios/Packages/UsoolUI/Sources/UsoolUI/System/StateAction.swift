import SwiftUI
import UsoolDesign

/// An action a state component offers ("Try again", "Choose a city"). The title is copy from the caller's String
/// Catalog and has no default; the closure runs when the person taps. Nothing here knows what the action does.
public struct StateAction {
    public let title: LocalizedStringResource
    public let isEnabled: Bool
    let perform: () -> Void

    public init(title: LocalizedStringResource, isEnabled: Bool = true, perform: @escaping () -> Void) {
        self.title = title
        self.isEnabled = isEnabled
        self.perform = perform
    }

    /// Guarded here as well as by `.disabled`, so the rule holds wherever the component is hosted.
    func trigger() {
        guard isEnabled else { return }
        perform()
    }
}

/// A live `UsoolButton` for a `StateAction`: the same shape, padding, press fade and focus ring as every other
/// button. `width` overrides the variant's own width (a secondary pill that fills the row, for instance).
struct StateActionButton: View {
    let action: StateAction
    let variant: UsoolButton.Variant
    var width: UsoolButton.Width = .automatic
    var drawsBorder = true
    var onTrigger: (() -> Void)?

    var body: some View {
        UsoolButton(
            text: .resource(action.title), variant: variant, width: width, drawsBorder: drawsBorder,
            isEnabled: action.isEnabled, action: onTrigger ?? action.trigger
        )
    }
}
