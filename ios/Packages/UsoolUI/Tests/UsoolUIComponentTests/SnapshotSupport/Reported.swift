/// A box a test hands to a callback (a tap, a change) so the test can read what the callback was given afterwards.
final class Reported<Value> {
    var value: Value
    init(_ value: Value) { self.value = value }
}
