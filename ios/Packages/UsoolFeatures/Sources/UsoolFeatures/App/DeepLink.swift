import Foundation
import UsoolContent

/// A link into the app (PRD §4.2, G3-21): `usool://lesson/<id>`, `usool://words/<set>/<word>`, and the web links
/// `https://usool.app/l/<id>` and `/p/<partner>`. Only a lesson or word the pack has is a route, and a partner link
/// carries the partner's slug and nothing about the person who opened it.
enum DeepLink: Equatable, Sendable {
    case route(AppRoute)
    case partner(slug: String)

    private static let scheme = "usool"
    private static let hosts: Set<String> = ["usool.app", "www.usool.app"]

    init?(url: URL, content: ContentStore) {
        let parts = url.pathComponents.filter { $0 != "/" }
        let link: DeepLink?
        switch url.scheme?.lowercased() {
        case Self.scheme?:
            link = Self.app(host: url.host(), parts: parts, content: content)
        case "https"? where Self.hosts.contains(url.host()?.lowercased() ?? ""):
            link = Self.web(parts: parts, content: content)
        default:
            link = nil
        }
        guard let link else { return nil }
        self = link
    }

    private static func app(host: String?, parts: [String], content: ContentStore) -> DeepLink? {
        switch (host, parts.count) {
        case ("lesson", 1): lesson(parts[0], content: content)
        case ("words", 2): word(parts[1], inSet: parts[0], content: content)
        default: nil
        }
    }

    private static func web(parts: [String], content: ContentStore) -> DeepLink? {
        guard parts.count == 2 else { return nil }
        switch parts[0] {
        case "l": return lesson(parts[1], content: content)
        case "p": return isSlug(parts[1]) ? .partner(slug: parts[1]) : nil
        default: return nil
        }
    }

    private static func lesson(_ id: String, content: ContentStore) -> DeepLink? {
        content.lesson(id: id) == nil ? nil : .route(.lesson(id: id))
    }

    private static func word(_ id: String, inSet setId: String, content: ContentStore) -> DeepLink? {
        guard let word = content.word(id: id), word.set.rawValue == setId else { return nil }
        return .route(.word(setId: setId, wordId: id))
    }

    /// Lowercase letters, digits and hyphens, as `partner_orgs.slug` is written.
    private static func isSlug(_ text: String) -> Bool {
        let allowed = Set("abcdefghijklmnopqrstuvwxyz0123456789-")
        return !text.isEmpty && text.count <= 64 && text.allSatisfy(allowed.contains)
    }
}
