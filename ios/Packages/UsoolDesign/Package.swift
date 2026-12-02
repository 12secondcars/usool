// swift-tools-version: 6.2
// Design tokens (colour, type, spacing, radius, motion). The only place hex values live.
import PackageDescription

// ST-1: zero warnings in UsoolDomain, UsoolDesign and UsoolUI.
let strict: [SwiftSetting] = [.treatAllWarnings(as: .error)]

let package = Package(
    name: "UsoolDesign",
    platforms: [.iOS(.v26)],
    products: [
        .library(name: "UsoolDesign", targets: ["UsoolDesign"]),
    ],
    dependencies: [
    ],
    targets: [
        .target(
            name: "UsoolDesign",
            dependencies: [],
            resources: [.copy("Resources/Fonts")],
            swiftSettings: strict
        ),
        .testTarget(
            name: "UsoolDesignTests",
            dependencies: ["UsoolDesign"],
            swiftSettings: strict
        ),
    ]
)
