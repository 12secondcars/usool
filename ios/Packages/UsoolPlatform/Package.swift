// swift-tools-version: 6.2
// Protocols over device frameworks with live and mock implementations.
import PackageDescription

let package = Package(
    name: "UsoolPlatform",
    platforms: [.iOS(.v26)],
    products: [
        .library(name: "UsoolPlatform", targets: ["UsoolPlatform"]),
    ],
    dependencies: [
    ],
    targets: [
        .target(
            name: "UsoolPlatform",
            dependencies: []
        ),
        .testTarget(
            name: "UsoolPlatformTests",
            dependencies: ["UsoolPlatform"]
        ),
    ]
)
