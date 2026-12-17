import SwiftUI
import UsoolDesign

extension View {
    /// The table's line height when the frame declares one for this text, the font's own line otherwise (rule B,
    /// ADR 025). For a view whose text is sometimes declared and sometimes a label.
    @ViewBuilder
    func usoolLineHeight(_ style: UsoolFont.Style, ifDeclared declared: Bool) -> some View {
        if declared {
            usoolLineHeight(style)
        } else {
            self
        }
    }
}
