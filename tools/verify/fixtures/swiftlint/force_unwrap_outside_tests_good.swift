import Foundation

func host(of text: String) -> String? {
    guard let url = URL(string: text) else {
        return nil
    }
    return url.host()
}

let different = 1 != 2
let same = !different
let cheer = "Well done!"
