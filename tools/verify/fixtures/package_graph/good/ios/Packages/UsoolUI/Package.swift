// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "UsoolUI",
    platforms: [.iOS(.v26)],
    products: [.library(name: "UsoolUI", targets: ["UsoolUI"])],
    dependencies: [
        .package(path: "../UsoolDesign"),
    ],
    targets: [
        .target(name: "UsoolUI", dependencies: ["UsoolDesign"]),
    ]
)
