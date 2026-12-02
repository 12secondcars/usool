// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "UsoolDesign",
    platforms: [.iOS(.v26)],
    products: [.library(name: "UsoolDesign", targets: ["UsoolDesign"])],
    dependencies: [
    ],
    targets: [
        .target(name: "UsoolDesign", dependencies: []),
    ]
)
