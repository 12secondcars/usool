import SwiftUI

let headline = Font.system(size: 17)

struct StarIcon: View {
    var body: some View {
        Image(systemName: "star").font(.system(size: 20, weight: .bold))
    }
}
