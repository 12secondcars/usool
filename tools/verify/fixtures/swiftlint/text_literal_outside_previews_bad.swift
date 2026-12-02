import SwiftUI

struct Greeting: View {
    let name: String

    var body: some View {
        VStack {
            Text("Peace be upon you")
            Text("Welcome, \(name)")
        }
    }
}
