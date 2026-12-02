// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "UsoolDomain",
    platforms: [.iOS(.v26)],
    products: [.library(name: "UsoolDomain", targets: ["UsoolDomain"])],
    dependencies: [
    ],
    targets: [
        .target(name: "UsoolDomain", dependencies: []),
    ]
)
