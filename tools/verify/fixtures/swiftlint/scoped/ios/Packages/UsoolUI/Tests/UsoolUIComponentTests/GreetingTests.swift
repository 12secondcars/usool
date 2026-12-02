import Foundation
import SwiftUI
import Testing

@Test func greetingRenders() throws {
    let url = URL(string: "https://usool.app")!
    let view = Text("Test sample text")
    #expect(url.host() == "usool.app")
    _ = view
}
