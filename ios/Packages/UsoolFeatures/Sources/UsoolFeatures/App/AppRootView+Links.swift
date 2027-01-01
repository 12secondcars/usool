import Foundation
import SwiftUI

/// Deep links and universal links (G3-21, PRD §4.2, E2E-8). A link waits until the Opening and any first-run screens
/// are done, then opens on the tabs; a partner link only saves the partner, so it needs no screen.
extension AppRootView {
    /// True once the tabs are showing with nothing over them.
    var linksCanOpen: Bool { session != nil && root.phase == .tabs && !root.isShowingOpening }

    func receive(_ url: URL) {
        pendingLink = url
        followPendingLink()
    }

    func followPendingLink() {
        guard let url = pendingLink, let session else { return }
        switch DeepLink(url: url, content: session.content) {
        case nil:
            pendingLink = nil
        case let .partner(slug):
            pendingLink = nil
            session.settings.partnerSlug = slug
        case let .route(route):
            guard linksCanOpen else { return }
            pendingLink = nil
            follow(route)
        }
    }

    /// A lesson opens on the Path at the top of its stack (the Prayer tab's lesson selects that tab); a word opens
    /// the Words tab on the word.
    private func follow(_ route: AppRoute) {
        if case .lesson = route {
            navigator.dismissCover()
            navigator.setPath([], for: .path)
            navigator.select(.path)
        }
        navigator.open(route)
    }
}
