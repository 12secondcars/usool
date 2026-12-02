import SwiftUI

let headline = Font.custom("PlusJakartaSans", size: 17, relativeTo: .headline)

struct StarIcon: View {
    var body: some View {
        Image(systemName: "star").font(.body)
    }
}
