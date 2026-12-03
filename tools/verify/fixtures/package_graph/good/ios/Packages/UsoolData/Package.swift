// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "UsoolData",
    platforms: [.iOS(.v26)],
    products: [.library(name: "UsoolData", targets: ["UsoolData"])],
    dependencies: [
    ],
    targets: [
        .target(name: "UsoolData", dependencies: []),
    ]
)
