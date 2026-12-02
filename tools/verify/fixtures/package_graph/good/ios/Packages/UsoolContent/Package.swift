// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "UsoolContent",
    platforms: [.iOS(.v26)],
    products: [.library(name: "UsoolContent", targets: ["UsoolContent"])],
    dependencies: [
    ],
    targets: [
        .target(name: "UsoolContent", dependencies: []),
    ]
)
