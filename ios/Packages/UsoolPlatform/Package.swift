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
        // Adhan Swift 1.5.0 (Batoul Apps, MIT), vendored byte for byte: ADR 004, ADR 020, Vendor/VENDORED.md.
        // Not a product, so only UsoolPlatform can import it.
        .target(
            name: "Adhan",
            path: "Vendor/Adhan",
            exclude: ["LICENSE"]
        ),
        .target(
            name: "UsoolPlatform",
            dependencies: ["Adhan"]
        ),
        .testTarget(
            name: "UsoolPlatformTests",
            dependencies: ["UsoolPlatform"]
        ),
    ]
)
