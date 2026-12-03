/// The quick tour (PRD §6.2, prototype `TourBody`). Profiles and stop copy come from the content pack
/// (`content/tour.yaml`); this only chooses the profile and fills the placeholders, so no tour text or count is
/// hard-coded here.
public enum Tour {
    /// The profile for a start point (the content's `id`), falling back to the `new` profile when there is no start
    /// point yet or no profile for it, as the prototype does (`PROFILES[start] || PROFILES.new`).
    public static func profile<Profile>(
        for startPoint: PathProgress.StartPoint?,
        in profiles: [Profile],
        id: (Profile) -> String
    ) -> Profile? {
        let wanted = (startPoint ?? .new).rawValue
        return profiles.first { id($0) == wanted }
            ?? profiles.first { id($0) == PathProgress.StartPoint.new.rawValue }
    }

    /// The lesson id in a content route ("lesson:3.3" → "3.3"); nil for any other route.
    public static func lessonId(fromRoute route: String) -> String? {
        let prefix = "lesson:"
        guard route.hasPrefix(prefix) else { return nil }
        let id = route.dropFirst(prefix.count)
        guard !id.isEmpty, !id.contains(":") else { return nil }
        return String(id)
    }

    /// Fills a stop's text: `{lessonCount}` with the derived lesson count (49, never the prototype's 52) and
    /// `{profile.<field>}` with that field of the chosen profile. Unknown placeholders are left as they are, so a
    /// gap in the content shows up in tests instead of disappearing.
    public static func resolve(_ text: String, lessonCount: Int, profileField: (String) -> String?) -> String {
        var result = ""
        var rest = text[...]
        while let open = rest.firstIndex(of: "{"), let close = rest[open...].firstIndex(of: "}") {
            result += rest[..<open]
            let token = String(rest[rest.index(after: open)..<close])
            result += replacement(for: token, lessonCount: lessonCount, profileField: profileField) ?? "{\(token)}"
            rest = rest[rest.index(after: close)...]
        }
        return result + rest
    }

    private static func replacement(
        for token: String,
        lessonCount: Int,
        profileField: (String) -> String?
    ) -> String? {
        if token == "lessonCount" { return String(lessonCount) }
        let prefix = "profile."
        guard token.hasPrefix(prefix) else { return nil }
        return profileField(String(token.dropFirst(prefix.count)))
    }
}
