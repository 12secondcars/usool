// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "UsoolAPI",
    platforms: [.iOS(.v26)],
    products: [.library(name: "UsoolAPI", targets: ["UsoolAPI"])],
    dependencies: [
    ],
    targets: [
        .target(name: "UsoolAPI", dependencies: []),
    ]
)
