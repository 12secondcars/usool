// swift-tools-version: 6.2
// Presentational SwiftUI components: values in, closures out, no data access.
import PackageDescription

// ST-1: zero warnings in UsoolDomain, UsoolDesign and UsoolUI.
let strict: [SwiftSetting] = [.treatAllWarnings(as: .error)]

let package = Package(
    name: "UsoolUI",
    defaultLocalization: "en",
    platforms: [.iOS(.v26)],
    products: [
        .library(name: "UsoolUI", targets: ["UsoolUI"]),
    ],
    dependencies: [
        .package(path: "../UsoolDesign"),
    ],
    targets: [
        .target(
            name: "UsoolUI",
            dependencies: ["UsoolDesign"],
            resources: [.process("Resources")],
            swiftSettings: strict
        ),
        .testTarget(
            name: "UsoolUIComponentTests",
            dependencies: ["UsoolUI", .product(name: "UsoolDesign", package: "UsoolDesign")],
            swiftSettings: strict
        ),
    ]
)
