/// A box a test hands to a callback (a tap, a change) so the test can read what the callback was given afterwards.
///
/// It has no lock. It is `@unchecked Sendable` only so a `@Sendable` closure may capture it; it is safe because every
/// test that uses it is `@MainActor` and the callbacks it records run on the main actor (a direct call, or a hosted
/// view's action). Do not write to it from another thread.
final class Reported<Value: Sendable>: @unchecked Sendable {
    var value: Value
    init(_ value: Value) { self.value = value }
}
