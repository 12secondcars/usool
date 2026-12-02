import SwiftUI

struct Greeting: View {
    let name: String
    let title: LocalizedStringResource

    var body: some View {
        VStack {
            Text(title)
            Text(name)
            Text(verbatim: "1 / 4")
            Text("greeting.title", bundle: .module)
        }
    }
}
